import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import '../models/course_block_data.dart';
import '../models/course_category_catalog.dart';
import '../models/exam_entry.dart';
import '../models/schedule_result.dart';
import '../models/score_entry.dart';
import '../models/week_spec.dart';
import 'njust_session.dart';

/// Client and HTML parser for NJUST QiangZhi undergraduate academic portal (bkjw).
class NjustJwcService {
  NjustJwcService(this.session);

  final NjustSession session;

  static final Uri scheduleUri = Uri.parse(
    'https://bkjw.njust.edu.cn/njlgdx/xskb/xskb_list.do?Ves632DSdyV=NEW_XSD_PYGL',
  );
  static final Uri scoresUri =
      Uri.parse('https://bkjw.njust.edu.cn/njlgdx/kscj/cjcx_list');
  static final Uri examsUri =
      Uri.parse('https://bkjw.njust.edu.cn/njlgdx/xsks/xsksap_list');

  Future<ScheduleResult> fetchSchedule({
    String? semester,
    CourseCategoryCatalog? catalog,
  }) async {
    final html = semester != null && semester.isNotEmpty
        ? await session.postFormHtml(scheduleUri, {'xnxq01id': semester})
        : await session.getHtml(scheduleUri);
    _assertNotLoginPage(html);
    return parseScheduleHtml(html, catalog: catalog, source: 'bkjw');
  }

  Future<List<ScoreEntry>> fetchScores({String? semester}) async {
    final html = semester != null && semester.isNotEmpty
        ? await session.postFormHtml(scoresUri, {'kksj': semester})
        : await session.getHtml(scoresUri);
    _assertNotLoginPage(html);
    return parseScoresHtml(html);
  }

  Future<List<ExamEntry>> fetchExams({String? semester}) async {
    final html = semester != null && semester.isNotEmpty
        ? await session.postFormHtml(examsUri, {'xnxqid': semester})
        : await session.getHtml(examsUri);
    _assertNotLoginPage(html);
    return parseExamsHtml(html);
  }

  static void _assertNotLoginPage(String html) {
    if ((html.contains('authserver') && html.contains('casLoginForm')) ||
        html.contains('<title>统一身份认证')) {
      throw const IdsLoginException('教务登录态已失效，请重新登录');
    }
  }

