import 'dart:convert';
import 'dart:typed_data';

import 'package:charset/charset.dart';

import '../data/schedule_time_format.dart';
import '../models/course_block_data.dart';
import '../models/course_category_catalog.dart';
import '../models/schedule_result.dart';
import '../models/week_spec.dart';
import 'biff_xls_reader.dart';
import 'njust_jwc_service.dart';

/// Parses `.xls` (BIFF8 or HTML-wrapped) / `.html` / `.csv` timetable files from NJUST JWC.
class ScheduleXlsParser {
  const ScheduleXlsParser._();

  static bool isBiffXls(Uint8List bytes) =>
      bytes.length >= 8 &&
      bytes[0] == 0xD0 &&
      bytes[1] == 0xCF &&
      bytes[2] == 0x11 &&
      bytes[3] == 0xE0 &&
      bytes[4] == 0xA1 &&
      bytes[5] == 0xB1 &&
      bytes[6] == 0x1A &&
      bytes[7] == 0xE1;

  static ScheduleResult parseBytes(
    Uint8List bytes, {
    CourseCategoryCatalog? catalog,
    String fileName = 'imported.xls',
  }) {
    if (isBiffXls(bytes)) {
      final rows = readBiffFirstSheetRows(bytes);
      final parsed = parseBiffRows(
        rows,
        catalog: catalog,
        source: 'xls-biff:$fileName',
      );
      if (parsed.courses.isNotEmpty) {
        return parsed;
      }
    }

    final text = _decodeTextBytes(bytes);
    final lower = text.toLowerCase();

    // QiangZhi `xskb_print.do` or web export often returns an HTML table wrapped as `.xls`.
    if (lower.contains('<table') || lower.contains('<html')) {
      final parsed = NjustJwcService.parseScheduleHtml(
        text,
        catalog: catalog,
        source: 'xls-html:$fileName',
      );
      if (parsed.courses.isNotEmpty) {
        return parsed;
      }
      final fallback = _parseGenericHtmlGrid(text, catalog: catalog, fileName: fileName);
      if (fallback.courses.isNotEmpty) {
        return fallback;
      }
    }

    // CSV / TSV structured import fallback:
    // Columns: 课程名称,教师,教室,星期(1-7),开始节次,结束节次,周次[,课程代码,学分]
    final csvParsed = _parseDelimitedText(text, catalog: catalog, fileName: fileName);
    if (csvParsed.courses.isNotEmpty) {
      return csvParsed;
    }

    throw const FormatException(
      '未能识别该 .xls 文件格式。支持教务处导出的 BIFF8 .xls、HTML 表格型 .xls 或 CSV 课表文件。',
    );
  }

  static String _decodeTextBytes(Uint8List bytes) {
    final probe = utf8.decode(bytes.take(2048).toList(), allowMalformed: true).toLowerCase();
    if (probe.contains('charset=gbk') ||
        probe.contains('charset=gb2312') ||
        probe.contains('charset="gbk"') ||
        probe.contains('charset="gb2312"')) {
      return gbk.decode(bytes, allowMalformed: true);
    }
    try {
      return utf8.decode(bytes);
    } catch (_) {
      return gbk.decode(bytes, allowMalformed: true);
    }
  }

  /// Parses a 2D worksheet grid (e.g. from BIFF8 `xskb_print.do` `.xls` export).
  static ScheduleResult parseBiffRows(
    List<List<String>> rows, {
    CourseCategoryCatalog? catalog,
    String source = 'xls-biff',
  }) {
    if (rows.isEmpty) {
      return const ScheduleResult(semester: '', courses: []);
    }

    var semester = '';
    for (final row in rows.take(5)) {
      for (final cell in row) {
        final termMatch = RegExp(r'(\d{4}-\d{4}-[12])').firstMatch(cell);
        if (termMatch != null) {
          semester = termMatch.group(1)!;
          break;
        }
      }
      if (semester.isNotEmpty) break;
    }

    var headerRowIdx = -1;
    final colToWeekday = <int, int>{};
    for (var r = 0; r < rows.length && r < 10; r++) {
      final candidate = <int, int>{};
      for (var c = 0; c < rows[r].length; c++) {
        final weekday = _matchWeekdayHeader(rows[r][c]);
        if (weekday != null) {
          candidate[c] = weekday;
        }
      }
      if (candidate.length >= 5) {
        headerRowIdx = r;
        colToWeekday.addAll(candidate);
        break;
      }
    }

    if (headerRowIdx < 0 || colToWeekday.isEmpty) {
      return ScheduleResult(
        semester: semester,
        courses: const [],
        syncedAt: ScheduleTimeFormat.nowBeijing(),
        source: source,
      );
    }

    final courses = <CourseBlockData>[];
    final minWeekdayCol = colToWeekday.keys.reduce((a, b) => a < b ? a : b);
    var bigSectionRow = 0;
    for (var r = headerRowIdx + 1; r < rows.length; r++) {
      final row = rows[r];
      if (row.every((c) => c.trim().isEmpty)) continue;
      final labelCols = minWeekdayCol > 0
          ? row
              .take(minWeekdayCol)
              .map((c) => c.trim())
              .where((c) => c.isNotEmpty)
          : (row.isNotEmpty ? [row.first.trim()] : const <String>[]);
      final rowLabel = labelCols.join(' ');
      if (rowLabel.contains('备注') ||
          rowLabel.contains('实践') ||
          rowLabel.contains('打印时间') ||
          rowLabel.contains('合计') ||
          rowLabel.contains('说明')) {
        continue;
      }

      bigSectionRow++;
      final defaultRange = NjustJwcService.defaultSectionRangeForRow(
        bigSectionRow,
        rowLabel,
      );

      for (final entry in colToWeekday.entries) {
        if (entry.key >= row.length) continue;
        final rawCell = row[entry.key];
        if (rawCell.trim().isEmpty) continue;
        courses.addAll(
          parseGridTextCell(
            rawCell,
            weekday: entry.value,
            defaultStart: defaultRange.$1,
            defaultEnd: defaultRange.$2,
            catalog: catalog,
            seqPrefix: 'xls_${r}_${entry.key}',
          ),
        );
      }
    }

    return ScheduleResult(
      semester: semester,
      courses: courses,
      syncedAt: ScheduleTimeFormat.nowBeijing(),
      source: source,
    );
  }

