import 'dart:convert';
import 'dart:typed_data';

import '../models/app_settings.dart';
import '../models/cet_score_entry.dart';
import '../models/course_adjustment.dart';
import '../models/course_block_data.dart';
import '../models/course_note.dart';
import '../models/exam_entry.dart';
import '../models/reminder_settings.dart';
import '../models/schedule_result.dart';
import '../models/score_entry.dart';
import '../l10n/l10n.dart';

/// Complete versioned JSON backup payload for JJYY课表.
class BackupPayload {
  const BackupPayload({
    required this.schemaVersion,
    required this.exportedAt,
    required this.schedule,
    required this.customCourses,
    required this.adjustments,
    required this.scores,
    this.cetScores = const [],
    required this.exams,
    required this.settings,
    this.courseNotes = const [],
    this.reminderSettings,
  });

  final int schemaVersion;
  final DateTime exportedAt;
  final ScheduleResult? schedule;
  final List<CourseBlockData> customCourses;
  final List<CourseAdjustment> adjustments;
  final List<ScoreEntry> scores;
  final List<CetScoreEntry> cetScores;
  final List<ExamEntry> exams;
  final AppSettings settings;
  final List<CourseNoteData> courseNotes;
  final ReminderSettings? reminderSettings;
}

class BackupService {
  const BackupService._();

  static const int currentSchemaVersion = 2;

  static String encodeBackup(BackupPayload payload) {
    final map = <String, dynamic>{
      'app': 'njust_schedule',
      'schemaVersion': payload.schemaVersion,
      'exportedAt': payload.exportedAt.toIso8601String(),
      'schedule': payload.schedule?.toJson(),
      'customCourses': payload.customCourses.map((c) => c.toJson()).toList(),
      'adjustments': payload.adjustments.map((a) => a.toJson()).toList(),
      'scores': payload.scores.map((s) => s.toJson()).toList(),
      'cetScores': payload.cetScores.map((c) => c.toJson()).toList(),
      'exams': payload.exams.map((e) => e.toJson()).toList(),
      'settings': payload.settings.toJson(),
      if (payload.courseNotes.isNotEmpty)
        'courseNotes': payload.courseNotes.map((n) => n.toJson()).toList(),
      if (payload.reminderSettings != null)
        'reminderSettings': payload.reminderSettings!.toJson(),
    };
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  static Uint8List encodeBackupBytes(BackupPayload payload) =>
      Uint8List.fromList(utf8.encode(encodeBackup(payload)));

  static BackupPayload decodeBackup(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw FormatException(appL10n.svcBackup0);
    }

    final scheduleJson = decoded['schedule'];
    final schedule = scheduleJson is Map<String, dynamic>
        ? ScheduleResult.fromJson(scheduleJson)
        : null;

    final customCourses = (decoded['customCourses'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(CourseBlockData.fromJson)
            .toList() ??
        const <CourseBlockData>[];

    final adjustments = (decoded['adjustments'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(CourseAdjustment.fromJson)
            .toList() ??
        const <CourseAdjustment>[];

    final scores = (decoded['scores'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(ScoreEntry.fromJson)
            .toList() ??
        const <ScoreEntry>[];

    final cetScores = (decoded['cetScores'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(CetScoreEntry.fromJson)
            .toList() ??
        const <CetScoreEntry>[];

    final exams = (decoded['exams'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(ExamEntry.fromJson)
            .toList() ??
        const <ExamEntry>[];

    final settingsJson = decoded['settings'];
    final settings = settingsJson is Map<String, dynamic>
        ? AppSettings.fromJson(settingsJson)
        : const AppSettings();

    final courseNotes = (decoded['courseNotes'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(CourseNoteData.fromJson)
            .where((n) => n.courseKey.isNotEmpty && !n.isEmpty)
            .toList() ??
        const <CourseNoteData>[];

    final reminderJson = decoded['reminderSettings'];
    final reminderSettings = reminderJson is Map<String, dynamic>
        ? ReminderSettings.fromJson(reminderJson)
        : null;

    return BackupPayload(
      schemaVersion: ((decoded['schemaVersion'] as num?) ?? 1).toInt(),
      exportedAt: decoded['exportedAt'] != null
          ? (DateTime.tryParse(decoded['exportedAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
      schedule: schedule,
      customCourses: customCourses,
      adjustments: adjustments,
      scores: scores,
      cetScores: cetScores,
      exams: exams,
      settings: settings,
      courseNotes: courseNotes,
      reminderSettings: reminderSettings,
    );
  }

  static BackupPayload decodeBackupBytes(Uint8List bytes) =>
      decodeBackup(utf8.decode(bytes));
}
