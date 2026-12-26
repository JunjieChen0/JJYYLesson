import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../l10n/l10n.dart';
import '../models/innovation_models.dart';
import '../models/site_option.dart';
import 'njust_session.dart';
import 'school_site.dart';
import 'school_site_client.dart';

/// Reads the innovation project system, whose pages hold plain tables.
class InnovationClient extends SchoolSiteClient {
  InnovationClient(NjustSession session) : super(session, SchoolSite.innovation);

  static const String _topicsPath = '/XuanTi/StudentChoose';
  static const String _materialsPath = '/CXCY/NJUST/DownloadData';

  @override
  bool isSignedOut(HttpFetchResult result) => site.needsSignIn(result.finalUri);

  Uri _uri(String address) => site.root.resolve(address);

  /// Passing CAS is not enough: the site signs in only when its login page
  /// asks for it afterwards. The first try may fail, which users of the web
  /// page see as having to press the button twice.
  @override
  Future<Uri> signIn() async {
    const attempts = 2;
    for (var attempt = 0; attempt < attempts; attempt++) {
      await super.signIn();
      if (await _finishSignIn()) return _uri(site.homePath);
    }
    throw SchoolSiteException(appL10n.schoolSiteOpenFailed);
  }

  Future<bool> _finishSignIn() async {
    final loginPage =
        await session.getResponse(site.browserUri, bypassWebVpn: true);
    // Somebody already signed in is sent on.
    if (!isSignedOut(loginPage)) return true;
    final result = await session.postFormResponse(
      _uri(site.casPath),
      const {},
      headers: const {'X-Requested-With': 'XMLHttpRequest'},
      bypassWebVpn: true,
    );
    try {
      final answer = jsonDecode(result.response.body);
      return answer is Map && answer['Success'] == true;
    } on FormatException {
      return false;
    }
  }

  Future<Document> _document(Uri uri) async =>
      html_parser.parse(await fetch((_) => uri));

  Uri listUri(InnovationStep step) => _uri('/${step.area}/Declare/Index');

  Uri get topicsUri => _uri('$_topicsPath/Index');

  Future<InnovationOverview> loadOverview() async {
    final deadlines = parseDeadlines(await _document(_uri(site.homePath)));
    var isPartial = false;
    Future<List<InnovationProject>> load(InnovationStep step) async {
      try {
        return parseProjects(step, await _document(listUri(step)));
      } on IdsLoginException {
        rethrow;
      } catch (e) {
        session.log.warn('SITE', '大创 ${step.name} 加载失败: ${e.runtimeType}');
        isPartial = true;
        return const [];
      }
    }

    final parts = await Future.wait(InnovationStep.values.map(load));
    return InnovationOverview(
      deadlines: deadlines,
      projects: mergeProjects(parts.expand((part) => part)),
      isPartial: isPartial,
    );
  }

  /// Joins what the steps say about the same project.
  @visibleForTesting
  static List<InnovationProject> mergeProjects(
    Iterable<InnovationProject> parts,
  ) {
    String pick(String a, String b) => a.isEmpty ? b : a;
    final merged = <(String, String), InnovationProject>{};
    for (final part in parts) {
      merged.update(
        (part.name, part.batch),
        (known) => InnovationProject(
          name: known.name,
          batch: known.batch,
          type: pick(known.type, part.type),
          number: pick(known.number, part.number),
          level: pick(known.level, part.level),
          stages: {...known.stages, ...part.stages},
        ),
        ifAbsent: () => part,
      );
    }
    return merged.values.toList();
  }

  Future<(InnovationTopics, SitePage<InnovationTopic>)> loadTopics({
    String name = '',
    Map<InnovationFilter, String> filters = const {},
  }) async {
    final query = {
      'XuanTiName': name,
      for (final MapEntry(:key, :value) in filters.entries) key.field: value,
    };
    final document = await _document(_topicsUri(query, 1));
    return (parseTopicChoices(document), _topicPage(document, query, 1));
  }

  Uri _topicsUri(Map<String, String> query, int page) =>
      _uri(_topicsPath).replace(
        queryParameters: {...query, 'pageIndex': '$page'},
      );

