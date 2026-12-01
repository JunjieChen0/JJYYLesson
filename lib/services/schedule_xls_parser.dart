import 'dart:convert';
import 'dart:typed_data';

import '../data/schedule_time_format.dart';
import '../models/course_block_data.dart';
import '../models/course_category_catalog.dart';
import '../models/schedule_result.dart';
import '../models/week_spec.dart';
import 'njust_jwc_service.dart';

/// Parses `.xls` / `.html` / `.csv` timetable files exported from NJUST JWC.
class ScheduleXlsParser {
  const ScheduleXlsParser._();

  static ScheduleResult parseBytes(
    Uint8List bytes, {
    CourseCategoryCatalog? catalog,
    String fileName = 'imported.xls',
  }) {
    final text = utf8.decode(bytes, allowMalformed: true);
    final lower = text.toLowerCase();

    // QiangZhi `xskb_print.do` commonly exports an HTML table wrapped as `.xls`.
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
      '未能识别该 .xls 文件格式。支持教务处导出的 HTML 表格型 .xls 或 CSV 课表文件。',
    );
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
          startSection: start.clamp(1, 13),
          endSection: end.clamp(start.clamp(1, 13), 13),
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
