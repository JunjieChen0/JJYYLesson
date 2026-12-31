import 'dart:convert';

import 'package:html/parser.dart' as html_parser;

import '../l10n/l10n.dart';
import '../models/course_selection.dart';
import 'course_selection_parser.dart';
import 'njust_jwc_service.dart';
import 'njust_session.dart';

/// The request may have reached JWC, but its answer did not come back.
class SelectionOutcomeUnknown implements Exception {
  const SelectionOutcomeUnknown();
}

/// JWC's course selection: rounds, their classes, selecting and dropping.
class CourseSelectionService {
  const CourseSelectionService(this.session);

  final NjustSession session;

  static final Uri roundsUri =
      Uri.parse('https://bkjw.njust.edu.cn/njlgdx/xk/AccessToXk');

  /// JWC is overloaded while selection is open: even small pages take many
  /// seconds. Giving up early would leave the outcome of a request unknown.
  static const Duration timeout = Duration(seconds: 60);

  static Uri coursesUri(SelectionEntry entry) => roundsUri.replace(
        path: '/njlgdx/xk/getXkInfo',
        queryParameters: {
          'jx0502zbid': entry.roundId,
          'jx0502id': entry.selectionId,
          'xklb': entry.category,
        },
      );

  Future<SelectionOverview> fetchRounds() async {
    final html = await session.getHtml(
      roundsUri,
      headers: _referer(NjustJwcService.xsMainUri),
      timeout: timeout,
    );
    NjustJwcService.assertValidJwcPage(html, pageLabel: '选课中心');
    return parseRounds(html);
  }

  Future<SelectionCourses> fetchCourses(SelectionEntry entry) async {
    final html = await session.getHtml(
      coursesUri(entry),
      headers: _referer(roundsUri),
      timeout: timeout,
    );
    NjustJwcService.assertValidJwcPage(html, pageLabel: '选课中心');
    return parseCourses(html);
  }

  /// Selects [item]. Sent once and never repeated by itself.
  Future<SelectionReply> select(SelectionEntry entry, SelectionClass item) =>
      _send('processXk', 'xkFlag', entry, item, item.submitFields);

  /// Drops [item]. Sent once and never repeated by itself.
  Future<SelectionReply> drop(SelectionEntry entry, SelectionClass item) =>
      _send('processTx', 'txFlag', entry, item, const {});

  Future<SelectionReply> _send(
    String action,
    String doneKey,
    SelectionEntry entry,
    SelectionClass item,
    Map<String, String> fields,
  ) async {
    final String body;
    try {
      final result = await session.postEncodedFormResponse(
        roundsUri.replace(path: '/njlgdx/xk/$action'),
        Uri(
          queryParameters: {
            'jx0502id': entry.selectionId,
            'jx0404id': item.id,
            'jx0502zbid': entry.roundId,
            ...fields,
          },
        ).query,
        headers: {
          ..._referer(coursesUri(entry)),
          'X-Requested-With': 'XMLHttpRequest',
          'Accept': 'application/json, text/javascript, */*; q=0.01',
        },
        timeout: timeout,
      );
      body = utf8.decode(result.response.bodyBytes, allowMalformed: true);
    } catch (e) {
      session.log.error('JWC', '选课请求没有收到答复 ($action): ${e.runtimeType}');
      throw const SelectionOutcomeUnknown();
    }
    try {
      return parseReply(body, doneKey);
    } on SelectionOutcomeUnknown {
      // A sign-in page means that JWC did not act.
      try {
        NjustJwcService.assertValidJwcPage(body, pageLabel: '选课中心');
      } on IdsLoginException {
        rethrow;
      } catch (_) {
        // Some other page: the outcome stays unknown.
      }
      session.log.error('JWC', '选课答复无法识别 ($action, len=${body.length})');
      rethrow;
    }
  }

  Map<String, String> _referer(Uri uri) =>
      {'Referer': session.resolveTargetUri(uri).toString()};

  /// [doneKey] tells whether it worked: `xkFlag` or `txFlag`.
  static SelectionReply parseReply(String body, String doneKey) {
    final Object? json;
    try {
      json = jsonDecode(body);
    } on FormatException {
      throw const SelectionOutcomeUnknown();
    }
    if (json is! Map) throw const SelectionOutcomeUnknown();
    final message = cleanSelectionText('${json['msgContent'] ?? ''}');
    // The page's own check: 2 and 3 mean that a filter turned it away.
    final isTurnedAway = const {'2', '3'}.contains('${json['flag1']}');
    return switch ('${json[doneKey]}') {
      _ when isTurnedAway => SelectionReply(isDone: false, message: message),
      'true' || '1' => SelectionReply(isDone: true, message: message),
      'false' || '0' => SelectionReply(isDone: false, message: message),
      _ => throw const SelectionOutcomeUnknown(),
    };
  }

  static const _roundHeaders = [
    '学年学期',
    '选课类别',
    '选课阶段',
    '选课开始时间',
    '选课结束时间',
  ];

  static SelectionOverview parseRounds(String html) {
    final script = SelectionScript(html);
    final rows = script.rows('xkkcData', width: 9);
    if (rows == null || !_hasHeaders(html, _roundHeaders)) {
      throw _unrecognized();
    }
    return SelectionOverview(
      rounds: [
        for (final row in rows)
          SelectionRound(
            semester: cleanSelectionText(row[0]),
            category: cleanSelectionText(row[1]),
            stage: cleanSelectionText(row[2]),
            stageType: cleanSelectionText(row[3]),
            startText: cleanSelectionText(row[4]),
            endText: cleanSelectionText(row[5]),
            entry: SelectionEntry(
              roundId: row[6],
              selectionId: row[7],
              category: row[8],
            ),
          ),
      ],
      notice: script.notice,
    );
  }