  SitePage<InnovationTopic> _topicPage(
    Document document,
    Map<String, String> query,
    int page,
  ) {
    final (:pages, count: _) = _totalsOf(document);
    return SitePage(
      parseTopics(document),
      next: page >= pages
          ? null
          : () async => _topicPage(
                await _document(_topicsUri(query, page + 1)),
                query,
                page + 1,
              ),
    );
  }

  Future<List<InnovationMaterial>> loadMaterials() async {
    final document = await _document(_uri(_materialsPath));
    final rows = _rowsOf(document, 'table');
    return Future.wait([
      for (final row in rows)
        if (_addressOf(row['主题']?.querySelector('a')) case final uri?)
          () async {
            return InnovationMaterial(
              title: _textOf(row['主题']),
              date: _textOf(row['发布日期']),
              files: parseFiles(await _document(uri)),
            );
          }(),
    ]);
  }

  /// A download that carries the sign-in, which is checked first: the site
  /// would answer with a web page otherwise.
  Future<http.Request> createDownload(Uri uri) async {
    await fetch((home) => home);
    return http.Request('GET', uri)
      ..headers['Cookie'] = session.cookieJar.cookieHeaderFor(uri);
  }

  static String _textOf(Node? node) => SchoolSiteClient.textOf(node);

  /// The address of an enabled link, if it stays on the site.
  static Uri? _addressOf(Element? link) {
    final href = link?.attributes['href'];
    if (href == null || link!.attributes.containsKey('disabled')) return null;
    final root = SchoolSite.innovation.root;
    final uri = Uri.tryParse(href);
    if (uri == null) return null;
    final resolved = root.resolveUri(uri);
    // Not `origin`: it throws for `javascript:` links.
    return resolved.scheme == root.scheme && resolved.authority == root.authority
        ? resolved
        : null;
  }

  /// The rows of a table by the heading of each column.
  static List<Map<String, Element>> _rowsOf(Document document, String selector) {
    final table = document.querySelector(selector);
    if (table == null) throw SchoolSiteException.pageChanged();
    final headings = [
      for (final cell in table.querySelectorAll('thead th')) _textOf(cell),
    ];
    if (headings.isEmpty) throw SchoolSiteException.pageChanged();
    return [
      for (final row in table.querySelectorAll('tbody > tr'))
        if (row.children.length == headings.length)
          Map.fromIterables(headings, row.children),
    ];
  }

  static ({int pages, int count}) _totalsOf(Document document) {
    final match = RegExp(r'共\s*(\d+)\s*页\s*(\d+)\s*条')
        .firstMatch(document.body?.text ?? '');
    return (
      pages: int.parse(match?.group(1) ?? '0'),
      count: int.parse(match?.group(2) ?? '0'),
    );
  }

  static InnovationTone _toneOf(Element? badge) {
    final classes = badge?.classes ?? const <String>{};
    if (classes.contains('m-badge--success')) return InnovationTone.good;
    if (classes.contains('m-badge--danger')) return InnovationTone.bad;
    if (classes.contains('m-badge--info') ||
        classes.contains('m-badge--warning')) {
      return InnovationTone.pending;
    }
    return InnovationTone.neutral;
  }

  @visibleForTesting
  static List<InnovationDeadline> parseDeadlines(Document document) => [
        for (final element in document.querySelectorAll('.list-title'))
          if (_textOf(element) case final text when text.contains('提交时间'))
            _parseDeadline(text),
      ];

  static InnovationDeadline _parseDeadline(String text) {
    final match = RegExp(r'^(.*?)，(.*?)(?:日期设置)?提交时间[：:](.+?)至(.+)$')
        .firstMatch(text);
    if (match == null) return InnovationDeadline(title: text);
    return InnovationDeadline(
      batch: match.group(1)!,
      title: match.group(2)!.replaceFirst('拟申报项目级别', ''),
      start: match.group(3)!.trim(),
      end: match.group(4)!.trim(),
    );
  }

