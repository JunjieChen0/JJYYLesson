import 'dart:convert';
import 'dart:typed_data';

import '../models/agenda_models.dart';
import '../models/app_settings.dart';
import '../models/cet_score_entry.dart';
import '../models/course_adjustment.dart';
import '../models/course_block_data.dart';
import '../models/course_note.dart';
import '../models/exam_entry.dart';
import '../models/reminder_settings.dart';
import '../models/schedule_result.dart';
import '../models/score_entry.dart';
import '../repositories/agenda_repository.dart';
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
    this.agendaTasks,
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

  /// Null in backups from before there were tasks: restoring one keeps those
  /// on the phone.
  final List<AgendaTask>? agendaTasks;
  final ReminderSettings? reminderSettings;
}

class BackupService {
  const BackupService._();

  static const String appId = 'njust_schedule';
  static const int currentSchemaVersion = 2;
  static const Set<int> supportedSchemaVersions = {1, 2};

  static String encodeBackup(BackupPayload payload) {
    final map = <String, dynamic>{
      'app': appId,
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
      if (payload.agendaTasks case final tasks?)
        'agendaTasks': [for (final task in tasks) task.toJson()],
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

    if (decoded['app'] != appId) {
      throw FormatException(appL10n.svcBackupWrongApp);
    }

    final schemaRaw = decoded['schemaVersion'];
    if (schemaRaw is! int) {
      throw FormatException(appL10n.svcBackupMissingField('schemaVersion'));
    }
    if (!supportedSchemaVersions.contains(schemaRaw)) {
      throw FormatException(appL10n.svcBackupUnsupportedVersion(schemaRaw));
    }

    if (!decoded.containsKey('schedule')) {
      throw FormatException(appL10n.svcBackupMissingField('schedule'));
    }
    final scheduleRaw = decoded['schedule'];
    ScheduleResult? schedule;
    if (scheduleRaw != null) {
      if (scheduleRaw is! Map<String, dynamic>) {
        throw FormatException(appL10n.svcBackupMissingField('schedule'));
      }
      schedule = _decodeObject(
        scheduleRaw,
        'schedule',
        ScheduleResult.fromJson,
      );
    }

    final customCourses = _decodeObjectList(
      decoded,
      'customCourses',
      CourseBlockData.fromJson,
      required: true,
    );
    final adjustments = _decodeObjectList(
      decoded,
      'adjustments',
      CourseAdjustment.fromJson,
      required: true,
    );
    final scores = _decodeObjectList(
      decoded,
      'scores',
      ScoreEntry.fromJson,
      required: true,
    );
    final cetScores = _decodeObjectList(
      decoded,
      'cetScores',
      CetScoreEntry.fromJson,
      required: schemaRaw >= 2,
    );
    final exams = _decodeObjectList(
      decoded,
      'exams',
      ExamEntry.fromJson,
      required: true,
    );

    final settingsRaw = decoded['settings'];
    if (settingsRaw is! Map<String, dynamic>) {
      throw FormatException(appL10n.svcBackupMissingField('settings'));
    }
    final settings = _decodeObject(
      settingsRaw,
      'settings',
      AppSettings.fromJson,
    );

    final courseNotes = _decodeObjectList(
      decoded,
      'courseNotes',
      CourseNoteData.fromJson,
      required: false,
    ).where((n) => n.courseKey.isNotEmpty && !n.isEmpty).toList();

    final agendaTasks = decoded['agendaTasks'] == null
        ? null
        : _decodeObjectList(
            decoded,
            'agendaTasks',
            AgendaTask.fromJson,
            required: true,
          );

    final reminderRaw = decoded['reminderSettings'];
    ReminderSettings? reminderSettings;
    if (reminderRaw != null) {
      if (reminderRaw is! Map<String, dynamic>) {
        throw FormatException(
          appL10n.svcBackupMissingField('reminderSettings'),
        );
      }
      reminderSettings = _decodeObject(
        reminderRaw,
        'reminderSettings',
        ReminderSettings.fromJson,
      );
    }

    return BackupPayload(
      schemaVersion: schemaRaw,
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
      agendaTasks: agendaTasks,
      reminderSettings: reminderSettings,
    );
  }

  static T _decodeObject<T>(
    Map<String, dynamic> map,
    String key,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    try {
      return fromJson(map);
    } on FormatException {
      rethrow;
    } catch (_) {
      throw FormatException(appL10n.svcBackupMissingField(key));
    }
  }

  static List<T> _decodeObjectList<T>(
    Map<String, dynamic> decoded,
    String key,
    T Function(Map<String, dynamic>) fromJson, {
    required bool required,
  }) {
    if (!decoded.containsKey(key) || decoded[key] == null) {
      if (required) {
        throw FormatException(appL10n.svcBackupMissingField(key));
      }
      return <T>[];
    }
    final raw = decoded[key];
    if (raw is! List) {
      throw FormatException(appL10n.svcBackupMissingField(key));
    }
    final result = <T>[];
    for (final item in raw) {
      if (item is! Map<String, dynamic>) {
        throw FormatException(appL10n.svcBackupMissingField(key));
      }
      result.add(_decodeObject(item, key, fromJson));
    }
    return result;
  }

  static BackupPayload decodeBackupBytes(Uint8List bytes) =>
      decodeBackup(utf8.decode(bytes));

  /// Pre-serializes all `SharedPreferences` entries for an atomic native commit
  /// before modifying any on-disk storage key.
  static Map<String, String> prepareRestorePrefsMap(
    BackupPayload payload, {
    required String preservedProxyBaseUrl,
    DateTime? now,
  }) {
    final safeSettings = payload.settings.copyWith(
      proxyBaseUrl: preservedProxyBaseUrl,
    );
    final clock = now;
    final activeSyncedExams = ExamEntry.removeFinished(
      payload.exams.where((e) => !e.isCustom),
      now: clock,
    );
    final activeCustomExams = ExamEntry.removeFinished(
      payload.exams.where((e) => e.isCustom),
      now: clock,
    );
    final compactNotes = payload.courseNotes
        .where((n) => n.courseKey.isNotEmpty && !n.isEmpty)
        .map((n) => n.toJson())
        .toList();

    return <String, String>{
      'njust_settings_v1': jsonEncode(safeSettings.toJson()),
      if (payload.schedule != null)
        'njust_schedule_result_v1': jsonEncode(payload.schedule!.toJson()),
      'custom_courses': jsonEncode(
        payload.customCourses.map((c) => c.toJson()).toList(),
      ),
      'course_adjustments': jsonEncode(
        payload.adjustments.map((a) => a.toJson()).toList(),
      ),
      'njust_scores_v1': jsonEncode(
        payload.scores.map((s) => s.toJson()).toList(),
      ),
      'njust_cet_scores_v1': jsonEncode(
        payload.cetScores.map((c) => c.toJson()).toList(),
      ),
      'exam_entries': jsonEncode(
        activeSyncedExams.map((e) => e.toJson()).toList(),
      ),
      'custom_exams': jsonEncode(
        activeCustomExams.map((e) => e.toJson()).toList(),
      ),
      'njust_course_notes_v1': jsonEncode(compactNotes),
      if (payload.agendaTasks case final tasks?)
        AgendaRepository.tasksKey:
            jsonEncode([for (final task in tasks) task.toJson()]),
      if (payload.reminderSettings != null)
        'njust_reminder_settings_v1':
            jsonEncode(payload.reminderSettings!.toJson()),
    };
  }
}
