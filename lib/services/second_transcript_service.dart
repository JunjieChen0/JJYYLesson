import 'package:flutter/foundation.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../l10n/l10n.dart';
import '../models/second_transcript.dart';
import 'njust_session.dart';

/// Something the school's system answered, in words for the user.
class SecondTranscriptException implements Exception {
  const SecondTranscriptException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Reads the “second transcript” (szfz.njust.edu.cn). The system has no data
/// interface, only pages.
class SecondTranscriptService {
  const SecondTranscriptService(this.session);

  final NjustSession session;

  static final Uri siteUri =
      Uri.parse('https://szfz.njust.edu.cn/dekt2.0/welcomenlg');
  static final Uri _transcriptUri = siteUri.resolve('szfzcjd/querySzfzcjd_xs');
  static final Uri _activitiesUri =
      siteUri.resolve('szhdtball/queryszhdtbAll/cjd');
  static final Uri _pdfUri = siteUri.resolve('szfzcjd/downPdf');

  /// Asks for everything at once; the site's default is ten per page.
  static const _allRows = {'pageNo': '1', 'pageSize': '500'};

  Future<SecondTranscript> load() async {
    final transcript = parseTranscript(await _page(_transcriptUri));
    TranscriptActivities? activities;
    try {
      activities = parseActivities(await _page(_activitiesUri, _allRows));
    } on IdsLoginException {
      rethrow;
    } catch (e) {
      session.log.warn('SZFZ', '学时清单加载失败: ${e.runtimeType}');
    }
    return transcript.withActivities(activities);
  }

  /// The school's PDF of the transcript.
  Future<http.Request> createPdfRequest() async {
    final html = await _page(_transcriptUri);
    final student = RegExp(r'downPdf\?xh=(\w+)').firstMatch(html)?.group(1);
    final id = html_parser.parse(html).querySelector('#uuid')?.attributes['value'];
    if (student == null || id == null) throw _changed();
    final uri = _pdfUri.replace(queryParameters: {'xh': student});
    return http.Request('POST', uri)
      ..headers['Cookie'] = session.cookieJar.cookieHeaderFor(uri)
      ..bodyFields = {'randID': '1', 'uuid': id};
  }

  /// Returns the page, signing in through CAS first when needed.
  Future<String> _page(Uri uri, [Map<String, String>? form]) async {
    final html = await _tryPage(uri, form);
    if (html != null) return html;
    final entry = await session.getResponse(siteUri, bypassWebVpn: true);
    _checkErrorPage(entry.finalUri);
    if (entry.finalUri.host == siteUri.host) {
      _checkStatus(entry.response.statusCode);
      final again = await _tryPage(uri, form);
      if (again != null) return again;
    }
    throw IdsLoginException(appL10n.panSignInExpired);
  }

  /// Null when the site wants a sign-in. It then answers with a small script
  /// that leaves for its login page.
  Future<String?> _tryPage(Uri uri, Map<String, String>? form) async {
    final result = form == null
        ? await session.getResponse(uri, bypassWebVpn: true)
        : await session.postFormResponse(uri, form, bypassWebVpn: true);
    _checkErrorPage(result.finalUri);
    if (result.finalUri.host != siteUri.host) return null;
    _checkStatus(result.response.statusCode);
    final body = result.response.body;
    return body.length < 1000 && body.contains('/logout') ? null : body;
  }

  /// When the site is down, the school leads to an error page that answers with
  /// 200 and has the status in its name, such as errorTips502.html.
  static void _checkErrorPage(Uri uri) {
    if (uri.host != 'error.njust.edu.cn') return;
    final status = RegExp(r'\d{3}').firstMatch(uri.path)?.group(0);
    throw SecondTranscriptException(
      status == null ? appL10n.stOpenFailed : appL10n.stHttpError(int.parse(status)),
    );
  }

  static void _checkStatus(int status) {
    if (status != 200) {
      throw SecondTranscriptException(appL10n.stHttpError(status));
    }
  }

  static SecondTranscriptException _changed() =>
      SecondTranscriptException(appL10n.stPageChanged);

  static String _text(Element element) =>
      element.text.replaceAll(RegExp(r'\s+'), ' ').trim();

  @visibleForTesting
  static SecondTranscript parseTranscript(String html) {
    final document = html_parser.parse(html);
    String valueOf(String label) {
      for (final cell in document.querySelectorAll('th')) {
        if (_text(cell) != label) continue;
        final value = cell.nextElementSibling;
        if (value != null) return _text(value);
      }
      throw _changed();
    }

    // Empty until something has been recognised.
    final credits = valueOf('素质发展总学分');
    return SecondTranscript(
      credits: credits.isEmpty
          ? 0
          : double.tryParse(credits) ?? (throw _changed()),
      rating: valueOf('素质发展评价'),
      contests: [
        for (final cells in _rows(document, '竞赛名称', 6))
          TranscriptItem(
            name: cells[1],
            work: cells[2],
            kind: cells[3],
            result: cells[4],
            time: cells[5],
          ),
      ],
      labour: [
        for (final cells in _rows(document, '岗位名称', 4))
          TranscriptItem(name: cells[1], kind: cells[2], time: cells[3]),
      ],
      experiments: [
        for (final cells in _rows(document, '选修项目数', 5))
          TranscriptExperiment(
            name: cells[1],
            projects: cells[2],
            hours: cells[3],
            average: cells[4],
          ),
      ],
      projects: [
        for (final cells in _rows(document, '课题名称', 6, nameAt: 2))
          TranscriptItem(
            name: cells[2],
            kind: cells[1],
            result: [cells[3], cells[4]]
                .where((text) => text.isNotEmpty)
                .join(' · '),
            time: cells[5],
          ),
      ],
    );
  }

  /// The filled rows of the table whose heading row contains [heading].
  static List<List<String>> _rows(
    Document document,
    String heading,
    int columns, {
    int nameAt = 1,
  }) {
    for (final row in document.querySelectorAll('tr')) {
      if (row.querySelector('table') != null ||
          !row.children.any((cell) => _text(cell) == heading)) {
        continue;
      }
      return [
        for (final other in row.parent!.children)
          if (!identical(other, row) && other.children.length == columns)
            [for (final cell in other.children) _text(cell)],
      ].where((cells) => cells[nameAt].isNotEmpty).toList();
    }
    return const [];
  }

  @visibleForTesting
  static TranscriptActivities parseActivities(String html) {
    final document = html_parser.parse(html);
    final rows = document.querySelectorAll('#ff table tr');
    final total = document.querySelector('em.sl_em');
    if (rows.isEmpty || total == null) throw _changed();
    final headings = [for (final cell in rows.first.children) _text(cell)];
    int column(String start) {
      final index = headings.indexWhere((text) => text.startsWith(start));
      return index < 0 ? throw _changed() : index;
    }

    final kind = column('活动/竞赛/成果类型');
    final name = headings.indexOf('活动/竞赛/成果');
    final hours = column('折合学时');
    final year = column('年度');
    if (name < 0) throw _changed();
    return TranscriptActivities(
      totalHours: _text(total),
      items: [
        for (final row in rows.skip(1))
          if (row.children.length == headings.length)
            TranscriptActivity(
              name: _text(row.children[name]),
              kind: _text(row.children[kind]),
              hours: _text(row.children[hours]),
              year: _text(row.children[year]),
            ),
      ],
    );
  }
}
