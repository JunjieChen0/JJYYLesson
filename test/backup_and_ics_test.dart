import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/models/cet_score_entry.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/services/backup_service.dart';
import 'package:njust_schedule/services/calendar_export_service.dart';
import 'package:njust_schedule/services/schedule_xls_parser.dart';

void main() {
  test('BackupService round-trip preserves schedule, scores, exams, and settings', () {
    final schedule = ScheduleResult(
      semester: '2025-2026-2',
      semesterStartDate: DateTime(2026, 2, 23),
      courses: [
        CourseBlockData(
          id: 'c1',
          name: '高等数学（下）',
          weekday: 1,
          startSection: 1,
          endSection: 2,
          weekSpec: WeekSpec.parse('1-16(周)'),
        ),
      ],
    );
    const scores = [
      ScoreEntry(
        id: 's1',
        semester: '2025-2026-1',
        courseName: '高等数学（上）',
        scoreText: '92',
        credit: 5.0,
      ),
    ];
    const cetScores = [
      CetScoreEntry(
        id: 'cet1',
        examName: '大学英语四级',
        scoreText: '568',
        writtenScore: '568',
        totalScore: '568',
        examDate: '2025-06-14',
      ),
    ];
    final exams = [
      ExamEntry(
        id: 'e1',
        courseName: '高等数学（下）',
        startDateTime: DateTime(2026, 6, 20, 9, 0),
        endDateTime: DateTime(2026, 6, 20, 11, 0),
      ),
    ];

    final payload = BackupPayload(
      schemaVersion: BackupService.currentSchemaVersion,
      exportedAt: DateTime(2026, 3, 1, 10, 0),
      schedule: schedule,
      customCourses: const [],
      adjustments: const [],
      scores: scores,
      cetScores: cetScores,
      exams: exams,
      settings: AppSettings(
        colorSetId: 'sakura_mist',
        liquidGlass: true,
        avatarBase64: base64Encode(const [1, 2, 3, 4]),
      ),
    );

    final bytes = BackupService.encodeBackupBytes(payload);
    final restored = BackupService.decodeBackupBytes(bytes);

    expect(restored.schedule?.courses.length, 1);
    expect(restored.scores.length, 1);
    expect(restored.cetScores.length, 1);
    expect(restored.cetScores.first.examName, '大学英语四级');
    expect(restored.cetScores.first.scoreText, '568');
    expect(restored.exams.length, 1);
    expect(restored.settings.colorSetId, 'sakura_mist');
    expect(restored.settings.liquidGlass, isTrue);
    expect(restored.settings.rowHeightMode, ScheduleRowHeightMode.compact);
    expect(restored.settings.showWeekend, isTrue);
    expect(restored.settings.showNonCurrentWeek, isFalse);
    expect(restored.settings.showSectionEndTime, isTrue);
    expect(restored.settings.floatingNavBar, isTrue);
    expect(restored.settings.avatarBase64, base64Encode(const [1, 2, 3, 4]));
    expect(restored.settings.decodeAvatarBytes(), Uint8List.fromList(const [1, 2, 3, 4]));
    expect(
      restored.settings.copyWith(clearAvatar: true).decodeAvatarBytes(),
      isNull,
    );
    expect(
      const AppSettings(avatarBase64: '!!!invalid!!!').decodeAvatarBytes(),
      isNull,
    );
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