  static final RegExp _singleLessonHoursPattern = RegExp(
    r'(?<![总共计讲课实验上机理论实践\d])(\d{1,2})\s*学时',
  );
  static final RegExp _pureHoursLinePattern = RegExp(
    r'^[（(\[]?\s*(?:[总共计讲课实验上机理论实践]{1,4}\s*[:：]?\s*)?\d{1,3}\s*学时\s*[)）\]]?$',
  );
  static final RegExp _weekLinePattern = RegExp(
    r'(?:\d{1,2}\s*[-~,、]\s*\d{1,2}|\b\d{1,2})\s*[（(\[]?\s*(?:单|双|全)?周\s*[)）\]]?|第\s*\d{1,2}\s*周|\[\d{1,2}',
  );

  /// Extracts per-session class hours (e.g. `2学时`, `3学时`) while ignoring total hours.
  static int? extractLessonHours(String text) {
    final normalized = text.replaceAll('\u00A0', ' ').trim();
    if (normalized.isEmpty) return null;
    for (final m in _singleLessonHoursPattern.allMatches(normalized)) {
      final hours = int.tryParse(m.group(1)!);
      if (hours != null && hours >= 1 && hours <= 6) {
        return hours;
      }
    }
    return null;
  }

  /// Removes single-session `N学时` tags so [WeekSpec.parse] does not misread them as week numbers.
  static String stripLessonHours(String text) => text
      .replaceAll(
        RegExp(
          r'[（(\[]?\s*(?<![总共计讲课实验上机理论实践\d])\d{1,2}\s*学时\s*[)）\]]?',
        ),
        ' ',
      )
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static bool looksLikeWeekLine(String line) =>
      _weekLinePattern.hasMatch(line.replaceAll('\u00A0', ' ').trim());

  static bool isPureHoursLine(String line) =>
      _pureHoursLinePattern.hasMatch(line.replaceAll('\u00A0', ' ').trim());

  /// Parses an individual timetable cell string (which may contain 1 or more courses).
  static List<CourseBlockData> parseGridTextCell(
    String rawCell, {
    required int weekday,
    required int defaultStart,
    required int defaultEnd,
    CourseCategoryCatalog? catalog,
    String seqPrefix = 'cell',
  }) {
    final normalized = rawCell
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll('\u00A0', ' ')
        .trim();
    if (normalized.isEmpty) return const [];

    final segments = _splitExcelCellBlocks(normalized);
    final results = <CourseBlockData>[];

    for (var i = 0; i < segments.length; i++) {
      final lines = segments[i]
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();
      if (lines.isEmpty) continue;

      final courseName = lines.first;
      var teacher = '';
      var weekText = '';
      var classroom = '';
      var startSection = defaultStart;
      var endSection = defaultEnd;

      final explicit = NjustJwcService.extractExplicitSectionRange(segments[i]);
      if (explicit != null) {
        startSection = explicit.$1;
        endSection = explicit.$2;
      } else {
        final hours = extractLessonHours(segments[i]);
        if (hours != null) {
          startSection = defaultStart;
          endSection = (defaultStart + hours - 1).clamp(defaultStart, defaultEnd);
        }
      }

      for (final line in lines.skip(1)) {
        if (isPureHoursLine(line)) {
          continue;
        }
        if (weekText.isEmpty &&
            (looksLikeWeekLine(line) || RegExp(r'\[\d{1,2}').hasMatch(line))) {
          weekText = line;
          continue;
        }
        if (classroom.isEmpty && _looksLikeClassroom(line)) {
          classroom = line;
          continue;
        }
        if (teacher.isEmpty) {
          teacher = line;
          continue;
        }
        if (classroom.isEmpty) {
          classroom = line;
        }
      }

      final cleanWeekInput =
          weekText.isNotEmpty ? stripLessonHours(weekText) : '1-16(周)';
      results.add(
        CourseBlockData(
          id: '${seqPrefix}_${i}_${courseName.hashCode}',
          name: courseName,
          teacher: teacher,
          classroom: classroom,
          weekday: weekday,
          startSection: startSection,
          endSection: endSection,
          weekSpec: WeekSpec.parse(
            cleanWeekInput.isNotEmpty ? cleanWeekInput : '1-16(周)',
          ),
          category: null,
        ),
      );
    }
    return results;
  }