  static const _courseHeaders = ['课程名称', '余量', '教师', '周次', '时间', '学分'];

  static SelectionCourses parseCourses(String html) {
    final script = SelectionScript(html);
    final offered = script.rows('xkkcData', width: 32);
    final selected = script.rows('yxkcData', width: 23);
    if (offered == null ||
        selected == null ||
        !_hasHeaders(html, _courseHeaders)) {
      throw _unrecognized();
    }
    final selectedIds = {for (final row in selected) row[0]};
    return SelectionCourses(
      offered: [
        for (final row in offered)
          if (!selectedIds.contains(row[11])) _offered(row),
      ],
      selected: [for (final row in selected) _selected(row)],
    );
  }

  static SelectionClass _offered(List<String> row) => SelectionClass(
        id: row[11],
        name: cleanSelectionText(row[1]),
        code: cleanSelectionText(row[12]),
        teacher: cleanSelectionText(row[7]),
        department: cleanSelectionText(row[2]),
        credits: cleanSelectionText(row[4]),
        nature: cleanSelectionText(row[3]),
        weeks: selectionLines(row[8]),
        times: selectionLines(row[9]),
        place: cleanSelectionText(row[10]),
        remaining: cleanSelectionText(row[5]),
        group: cleanSelectionText(row[19]),
        remark: cleanSelectionText(row[31]),
        canAct: row[30] != '1',
        submitFields: {
          'xf': row[4],
          'kch': row[12],
          'zxs': row[15],
          'kcsx': row[14],
          'szkcfl': row[20],
          'kkzcmx': row[21],
          'kcsjmx': row[22],
        },
      );

  static SelectionClass _selected(List<String> row) => SelectionClass(
        id: row[0],
        name: cleanSelectionText(row[1]),
        code: cleanSelectionText(row[22]),
        teacher: cleanSelectionText(row[10]),
        department: cleanSelectionText(row[2]),
        credits: cleanSelectionText(row[4]),
        nature: cleanSelectionText(row[12]),
        weeks: selectionLines(row[5]),
        times: selectionLines(row[6]),
        place: cleanSelectionText(row[9]),
        stage: cleanSelectionText(row[3]),
        canAct: row[13] != '1',
      );

  static bool _hasHeaders(String html, List<String> wanted) =>
      html_parser.parse(html).querySelectorAll('table').any((table) {
        final headers = {
          for (final th in table.querySelectorAll('th'))
            cleanSelectionText(th.text),
        };
        return headers.containsAll(wanted);
      });

  static FormatException _unrecognized() =>
      FormatException(appL10n.selectionUnrecognized);
}

/// Offline stand-in for demo mode, with one round of each status.
class DemoCourseSelectionService extends CourseSelectionService {
  DemoCourseSelectionService(super.session);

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
          entry: const SelectionEntry(
            roundId: 'demo',
            selectionId: 'demo',
            category: 'demo',
          ),
        );
    return SelectionOverview(
      rounds: [
        round('必修选课', '第一轮（演示）', -9, -5),
        round('专业选修课', '第二轮（演示）', -1, 3),
        round('通识教育选修课', '第三轮（演示）', 6, 9),
      ],
    );
  }

  static SelectionClass _class(
    String id,
    String name,
    String teacher,
    String time, {
    String remaining = '',
    bool canAct = true,
  }) =>
      SelectionClass(
        id: id,
        name: name,
        code: 'DEMO${id.substring(0, 1)}',
        teacher: teacher,
        department: '演示学院',
        credits: '2.0',
        nature: '任选',
        weeks: const ['1-8'],
        times: [time],
        place: 'Ⅳ-A101',
        remaining: remaining,
        canAct: canAct,
      );

  SelectionCourses _courses = SelectionCourses(
    offered: [
      _class('11', '数字图像处理', '教师甲', '星期一(04-05小节)', remaining: '36'),
      _class('12', '数字图像处理', '教师乙', '星期三(04-05小节)', remaining: '12'),
      _class('21', '博弈论基础', '教师丙', '星期四(08-10小节)', remaining: '0'),
    ],
    selected: [
      _class('31', '操作系统', '教师丁', '星期三(04-05小节)', canAct: false),
      _class('41', '艺术鉴赏', '教师戊', '星期五(06-07小节)'),
    ],
  );

  @override
  Future<SelectionCourses> fetchCourses(SelectionEntry entry) async => _courses;

  @override
  Future<SelectionReply> select(
    SelectionEntry entry,
    SelectionClass item,
  ) async {
    _courses = SelectionCourses(
      offered: [
        for (final other in _courses.offered)
          if (other.id != item.id) other,
      ],
      selected: [..._courses.selected, item],
    );
    return const SelectionReply(isDone: true, message: '选课成功（演示）');
  }

  @override
  Future<SelectionReply> drop(SelectionEntry entry, SelectionClass item) async {
    _courses = SelectionCourses(
      offered: [..._courses.offered, item],
      selected: [
        for (final other in _courses.selected)
          if (other.id != item.id) other,
      ],
    );
    return const SelectionReply(isDone: true, message: '退选成功（演示）');
  }
}
