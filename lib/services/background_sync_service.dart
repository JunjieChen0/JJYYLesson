import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
import 'njust_jwc_service.dart';
import 'njust_session.dart';
import 'schedule_diff_service.dart';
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

/// Executes headless periodic academic sync, diffing grades/exams/schedule and alerting the user.
class BackgroundSyncService {
  static const String _keyReminderSettings = 'jjyy_reminder_settings_v1';
  static const String _keyNativeSnapshot = 'snapshot_json';

  static Future<ReminderSettings> _loadReminderSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyReminderSettings);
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
    final settingsRepo = SettingsRepository();
    final scheduleRepo = ScheduleRepository();
    final scoresRepo = ScoresRepository();
    final examsRepo = ExamsRepository();
    final diffRepo = SyncDiffRepository();
    final notesRepo = CourseNotesRepository();

    final isLoggedIn = await settingsRepo.loadIsLoggedIn();
    if (!isLoggedIn) {
      const outcome = BackgroundSyncOutcome(
        success: true,
        summary: '尚未登录教务系统，跳过本次后台同步',
      );
      await bridge.finish(success: outcome.success, summary: outcome.summary);
      return outcome;
    }

    final appSettings = await settingsRepo.loadSettings();
    final reminderSettings = await _loadReminderSettings();

    final session = sessionOverride ?? NjustSession();
    session.useWebVpn = appSettings.useWebVpn;
    session.proxyBaseUrl = appSettings.proxyBaseUrl;

    final cookiesJson = await settingsRepo.loadSessionCookies();
    if (cookiesJson.isNotEmpty) {
      session.cookieJar.loadFromJsonString(cookiesJson);
    }
    final jwc = jwcOverride ?? NjustJwcService(session);

    CourseCategoryCatalog catalog = CourseCategoryCatalog.empty;
    try {
      catalog = await CourseCategoryService.loadCatalog();
    } catch (_) {}

    final prevSchedule = await scheduleRepo.loadSchedule() ??
        const ScheduleResult(semester: '', courses: []);
    final prevScores = await scoresRepo.loadScores();
    final prevExams = await examsRepo.loadSyncedExams();

    Future<T> runWithRelogin<T>(Future<T> Function() action) async {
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

    late final ScheduleResult nextSchedule;
    late final List<ScoreEntry> nextScores;
    late final List<ExamEntry> nextExams;

    try {
      nextSchedule = await runWithRelogin(
        () => jwc.fetchSchedule(catalog: catalog),
      );
      nextScores = await runWithRelogin(() => jwc.fetchScores());
      final semester = nextSchedule.semester.isNotEmpty
          ? nextSchedule.semester
          : prevSchedule.semester;
      nextExams = await runWithRelogin(
        () => jwc.fetchExams(semester: semester.isNotEmpty ? semester : null),
      );
    } on IdsLoginException catch (e) {
      if (e.needsCaptcha) {
        await bridge.notify(
          category: 'sync_status',
          title: '后台同步需要图形验证码',
          body: '统一身份认证触发验证码检查，已自动暂停后台重试，请点击进入应用手动登录一次。',
          route: '/login',
        );
        const outcome = BackgroundSyncOutcome(
          success: false,
          summary: '触发图形验证码，已暂停并通知用户手动校验',
          needsCaptcha: true,
        );
        await bridge.finish(success: false, summary: outcome.summary);
        return outcome;
      }
      await bridge.notify(
        category: 'sync_status',
        title: '教务会话已过期',
        body: '后台刷新失败：${e.message}，请打开应用重新登录。',
        route: '/login',
      );
      final outcome = BackgroundSyncOutcome(
        success: false,
        summary: '会话失效：${e.message}',
      );
      await bridge.finish(success: false, summary: outcome.summary);
      return outcome;
    } catch (e) {
      final outcome = BackgroundSyncOutcome(
        success: false,
        summary: '网络或解析异常：$e',
      );
      await bridge.finish(success: false, summary: outcome.summary);
      return outcome;
    }

    await settingsRepo.saveSessionCookies(session.cookieJar.toJsonString());

    final scheduleDiffs = ScheduleDiffService.diffSchedules(
      previous: prevSchedule,
      next: nextSchedule,
    );
    final newScores = ScheduleDiffService.diffNewScores(
      previous: prevScores,
      next: nextScores,
      treatEmptyAsBaseline: true,
    );
    final newExams = ScheduleDiffService.diffNewExams(
      previous: prevExams,
      next: nextExams,
      treatEmptyAsBaseline: true,
    );

    if (nextSchedule.courses.isNotEmpty) {
      await scheduleRepo.saveSchedule(nextSchedule);
    }
    if (nextScores.isNotEmpty) {
      await scoresRepo.saveScores(nextScores);
    }
    if (nextExams.isNotEmpty) {
      await examsRepo.saveSyncedExams(nextExams);
    }

    if (scheduleDiffs.isNotEmpty || newScores.isNotEmpty || newExams.isNotEmpty) {
      final snapshot = SyncDiffSnapshot(
        id: 'bg_${DateTime.now().millisecondsSinceEpoch}',
        detectedAt: DateTime.now(),
        semester: nextSchedule.semester,
        source: 'background',
        scheduleChanges: scheduleDiffs,
        newScores: newScores,
        newExams: newExams,
      );
      await diffRepo.appendSnapshot(snapshot);
    }

    if (reminderSettings.notifyNewScores && newScores.isNotEmpty) {
      final names = newScores
          .take(2)
          .map((e) => '${e.courseName}(${e.scoreText})')
          .join('、');
      final extra = newScores.length > 2 ? ' 等 ${newScores.length} 门' : '';
      await bridge.notify(
        category: 'score',
        title: '教务发布新成绩 (${newScores.length}门)',
        body: '$names$extra 已出分，点击查看详情与 GPA 变化',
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

    // Update native widget snapshot JSON cleanly.
    final customCourses = await scheduleRepo.loadCustomCourses();
    final adjustments = await scheduleRepo.loadAdjustments();
    final customExams = await examsRepo.loadCustomExams();
    final notes = await notesRepo.loadNotes();
    final coursesWithPendingTodos = notes.values
        .where((n) => n.hasPendingTodos)
        .map((n) => n.courseKey.trim())
        .where((n) => n.isNotEmpty)
        .toSet();
    final payload = Map<String, dynamic>.from(
      WidgetScheduleEvaluator.buildSnapshotPayload(
        schedule: nextSchedule.courses.isNotEmpty ? nextSchedule : prevSchedule,
        baseCourses: [
          ...(nextSchedule.courses.isNotEmpty
              ? nextSchedule.courses
              : prevSchedule.courses),
          ...customCourses,
        ],
        adjustments: adjustments,
        exams: [...nextExams, ...customExams],
        settings: appSettings,
        reminderSettings: reminderSettings,
        coursesWithPendingTodos: coursesWithPendingTodos,
      ),
    );
    payload['liveCourseNotificationEnabled'] =
        reminderSettings.liveCourseNotificationEnabled;
    final payloadJson = jsonEncode(payload);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyNativeSnapshot, payloadJson);
    await bridge.refreshWidgets(payloadJson);

    final summary =
        '完成同步：成绩 ${nextScores.length} 条(新${newScores.length})，考试 ${nextExams.length} 场(新${newExams.length})，课表变动 ${scheduleDiffs.length} 项';
    final outcome = BackgroundSyncOutcome(
      success: true,
      summary: summary,
      newScoresCount: newScores.length,
      newExamsCount: newExams.length,
      scheduleDiffCount: scheduleDiffs.length,
    );
    await bridge.finish(success: true, summary: summary);
    return outcome;
  }
}
