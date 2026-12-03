import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../models/course_category_catalog.dart';
import '../models/exam_entry.dart';
import '../models/reminder_settings.dart';
import '../models/schedule_result.dart';
import '../models/score_entry.dart';
import '../models/sync_diff_models.dart';
import '../repositories/course_notes_repository.dart';
import '../repositories/exams_repository.dart';
import '../repositories/schedule_repository.dart';
import '../repositories/scores_repository.dart';
import '../repositories/settings_repository.dart';
import '../repositories/sync_diff_repository.dart';
import 'course_category_service.dart';
import 'library_opac_service.dart';
import 'njust_jwc_service.dart';
import 'njust_session.dart';
import 'schedule_diff_service.dart';
import 'system_integration_service.dart';
import 'widget_schedule_evaluator.dart';

/// Callback abstraction for native background-sync bridge or unit tests.
abstract class BackgroundSyncBridge {
  Future<({String studentId, String password})> readCredentials();
  Future<void> notify({
    required String category,
    required String title,
    required String body,
    required String route,
  });
  Future<void> refreshWidgets([String? payloadJson]);
  Future<void> finish({required bool success, required String summary});
}

class MethodChannelBackgroundSyncBridge implements BackgroundSyncBridge {
  static const MethodChannel _bgChannel = MethodChannel(
    'com.junjie.jjyylesson/background_sync',
  );

  @override
  Future<({String studentId, String password})> readCredentials() async {
    try {
      final map = await _bgChannel.invokeMapMethod<String, dynamic>(
        'readCredentials',
      );
      return (
        studentId: (map?['studentId'] ?? '').toString(),
        password: (map?['password'] ?? '').toString(),
      );
    } catch (_) {
      return (studentId: '', password: '');
    }
  }

  @override
  Future<void> notify({
    required String category,
    required String title,
    required String body,
    required String route,
  }) async {
    try {
      await _bgChannel.invokeMethod<void>('notifyUpdate', {
        'category': category,
        'title': title,
        'body': body,
        'route': route,
      });
    } catch (_) {}
  }

  @override
  Future<void> refreshWidgets([String? payloadJson]) async {
    try {
      await _bgChannel.invokeMethod<void>('refreshWidgets', {
        'payloadJson': ?payloadJson,
      });
    } catch (_) {}
  }

  @override
  Future<void> finish({required bool success, required String summary}) async {
    try {
      await _bgChannel.invokeMethod<void>('finish', {
        'success': success,
        'summary': summary,
      });
    } catch (_) {}
  }
}

class BackgroundSyncOutcome {
  const BackgroundSyncOutcome({
    required this.success,
    required this.summary,
    this.needsCaptcha = false,
    this.newScoresCount = 0,
    this.newExamsCount = 0,
    this.scheduleDiffCount = 0,
  });

  final bool success;
  final String summary;
  final bool needsCaptcha;
  final int newScoresCount;
  final int newExamsCount;
  final int scheduleDiffCount;
}

class _FetchedAcademicBundle {
  const _FetchedAcademicBundle({
    required this.schedule,
    required this.scores,
    required this.exams,
  });

  final ScheduleResult schedule;
  final List<ScoreEntry> scores;
  final List<ExamEntry> exams;
}

/// Executes headless periodic academic sync, diffing grades/exams/schedule and alerting the user.
class BackgroundSyncService {
  /// Bumped (epoch millis) whenever a headless sync persists fresh data, so the
  /// foreground app only reloads from disk when something actually changed.
  static const String dataVersionKey = 'bg_sync_data_version';

