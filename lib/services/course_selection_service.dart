import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import '../l10n/l10n.dart';
import '../models/course_selection.dart';
import 'njust_jwc_service.dart';
import 'njust_session.dart';

/// Reads the list of course selection rounds. Never selects or drops a course.
class CourseSelectionService {
  const CourseSelectionService(this.session);

  final NjustSession session;

  static final Uri roundsUri =
      Uri.parse('https://bkjw.njust.edu.cn/njlgdx/xk/AccessToXk');

  Future<SelectionOverview> fetchRounds() async {
    final html = await session.getHtml(
      roundsUri,
      headers: {
        'Referer':
            session.resolveTargetUri(NjustJwcService.xsMainUri).toString(),
      },
    );
    NjustJwcService.assertValidJwcPage(html, pageLabel: '选课中心');
    return parseRounds(html);
  }

  static const _headers = ['学年学期', '选课类别', '选课阶段', '选课开始时间', '选课结束时间'];

  /// The page fills its table from a script array `xkkcData`, whose rows hold
  /// the six columns followed by ids. Its filled form had not been seen when
  /// this was written, so anything not understood is an error, never "none".
  static SelectionOverview parseRounds(String html) {
    final doc = html_parser.parse(html);
    final table = doc.querySelectorAll('table').where((table) {
      final headers = [
        for (final th in table.querySelectorAll('th')) _clean(th.text),
      ];
      return _headers.every(headers.contains);
    }).firstOrNull;
    final script = doc
        .querySelectorAll('script')
        .map((s) => s.text)
        .where((text) => text.contains('xkkcData'))
        .firstOrNull;
    if (table == null || script == null) throw _unrecognized();

    final rows = [..._tableRows(table), ..._scriptRows(script)];
    if (rows.any((row) => row.length < 6)) throw _unrecognized();
    return SelectionOverview(
      rounds: [
        for (final row in rows)
          SelectionRound(
            semester: row[0],
            category: row[1],
            stage: row[2],
            stageType: row[3],
            startText: row[4],
            endText: row[5],
          ),
      ],
      notice: _clean(
        RegExp(r"if\s*\(\s*'([^']*)'\s*!=\s*''\s*\)")
            .firstMatch(script)
            ?.group(1),
      ),
    );
  }

  static List<List<String>> _tableRows(dom.Element table) => [
        for (final tr in table.querySelectorAll('tr'))
          if (tr.querySelectorAll('td') case final cells when cells.isNotEmpty)
            [for (final cell in cells) _clean(cell.text)],
      ];

  static final RegExp _declaration =
      RegExp(r'var\s+xkkcData\s*=\s*(?:new\s+Array\(\s*\)|\[\s*\])\s*;');

  /// Uses of the array that only read it.
  static final RegExp _reads = RegExp(r'xkkcData(?:\.length|\[i\]\s*;)');

  static final RegExp _rowStart = RegExp(
    r'xkkcData(?:\[[^\]]*\]\s*=|\.push\s*\()\s*(?:\[|new\s+Array\s*\()',
  );

  static final RegExp _item = RegExp(
    r'''\s*(?:'((?:[^'\\]|\\.)*)'|"((?:[^"\\]|\\.)*)"|([^,'"\])]*))\s*([,\])])''',
  );

  static List<List<String>> _scriptRows(String script) {
    final writes = script.replaceAll(_declaration, '').replaceAll(_reads, '');
    final starts = _rowStart.allMatches(writes).toList();
    if ('xkkcData'.allMatches(writes).length != starts.length ||
        !_declaration.hasMatch(script)) {
      throw _unrecognized();
    }
    return [for (final start in starts) _readItems(writes, start.end)];
  }

  static List<String> _readItems(String script, int start) {
    final items = <String>[];
    var position = start;
    while (true) {
      final match = _item.matchAsPrefix(script, position);
      if (match == null) throw _unrecognized();
      items.add(
        _clean(
          html_parser
              .parseFragment(match.group(1) ?? match.group(2) ?? match.group(3))
              .text,
        ),
      );
      if (match.group(4) != ',') return items;
      position = match.end;
    }
  }

  static String _clean(String? text) =>
      (text ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();

  static FormatException _unrecognized() =>
      FormatException(appL10n.selectionUnrecognized);
}

/// Offline stand-in for demo mode, with one round of each status.
class DemoCourseSelectionService implements CourseSelectionService {
  const DemoCourseSelectionService(this.session);

  @override
  final NjustSession session;

  @override
  Future<SelectionOverview> fetchRounds() async {
    String day(int offset) => DateTime.now()
        .add(Duration(days: offset))
        .toIso8601String()
        .substring(0, 10);
    SelectionRound round(String category, String stage, int from, int to) =>
        SelectionRound(
          semester: '2026-2027-2',
          category: category,
          stage: stage,
          stageType: '网上选课',
          startText: '${day(from)} 12:30',
          endText: '${day(to)} 23:00',
        );
    return SelectionOverview(
      rounds: [
        round('必修选课', '第一轮（演示）', -9, -5),
        round('专业选修课', '第二轮（演示）', -1, 3),
        round('通识教育选修课', '第三轮（演示）', 6, 9),
      ],
    );
  }
}