  @visibleForTesting
  static List<InnovationProject> parseProjects(
    InnovationStep step,
    Document document,
  ) =>
      [
        for (final row in _rowsOf(document, '#c_app_page_index_Declare_table'))
          _parseProject(step, row),
      ];

  static InnovationProject _parseProject(
    InnovationStep step,
    Map<String, Element> row,
  ) {
    final nameCell = row['项目名称'];
    if (nameCell == null) throw SchoolSiteException.pageChanged();
    // A badge below the name says where the project comes from.
    final name = nameCell.clone(true)
      ..querySelectorAll('.m-badge').forEach((badge) => badge.remove());
    final badge = row['状态']?.querySelector('.m-badge');
    final reports = _textOf(row['季度报告']);
    int? countOf(String label) => int.tryParse(
          RegExp('$label\\s*(\\d+)').firstMatch(reports)?.group(1) ?? '',
        );
    final score = _textOf(row['总分']);
    final links = row['操作']?.querySelectorAll('a') ?? const <Element>[];
    return InnovationProject(
      name: _textOf(name),
      batch: _textOf(row['所属批次']),
      type: _textOf(row['项目类型']),
      number: _textOf(row['项目编号']),
      level: _textOf(row['项目级别']),
      stages: {
        step: InnovationStage(
          state: _textOf(row['状态']),
          tone: _toneOf(badge),
          reportsDone: countOf('已提交'),
          reportsTotal: countOf('需要提交'),
          score: (double.tryParse(score) ?? 0) > 0 ? score : '',
          actionUri: links
              .where((link) => _textOf(link).contains(RegExp('编辑|填报|管理|新增')))
              .map(_addressOf)
              .nonNulls
              .firstOrNull,
          pdfUri: links
              .map(_addressOf)
              .nonNulls
              .where((uri) => uri.queryParameters['fileType'] == 'pdf')
              .firstOrNull,
        ),
      },
    );
  }

  @visibleForTesting
  static InnovationTopics parseTopicChoices(Document document) {
    final options = <InnovationFilter, List<SiteOption>>{};
    final chosen = <InnovationFilter, String>{};
    for (final filter in InnovationFilter.values) {
      final select = document.querySelector('select[name="${filter.field}"]');
      if (select == null) continue;
      options[filter] = [
        for (final option in select.querySelectorAll('option'))
          SiteOption(option.attributes['value'] ?? '', _textOf(option)),
      ];
      chosen[filter] = select
              .querySelector('option[selected]')
              ?.attributes['value'] ??
          options[filter]!.firstOrNull?.value ??
          '';
    }
    return InnovationTopics(
      count: _totalsOf(document).count,
      options: options,
      chosen: chosen,
    );
  }

  @visibleForTesting
  static List<InnovationTopic> parseTopics(Document document) => [
        for (final row
            in _rowsOf(document, '#c_app_page_index_StudentChoose_table'))
          InnovationTopic(
            id: row.values.first.parent?.attributes['data-value'] ?? '',
            name: _textOf(row['选题名称']),
            type: _textOf(row['选题类型']),
            subject: {
              _textOf(row['一级学科']),
              _textOf(row['二级学科']),
            }.where((text) => text.isNotEmpty).join(' / '),
            level: _textOf(row['拟申报级别']),
            // The staff number behind the name is of no use here.
            applicant: _textOf(row['申报人'])
                .replaceFirst(RegExp(r'\s*[(（]\w+[)）]$'), ''),
            college: _textOf(row['第一指导教师学院']),
            state: _textOf(row['状态']),
            tone: _toneOf(row['状态']?.querySelector('.m-badge')),
            result: _textOf(row['入选情况']),
            chooseUri: _addressOf(
              row['操作']?.querySelector('a[href*="/Choose?"]'),
            ),
          ),
      ];

  @visibleForTesting
  static List<InnovationFile> parseFiles(Document document) => [
        for (final item in document.querySelectorAll('.c-file--shade'))
          if (_addressOf(item.querySelector('a.c-file--action')) case final uri?)
            InnovationFile(
              name: item
                      .querySelector('[data-name="name"]')
                      ?.attributes['value'] ??
                  '',
              uri: uri,
            ),
      ];
}