  static List<String> _splitExcelCellBlocks(String text) {
    final rawChunks = text
        .split(RegExp(r'\n\s*-{4,}\s*\n|\n\s*\n+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final expanded = <String>[];
    for (final chunk in rawChunks) {
      final lines = chunk
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();
      final weekLineCount = lines.where(looksLikeWeekLine).length;
      if (weekLineCount <= 1) {
        expanded.add(chunk);
        continue;
      }

      // Split concatenated multi-course entries in a single Excel cell (Course, Teacher, Week[Sec]/Hours, Room).
      final current = <String>[];
      var sawWeekInCurrent = false;
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        current.add(line);
        if (looksLikeWeekLine(line)) {
          sawWeekInCurrent = true;
          var trailingCount = 0;
          while (trailingCount < 3 &&
              i + 1 < lines.length &&
              (isPureHoursLine(lines[i + 1]) ||
                  _looksLikeClassroom(lines[i + 1]))) {
            i++;
            trailingCount++;
            current.add(lines[i]);
          }
          if (i + 1 < lines.length) {
            expanded.add(current.join('\n'));
            current.clear();
            sawWeekInCurrent = false;
          }
        }
      }
      if (current.isNotEmpty && sawWeekInCurrent) {
        expanded.add(current.join('\n'));
      } else if (current.isNotEmpty) {
        if (expanded.isEmpty) {
          expanded.add(current.join('\n'));
        } else {
          expanded[expanded.length - 1] =
              '${expanded.last}\n${current.join('\n')}';
        }
      }
    }
    return expanded;
  }

  static bool _looksLikeClassroom(String line) =>
      NjustJwcService.looksLikeClassroomLine(line);

  static int? _matchWeekdayHeader(String raw) {
    final s = raw.replaceAll(RegExp(r'\s+'), '');
    if (s.contains('星期一') || s == '周一') return DateTime.monday;
    if (s.contains('星期二') || s == '周二') return DateTime.tuesday;
    if (s.contains('星期三') || s == '周三') return DateTime.wednesday;
    if (s.contains('星期四') || s == '周四') return DateTime.thursday;
    if (s.contains('星期五') || s == '周五') return DateTime.friday;
    if (s.contains('星期六') || s == '周六') return DateTime.saturday;
    if (s.contains('星期日') || s.contains('星期天') || s == '周日' || s == '周天') {
      return DateTime.sunday;
    }
    return null;
  }

  static ScheduleResult _parseGenericHtmlGrid(
    String html, {
    CourseCategoryCatalog? catalog,
    required String fileName,
  }) {
    // Reuse NjustJwcService's HTML table parsing by wrapping any table without id="kbtable".
    final patched = html.replaceFirst(
      RegExp(r'<table\b', caseSensitive: false),
      '<table id="kbtable"',
    );
    return NjustJwcService.parseScheduleHtml(
      patched,
      catalog: catalog,
      source: 'xls-table:$fileName',
    );
  }

  static ScheduleResult _parseDelimitedText(
    String text, {
    CourseCategoryCatalog? catalog,
    required String fileName,
  }) {
    final lines = text
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.isEmpty) {
      return const ScheduleResult(semester: '', courses: []);
    }

    final sep = lines.first.contains('\t') ? '\t' : ',';
    final courses = <CourseBlockData>[];
    for (var i = 0; i < lines.length; i++) {
      final cols = lines[i].split(sep).map((c) => c.trim()).toList();
      if (cols.length < 7) continue;
      final weekday = int.tryParse(cols[3]);
      final start = int.tryParse(cols[4]);
      final end = int.tryParse(cols[5]);
      if (weekday == null || start == null || end == null) {
        continue; // Likely header row
      }
      final code = cols.length > 7 ? cols[7] : '';
      final credit = cols.length > 8 ? double.tryParse(cols[8]) : null;
      courses.add(
        CourseBlockData(
          id: 'csv_${i}_${cols[0].hashCode}',
          name: cols[0],
          teacher: cols[1],
          classroom: cols[2],
          weekday: weekday.clamp(1, 7),
          startSection: start.clamp(1, ScheduleTimeFormat.maxSection),
          endSection: end.clamp(
            start.clamp(1, ScheduleTimeFormat.maxSection),
            ScheduleTimeFormat.maxSection,
          ),
          weekSpec: WeekSpec.parse(cols[6]),
          courseCode: code,
          credits: credit,
          category: catalog?.resolveCategory(courseCode: code),
        ),
      );
    }
    return ScheduleResult(
      semester: '',
      courses: courses,
      syncedAt: ScheduleTimeFormat.nowBeijing(),
      source: 'csv:$fileName',
    );
  }
}