  /// Parses QiangZhi `xskb_list.do` HTML (`#kbtable` + optional `#dataList`).
  static ScheduleResult parseScheduleHtml(
    String html, {
    CourseCategoryCatalog? catalog,
    String source = 'bkjw',
  }) {
    final doc = html_parser.parse(html);

    // 1. Available & selected semesters.
    var selectedSemester = '';
    final semesters = <String>[];
    final termSelect = doc.querySelector('#xnxq01id');
    if (termSelect != null) {
      for (final opt in termSelect.querySelectorAll('option')) {
        final val = (opt.attributes['value'] ?? opt.text).trim();
        if (val.isEmpty) continue;
        semesters.add(val);
        if (opt.attributes.containsKey('selected')) {
          selectedSemester = val;
        }
      }
    }
    if (selectedSemester.isEmpty && semesters.isNotEmpty) {
      selectedSemester = semesters.first;
    }

    // 2. Enrich metadata (courseCode & credits) from optional #dataList table.
    final codeByName = <String, String>{};
    final creditByName = <String, double>{};
    final dataTable = doc.querySelector('#dataList');
    if (dataTable != null) {
      final headers = _extractHeaders(dataTable);
      final idxCode = _findColumn(headers, ['课程号', '课程编号', '课程代码']);
      final idxName = _findColumn(headers, ['课程名称', '课程']);
      final idxCredit = _findColumn(headers, ['学分']);
      for (final row in dataTable.querySelectorAll('tr').skip(1)) {
        final cells = row.querySelectorAll('td');
        if (cells.isEmpty || idxName == null || idxName >= cells.length) continue;
        final name = cells[idxName].text.trim();
        if (name.isEmpty) continue;
        if (idxCode != null && idxCode < cells.length) {
          final code = cells[idxCode].text.trim();
          if (code.isNotEmpty) codeByName[name] = code;
        }
        if (idxCredit != null && idxCredit < cells.length) {
          final credit = double.tryParse(cells[idxCredit].text.trim());
          if (credit != null) creditByName[name] = credit;
        }
      }
    }

    // 3. Parse #kbtable grid cells.
    final kbTable = doc.querySelector('#kbtable');
    final courses = <CourseBlockData>[];
    if (kbTable != null) {
      final rows = kbTable.querySelectorAll('tr');
      var bigSectionRow = 0;
      for (final row in rows) {
        final cells = row.querySelectorAll('td');
        if (cells.isEmpty) continue;
        bigSectionRow++;
        final defaultRange = _defaultSectionRangeForRow(
          bigSectionRow,
          row.querySelector('th')?.text ?? '',
        );

        for (var col = 0; col < cells.length && col < 7; col++) {
          final weekday = col + 1;
          final cell = cells[col];
          final contentDiv =
              cell.querySelector('.kbcontent') ?? cell.querySelector('.kbcontent1') ?? cell;
          final blocks = _splitCourseSegments(contentDiv);
          for (var i = 0; i < blocks.length; i++) {
            final parsed = _parseCourseSegment(
              blocks[i],
              weekday: weekday,
              defaultStart: defaultRange.$1,
              defaultEnd: defaultRange.$2,
              codeByName: codeByName,
              creditByName: creditByName,
              catalog: catalog,
              seq: '${bigSectionRow}_${col}_$i',
            );
            if (parsed != null) {
              courses.add(parsed);
            }
          }
        }
      }
    }

    return ScheduleResult(
      semester: selectedSemester,
      availableSemesters: semesters,
      courses: courses,
      syncedAt: DateTime.now(),
      source: source,
    );
  }

  /// Parses QiangZhi `cjcx_list` HTML (`#dataList`).
  static List<ScoreEntry> parseScoresHtml(String html) {
    final doc = html_parser.parse(html);
    final table = doc.querySelector('#dataList') ?? doc.querySelector('table');
    if (table == null) return const [];

    final headers = _extractHeaders(table);
    final idxSemester = _findColumn(headers, ['开课学期', '学期']);
    final idxCode = _findColumn(headers, ['课程编号', '课程代码', '课程号']);
    final idxName = _findColumn(headers, ['课程名称', '课程']);
    final idxScore = _findColumn(headers, ['成绩', '总成绩']);
    final idxCredit = _findColumn(headers, ['学分']);
    final idxGpa = _findColumn(headers, ['绩点']);
    final idxAttr = _findColumn(headers, ['课程属性']);
    final idxNature = _findColumn(headers, ['课程性质']);
    final idxExam = _findColumn(headers, ['考试性质']);

    if (idxName == null || idxScore == null) return const [];

    final entries = <ScoreEntry>[];
    var rowIdx = 0;
    for (final row in table.querySelectorAll('tr').skip(1)) {
      final cells = row.querySelectorAll('td');
      if (cells.length <= idxName || cells.length <= idxScore) continue;
      final name = cells[idxName].text.trim();
      final scoreText = cells[idxScore].text.trim();
      if (name.isEmpty || scoreText.isEmpty) continue;

      final semester = (idxSemester != null && idxSemester < cells.length)
          ? cells[idxSemester].text.trim()
          : '';
      final code = (idxCode != null && idxCode < cells.length)
          ? cells[idxCode].text.trim()
          : '';
      final credit = (idxCredit != null && idxCredit < cells.length)
          ? (double.tryParse(cells[idxCredit].text.trim()) ?? 0.0)
          : 0.0;
      final gpa = (idxGpa != null && idxGpa < cells.length)
          ? double.tryParse(cells[idxGpa].text.trim())
          : null;

      entries.add(
        ScoreEntry(
          id: 'score_${semester}_${code}_${rowIdx++}',
          semester: semester,
          courseCode: code,
          courseName: name,
          scoreText: scoreText,
          credit: credit,
          gpa: gpa,
          courseAttribute: (idxAttr != null && idxAttr < cells.length)
              ? cells[idxAttr].text.trim()
              : '',
          courseNature: (idxNature != null && idxNature < cells.length)
              ? cells[idxNature].text.trim()
              : '',
          examType: (idxExam != null && idxExam < cells.length)
              ? cells[idxExam].text.trim()
              : '',
        ),
      );
    }
    return entries;
  }