  static Future<ReminderSettings> _loadReminderSettings() async {
    final prefs = await SharedPreferences.getInstance();
    // Must read the same key the settings page writes.
    final raw = prefs.getString(SystemIntegrationService.reminderSettingsKey);
    if (raw == null || raw.isEmpty) return const ReminderSettings();
    try {
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic>) {
        return ReminderSettings.fromJson(map);
      }
    } catch (_) {}
    return const ReminderSettings();
  }

  static Future<BackgroundSyncOutcome> runSync({
    required BackgroundSyncBridge bridge,
    NjustSession? sessionOverride,
    NjustJwcService? jwcOverride,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    try {
      await prefs.reload();
    } catch (_) {}

    final settingsRepo = SettingsRepository();
    if (!await settingsRepo.loadIsLoggedIn()) {
      const outcome = BackgroundSyncOutcome(
        success: true,
        summary: '尚未登录教务系统，跳过本次后台同步',
      );
      await bridge.finish(success: outcome.success, summary: outcome.summary);
      return outcome;
    }

    final appSettings = await settingsRepo.loadSettings();
    final reminderSettings = await _loadReminderSettings();
    final session = await _prepareSession(
      settingsRepo: settingsRepo,
      appSettings: appSettings,
      sessionOverride: sessionOverride,
    );
    final jwc = jwcOverride ?? NjustJwcService(session);
    final scheduleRepo = ScheduleRepository();
    final prevSchedule = await scheduleRepo.loadSchedule() ??
        const ScheduleResult(semester: '', courses: []);

    final fetched = await _fetchWithRelogin(
      bridge: bridge,
      session: session,
      settingsRepo: settingsRepo,
      jwc: jwc,
      prevSchedule: prevSchedule,
    );
    if (fetched.outcome != null) {
      await bridge.finish(
        success: fetched.outcome!.success,
        summary: fetched.outcome!.summary,
      );
      return fetched.outcome!;
    }

    await settingsRepo.saveSessionCookies(session.cookieJar.toJsonString());
    final bundle = fetched.bundle!;
    final outcome = await _persistDiffAndNotify(
      bridge: bridge,
      appSettings: appSettings,
      reminderSettings: reminderSettings,
      scheduleRepo: scheduleRepo,
      prevSchedule: prevSchedule,
      bundle: bundle,
    );
    if (outcome.success) {
      await prefs.setInt(dataVersionKey, DateTime.now().millisecondsSinceEpoch);
    }
    await bridge.finish(success: outcome.success, summary: outcome.summary);
    return outcome;
  }

  static Future<NjustSession> _prepareSession({
    required SettingsRepository settingsRepo,
    required AppSettings appSettings,
    NjustSession? sessionOverride,
  }) async {
    final session = sessionOverride ?? NjustSession();
    session.useWebVpn = appSettings.useWebVpn;
    session.proxyBaseUrl = appSettings.proxyBaseUrl;
    final cookiesJson = await settingsRepo.loadSessionCookies();
    if (cookiesJson.isNotEmpty) {
      session.cookieJar.loadFromJsonString(cookiesJson);
    }
    return session;
  }

  static Future<({BackgroundSyncOutcome? outcome, _FetchedAcademicBundle? bundle})>
      _fetchWithRelogin({
    required BackgroundSyncBridge bridge,
    required NjustSession session,
    required SettingsRepository settingsRepo,
    required NjustJwcService jwc,
    required ScheduleResult prevSchedule,
  }) async {
    CourseCategoryCatalog catalog = CourseCategoryCatalog.empty;
    try {
      catalog = await CourseCategoryService.loadCatalog();
    } catch (_) {}

    Future<T> attempt<T>(Future<T> Function() action) async {
      try {
        return await action();
      } on IdsLoginException catch (e) {
        if (e.needsCaptcha) rethrow;
        final creds = await bridge.readCredentials();
        if (creds.studentId.isEmpty || creds.password.isEmpty) rethrow;
        await session.login(
          username: creds.studentId,
          password: creds.password,
        );
        await settingsRepo.saveSessionCookies(session.cookieJar.toJsonString());
        return await action();
      }
    }

    try {
      var nextSchedule = await attempt(() => jwc.fetchSchedule(catalog: catalog));
      if (nextSchedule.courses.isNotEmpty) {
        DateTime? jxzlStart;
        try {
          jxzlStart = await attempt(
            () => jwc.fetchSemesterStartDateFromJxzl(
              semester: nextSchedule.semester,
            ),
          );
        } catch (_) {}
        if (jxzlStart != null) {
          nextSchedule = nextSchedule.copyWith(semesterStartDate: jxzlStart);
        } else if (nextSchedule.semester == prevSchedule.semester &&
            prevSchedule.semesterStartDate != null) {
          nextSchedule = nextSchedule.copyWith(
            semesterStartDate: prevSchedule.semesterStartDate,
          );
        }
      }
      final nextScores = await attempt(() => jwc.fetchScores());
      final semester = nextSchedule.semester.isNotEmpty
          ? nextSchedule.semester
          : prevSchedule.semester;
      final nextExams = await attempt(
        () => jwc.fetchExams(semester: semester.isNotEmpty ? semester : null),
      );
      return (
        outcome: null,
        bundle: _FetchedAcademicBundle(
          schedule: nextSchedule,
          scores: nextScores,
          exams: nextExams,
        ),
      );
    } on IdsLoginException catch (e) {
      if (e.needsCaptcha) {
        await bridge.notify(
          category: 'sync_status',
          title: '后台同步需要图形验证码',
          body: '统一身份认证触发验证码检查，已自动暂停后台重试，请点击进入应用手动登录一次。',
          route: '/login',
        );
        return (
          outcome: const BackgroundSyncOutcome(
            success: false,
            summary: '触发图形验证码，已暂停并通知用户手动校验',
            needsCaptcha: true,
          ),
          bundle: null,
        );
      }
      await bridge.notify(
        category: 'sync_status',
        title: '教务会话已过期',
        body: '后台刷新失败：${e.message}，请打开应用重新登录。',
        route: '/login',
      );
      return (
        outcome: BackgroundSyncOutcome(
          success: false,
          summary: '会话失效：${e.message}',
        ),
        bundle: null,
      );
    } catch (e) {
      return (
        outcome: BackgroundSyncOutcome(
          success: false,
          summary: '网络或解析异常：$e',
        ),
        bundle: null,
      );
    }
  }

  static Future<BackgroundSyncOutcome> _persistDiffAndNotify({
    required BackgroundSyncBridge bridge,
    required AppSettings appSettings,
    required ReminderSettings reminderSettings,
    required ScheduleRepository scheduleRepo,
    required ScheduleResult prevSchedule,
    required _FetchedAcademicBundle bundle,
  }) async {
    final scoresRepo = ScoresRepository();
    final examsRepo = ExamsRepository();
    final diffRepo = SyncDiffRepository();
    final prevScores = await scoresRepo.loadScores();
    final prevExams = await examsRepo.loadSyncedExams();

    final scheduleDiffs = bundle.schedule.courses.isNotEmpty
        ? ScheduleDiffService.diffSchedules(
            previous: prevSchedule,
            next: bundle.schedule,
          )
        : const <ScheduleChangeItem>[];
    final newScores = ScheduleDiffService.diffNewScores(
      previous: prevScores,
      next: bundle.scores,
      treatEmptyAsBaseline: true,
    );
    final newExams = ScheduleDiffService.diffNewExams(
      previous: prevExams,
      next: bundle.exams,
      treatEmptyAsBaseline: true,
    );

    if (bundle.schedule.courses.isNotEmpty) {
      await scheduleRepo.saveSchedule(bundle.schedule);
    }
    if (bundle.scores.isNotEmpty) {
      await scoresRepo.saveScores(bundle.scores);
    }
    if (bundle.exams.isNotEmpty) {
      await examsRepo.saveSyncedExams(bundle.exams);
    }

    if (scheduleDiffs.isNotEmpty || newScores.isNotEmpty || newExams.isNotEmpty) {
      await diffRepo.appendSnapshot(
        SyncDiffSnapshot(
          id: 'bg_${DateTime.now().millisecondsSinceEpoch}',
          detectedAt: DateTime.now(),
          semester: bundle.schedule.semester,
          source: 'background',
          scheduleChanges: scheduleDiffs,
          newScores: newScores,
          newExams: newExams,
        ),
      );
    }

    await _dispatchAlerts(
      bridge: bridge,
      reminderSettings: reminderSettings,
      scheduleDiffs: scheduleDiffs,
      newScores: newScores,
      newExams: newExams,
    );
    await _refreshNativeSnapshot(
      bridge: bridge,
      scheduleRepo: scheduleRepo,
      examsRepo: examsRepo,
      effectiveSchedule: bundle.schedule.courses.isNotEmpty
          ? bundle.schedule
          : prevSchedule,
      syncedExams: bundle.exams,
      appSettings: appSettings,
      reminderSettings: reminderSettings,
    );

    return BackgroundSyncOutcome(
      success: true,
      summary:
          '完成同步：成绩 ${bundle.scores.length} 条(新${newScores.length})，考试 ${bundle.exams.length} 场(新${newExams.length})，课表变动 ${scheduleDiffs.length} 项',
      newScoresCount: newScores.length,
      newExamsCount: newExams.length,
      scheduleDiffCount: scheduleDiffs.length,
    );
  }

  static Future<void> _dispatchAlerts({
    required BackgroundSyncBridge bridge,
    required ReminderSettings reminderSettings,
    required List<ScheduleChangeItem> scheduleDiffs,
    required List<ScoreEntry> newScores,
    required List<ExamEntry> newExams,
  }) async {
    if (reminderSettings.notifyNewScores && newScores.isNotEmpty) {
      final names = newScores.take(2).map((e) => e.courseName).join('、');
      final extra = newScores.length > 2 ? ' 等 ${newScores.length} 门' : '';
      await bridge.notify(
        category: 'score',
        title: '教务发布新成绩 (${newScores.length}门)',
        body: '$names$extra 已出分，点击进入应用查看详情',
        route: '/scores',
      );
    }
    if (reminderSettings.notifyNewExams && newExams.isNotEmpty) {
      final names = newExams.take(2).map((e) => e.courseName).join('、');
      final extra = newExams.length > 2 ? ' 等 ${newExams.length} 场' : '';
      await bridge.notify(
        category: 'exam',
        title: '新增考试安排 (${newExams.length}场)',
        body: '$names$extra 已排考，点击查看考场与座位',
        route: '/exams',
      );
    }
    if (reminderSettings.notifyScheduleDiff && scheduleDiffs.isNotEmpty) {
      final first = scheduleDiffs.first;
      await bridge.notify(
        category: 'diff',
        title: '检测到课表变动 (${scheduleDiffs.length}项)',
        body: '${first.courseName}：${first.detailText}',
        route: '/schedule',
      );
    }
  }

  static Future<void> _refreshNativeSnapshot({
    required BackgroundSyncBridge bridge,
    required ScheduleRepository scheduleRepo,
    required ExamsRepository examsRepo,
    required ScheduleResult effectiveSchedule,
    required List<ExamEntry> syncedExams,
    required AppSettings appSettings,
    required ReminderSettings reminderSettings,
  }) async {
    final notesRepo = CourseNotesRepository();
    final customCourses = await scheduleRepo.loadCustomCourses();
    final adjustments = await scheduleRepo.loadAdjustments();
    final customExams = await examsRepo.loadCustomExams();
    final notes = await notesRepo.loadNotes();
    final libraryLoans = await LibraryOpacService.loadSavedLoans();
    final coursesWithPendingTodos = notes.values
        .where((n) => n.hasPendingTodos)
        .map((n) => n.courseKey.trim())
        .where((n) => n.isNotEmpty)
        .toSet();
    final payload = Map<String, dynamic>.from(
      WidgetScheduleEvaluator.buildSnapshotPayload(
        schedule: effectiveSchedule,
        baseCourses: [...effectiveSchedule.courses, ...customCourses],
        adjustments: adjustments,
        exams: [...syncedExams, ...customExams],
        settings: appSettings,
        reminderSettings: reminderSettings,
        coursesWithPendingTodos: coursesWithPendingTodos,
        libraryLoans: libraryLoans,
      ),
    );
    payload['liveCourseNotificationEnabled'] =
        reminderSettings.liveCourseNotificationEnabled;
    await bridge.refreshWidgets(jsonEncode(payload));
  }
}
