import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/services/backup_service.dart';
import 'package:njust_schedule/services/calendar_export_service.dart';
import 'package:njust_schedule/services/demo_data.dart';
import 'package:njust_schedule/services/schedule_xls_parser.dart';

void main() {
  test('BackupService round-trip preserves schedule, scores, exams, and settings', () {
    final payload = BackupPayload(
      schemaVersion: BackupService.currentSchemaVersion,
      exportedAt: DateTime(2026, 3, 1, 10, 0),
      schedule: DemoData.schedule(),
      customCourses: const [],
      adjustments: const [],
      scores: DemoData.scores(),
      exams: DemoData.exams(),
      settings: const AppSettings(colorSetId: 'morandi', showWeekend: false),
    );

    final bytes = BackupService.encodeBackupBytes(payload);
    final restored = BackupService.decodeBackupBytes(bytes);

    expect(restored.schedule?.courses.length, payload.schedule?.courses.length);
    expect(restored.scores.length, payload.scores.length);
    expect(restored.exams.length, payload.exams.length);
    expect(restored.settings.colorSetId, 'morandi');
    expect(restored.settings.showWeekend, isFalse);
  });

  test('ScheduleXlsParser parses HTML-in-xls and CalendarExportService outputs valid ICS', () {
    const htmlXls = '''
    <html><body><table id="kbtable">
      <tr><th></th><th>周一</th><th>周二</th><th>周三</th><th>周四</th><th>周五</th><th>周六</th><th>周日</th></tr>
      <tr><th>第一大节</th><td><div class="kbcontent">算法设计<br/><font title="老师">王教授</font><br/><font title="周次(节次)">1-4(周)[01-02节]</font><br/><font title="教室">二教 201</font></div></td><td></td><td></td><td></td><td></td><td></td><td></td></tr>
    </table></body></html>
    ''';
    final parsed = ScheduleXlsParser.parseBytes(
      Uint8List.fromList(utf8.encode(htmlXls)),
      fileName: 'xskb.xls',
    );
    expect(parsed.courses, hasLength(1));

    final ics = CalendarExportService.generateIcs(
      baseCourses: parsed.courses,
      adjustments: const [],
      semesterStartDate: DateTime(2026, 2, 23),
      totalWeeks: 4,
    );
    expect(ics, contains('BEGIN:VCALENDAR'));
    expect(ics, contains('BEGIN:VEVENT'));
    expect(ics, contains('DTSTART;TZID=Asia/Shanghai:20260223T080000'));
    expect(ics, contains('SUMMARY:算法设计'));
    expect(ics, contains('END:VCALENDAR'));
  });
}