  /// Parses QiangZhi `xsksap_list` HTML (`#dataList`).
  static List<ExamEntry> parseExamsHtml(String html) {
    final doc = html_parser.parse(html);
    final table = doc.querySelector('#dataList') ?? doc.querySelector('table');
    if (table == null) return const [];

    final headers = _extractHeaders(table);
    final idxCode = _findColumn(headers, ['课程编号', '课程代码']);
    final idxName = _findColumn(headers, ['课程名称', '课程']);
    final idxTime = _findColumn(headers, ['考试时间', '时间']);
    final idxRoom = _findColumn(headers, ['考场', '考试地点', '地点']);
    final idxSeat = _findColumn(headers, ['座位号', '座号']);
    final idxCampus = _findColumn(headers, ['校区']);

    if (idxName == null) return const [];

    final entries = <ExamEntry>[];
    var idx = 0;
    for (final row in table.querySelectorAll('tr').skip(1)) {
      final cells = row.querySelectorAll('td');
      if (cells.length <= idxName) continue;
      final name = cells[idxName].text.trim();
      if (name.isEmpty) continue;

      final timeText = (idxTime != null && idxTime < cells.length)
          ? cells[idxTime].text.trim()
          : '';
      final parsedTimes = _parseExamTimeRange(timeText);

      entries.add(
        ExamEntry(
          id: 'exam_${idx++}_${name.hashCode}',
          courseName: name,
          courseCode: (idxCode != null && idxCode < cells.length)
              ? cells[idxCode].text.trim()
              : '',
          startDateTime: parsedTimes.$1,
          endDateTime: parsedTimes.$2,
          timeText: timeText,
          room: (idxRoom != null && idxRoom < cells.length)
              ? cells[idxRoom].text.trim()
              : '',
          seat: (idxSeat != null && idxSeat < cells.length)
              ? cells[idxSeat].text.trim()
              : '',
          campus: (idxCampus != null && idxCampus < cells.length)
              ? cells[idxCampus].text.trim()
              : '',
        ),
      );
    }
    return entries;
  }

  static (DateTime?, DateTime?) _parseExamTimeRange(String raw) {
    final m = RegExp(
      r'(\d{4})[-/年](\d{1,2})[-/月](\d{1,2})[日\sT]*(\d{1,2}):(\d{2})\s*[-~至]\s*(\d{1,2}):(\d{2})',
    ).firstMatch(raw);
    if (m == null) return (null, null);
    final y = int.parse(m.group(1)!);
    final mo = int.parse(m.group(2)!);
    final d = int.parse(m.group(3)!);
    final sh = int.parse(m.group(4)!);
    final sm = int.parse(m.group(5)!);
    final eh = int.parse(m.group(6)!);
    final em = int.parse(m.group(7)!);
    return (DateTime(y, mo, d, sh, sm), DateTime(y, mo, d, eh, em));
  }

  static List<String> _extractHeaders(dom.Element table) {
    final firstRow = table.querySelector('tr');
    if (firstRow == null) return const [];
    return firstRow
        .querySelectorAll('th, td')
        .map((e) => e.text.replaceAll(RegExp(r'\s+'), '').trim())
        .toList();
  }

  static int? _findColumn(List<String> headers, List<String> candidates) {
    for (final candidate in candidates) {
      final exact = headers.indexOf(candidate);
      if (exact >= 0) return exact;
    }
    for (final candidate in candidates) {
      for (var i = 0; i < headers.length; i++) {
        if (headers[i].contains(candidate)) return i;
      }
    }
    return null;
  }

  static (int, int) _defaultSectionRangeForRow(int row, String thText) {
    final explicit = RegExp(r'(\d{1,2})\s*[-~]\s*(\d{1,2})').firstMatch(thText);
    if (explicit != null) {
      return (
        int.parse(explicit.group(1)!).clamp(1, 13),
        int.parse(explicit.group(2)!).clamp(1, 13),
      );
    }
    switch (row) {
      case 1:
        return (1, 2);
      case 2:
        return (3, 5);
      case 3:
        return (6, 7);
      case 4:
        return (8, 10);
      case 5:
        return (11, 13);
      default:
        final s = ((row - 1) * 2 + 1).clamp(1, 13);
        return (s, (s + 1).clamp(1, 13));
    }
  }

  static List<String> _splitCourseSegments(dom.Element contentDiv) {
    final inner = contentDiv.innerHtml.trim();
    if (inner.isEmpty || inner == '&nbsp;') return const [];
    return inner
        .split(RegExp(r'-{5,}(?:<br\s*/?>)?'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty && s != '&nbsp;')
        .toList();
  }

  static CourseBlockData? _parseCourseSegment(
    String segmentHtml, {
    required int weekday,
    required int defaultStart,
    required int defaultEnd,
    required Map<String, String> codeByName,
    required Map<String, double> creditByName,
    CourseCategoryCatalog? catalog,
    required String seq,
  }) {
    final frag = html_parser.parseFragment(segmentHtml);
    final teacher = frag.querySelector('font[title*="老师"], font[title*="教师"]')?.text.trim() ?? '';
    final weekText = frag.querySelector('font[title*="周次"]')?.text.trim() ?? '';
    final classroom = frag.querySelector('font[title*="教室"], font[title*="地点"]')?.text.trim() ?? '';
    final groupName = frag.querySelector('font[title*="分组"]')?.text.trim();

    // Extract course name from text lines before <font> tags.
    final normalizedHtml = segmentHtml
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
    final plainLines = html_parser
        .parseFragment(normalizedHtml)
        .text!
        .split('\n')
        .map((l) => l.replaceAll('\u00A0', ' ').trim())
        .where((l) => l.isNotEmpty)
        .toList();

    if (plainLines.isEmpty) return null;

    // Exclude lines matching teacher/week/classroom/group to obtain course name.
    String courseName = '';
    for (final line in plainLines) {
      if (line == teacher ||
          line == weekText ||
          line == classroom ||
          line == groupName) {
        continue;
      }
      courseName = line;
      break;
    }
    if (courseName.isEmpty) return null;

    // Parse explicit section range if present in weekText, e.g. "1-16(周)[02-03节]".
    var startSection = defaultStart;
    var endSection = defaultEnd;
    final secMatch = RegExp(r'\[(\d{1,2})(?:-(\d{1,2}))?[^\]]*节\]')
        .firstMatch(weekText);
    if (secMatch != null) {
      startSection = int.parse(secMatch.group(1)!).clamp(1, 13);
      endSection =
          int.parse(secMatch.group(2) ?? secMatch.group(1)!).clamp(startSection, 13);
    }

    final weekSpec = WeekSpec.parse(
      weekText.isNotEmpty ? weekText : '1-16(周)',
    );
    final code = codeByName[courseName] ?? '';
    final credits = creditByName[courseName];
    final category = catalog?.resolveCategory(courseCode: code);

    return CourseBlockData(
      id: 'jwc_${seq}_${courseName.hashCode}',
      name: courseName,
      courseCode: code,
      teacher: teacher,
      classroom: classroom,
      weekday: weekday,
      startSection: startSection,
      endSection: endSection,
      weekSpec: weekSpec,
      credits: credits,
      category: category,
      groupName: (groupName != null && groupName.isNotEmpty) ? groupName : null,
    );
  }
}
