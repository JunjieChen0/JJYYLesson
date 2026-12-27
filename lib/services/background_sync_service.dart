import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'diagnostic_log.dart';
import '../models/agenda.dart';
import '../models/app_settings.dart';
import '../models/course_category_catalog.dart';
import '../models/exam_entry.dart';
import '../models/reminder_settings.dart';
import '../models/schedule_result.dart';
import '../models/score_entry.dart';
import '../models/sync_diff_models.dart';
import '../repositories/agenda_repository.dart';
import '../repositories/course_notes_repository.dart';
import '../repositories/exams_repository.dart';
import '../repositories/schedule_repository.dart';
import '../repositories/scores_repository.dart';
import '../repositories/settings_repository.dart';
import '../repositories/sync_diff_repository.dart';
import 'course_category_service.dart';
import 'dorm_power_alert.dart';
import 'dorm_power_service.dart';
import 'library_opac_service.dart';
import 'njust_jwc_service.dart';
import 'njust_session.dart';
import 'schedule_diff_service.dart';
import 'sync_merge_policy.dart';
import 'system_integration_service.dart';
import 'widget_schedule_evaluator.dart';

import '../l10n/l10n.dart';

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

class MethodChannelBackgroundSyncBridge
    implements BackgroundSyncBridge, SessionCookieVault {
  static const MethodChannel _bgChannel = MethodChannel(
    'com.junjie.jjyylesson/background_sync',
  );

  @override
  Future<String?> readCookies() async {
    try {
      final raw = await _bgChannel.invokeMethod<String>('readCookies');
      return (raw == null || raw.isEmpty) ? null : raw;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> saveCookies(String rawJson) async {
    try {
      final saved = await _bgChannel.invokeMethod<bool>(
        'saveCookies',
        <String, dynamic>{'value': rawJson},
      );
      return saved ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> deleteCookies() async {
    await saveCookies('');
  }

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
    } catch (e) {
      logIgnoredError('BackgroundSync.notifyUpdate', e);
    }
  }

  @override
  Future<void> refreshWidgets([String? payloadJson]) async {
    try {
      await _bgChannel.invokeMethod<void>('refreshWidgets', {
        'payloadJson': ?payloadJson,
      });
    } catch (e) {
      logIgnoredError('BackgroundSync.refreshWidgets', e);
    }
  }

  @override
  Future<void> finish({required bool success, required String summary}) async {
    try {
      await _bgChannel.invokeMethod<void>('finish', {
        'success': success,
        'summary': summary,
      });
    } catch (e) {
      logIgnoredError('BackgroundSync.finish', e);
    }
  }
}

class BackgroundSyncOutcome {
  const BackgroundSyncOutcome({
    required this.success,
    required this.summary,
    this.wroteData = false,
    this.needsCaptcha = false,
    this.newScoresCount = 0,
    this.newExamsCount = 0,
    this.scheduleDiffCount = 0,
  });

  final bool success;
  final String summary;
  final bool wroteData;
  final bool needsCaptcha;
  final int newScoresCount;
  final int newExamsCount;
  final int scheduleDiffCount;
}

class _FetchedAcademicBundle {
  const _FetchedAcademicBundle({
    required this.schedule,
    this.jxzlStart,
    required this.scores,
    required this.exams,
    this.examsError,
  });

  final ScheduleResult schedule;
  final DateTime? jxzlStart;
  final List<ScoreEntry> scores;
  final List<ExamEntry> exams;
  final String? examsError;

  bool get examsFetchSucceeded => examsError == null;
}

/// Executes headless periodic academic sync, diffing grades/exams/schedule and alerting the user.
class BackgroundSyncService {
  /// Bumped (epoch millis) whenever a headless sync persists fresh data, so the
  /// foreground app only reloads from disk when something actually changed.
  static const String dataVersionKey = 'bg_sync_data_version';

  /// Android ends the whole sync after two minutes.
  static const Duration _dormPowerTimeout = Duration(seconds: 30);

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
    } catch (e) {
      logIgnoredError('BackgroundSync.loadReminderSettings', e);
    }
    return const ReminderSettings();
  }

  /// Picks up what the app wrote from its own engine.
  static Future<void> _reloadPrefs() async {
    try {
      await (await SharedPreferences.getInstance()).reload();
    } catch (e) {
      logIgnoredError('BackgroundSync.prefs.reload', e);
    }
  }

  static Future<BackgroundSyncOutcome> runSync({
    required BackgroundSyncBridge bridge,
    NjustSession? sessionOverride,
    NjustJwcService? jwcOverride,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await _reloadPrefs();

    final settingsRepo = SettingsRepository(
      cookieVault:
          bridge is SessionCookieVault ? bridge as SessionCookieVault : null,
    );
    final notLoggedIn = BackgroundSyncOutcome(
      success: true,
      summary: appL10n.bgNotLoggedIn,
    );
    Future<BackgroundSyncOutcome> finish(BackgroundSyncOutcome outcome) async {
      await bridge.finish(success: outcome.success, summary: outcome.summary);
      return outcome;
    }

    if (!await settingsRepo.loadIsLoggedIn()) return finish(notLoggedIn);

    final studentId = await settingsRepo.loadLastStudentId();
    // The user may sign out or switch accounts in the app during a sync.
    Future<bool> isSameAccount() async {
      await _reloadPrefs();
      return await settingsRepo.loadIsLoggedIn() &&
          await settingsRepo.loadLastStudentId() == studentId;
    }

    final session = await _prepareSession(
      settingsRepo: settingsRepo,
      appSettings: await settingsRepo.loadSettings(),
      sessionOverride: sessionOverride,
    );
    final jwc = jwcOverride ?? NjustJwcService(session);
    final scheduleRepo = ScheduleRepository();
    Future<ScheduleResult> loadSavedSchedule() async =>
        await scheduleRepo.loadSchedule() ??
        const ScheduleResult(semester: '', courses: []);

    final fetched = await _fetchWithRelogin(
      bridge: bridge,
      session: session,
      settingsRepo: settingsRepo,
      jwc: jwc,
      prevSchedule: await loadSavedSchedule(),
      isSameAccount: isSameAccount,
    );
    if (!await isSameAccount()) return finish(notLoggedIn);
    if (fetched.outcome != null) return finish(fetched.outcome!);

    await settingsRepo.saveSessionCookies(session.cookieJar.toJsonString());
    await settingsRepo.saveExpiryNoticeSent(false);
    final bundle = fetched.bundle!;
    // Read after fetching, so changes made in the meantime are kept.
    final outcome = await _persistDiffAndNotify(
      bridge: bridge,
      appSettings: await settingsRepo.loadSettings(),
      reminderSettings: await _loadReminderSettings(),
      scheduleRepo: scheduleRepo,
      prevSchedule: await loadSavedSchedule(),
      bundle: bundle,
    );
    if (outcome.wroteData) {
      await prefs.setInt(dataVersionKey, DateTime.now().millisecondsSinceEpoch);
    }
    try {
      await DormPowerAlert.check(
        bridge: bridge,
        service: DormPowerService(session),
        studentId: studentId,
        signedIn: <T>(action) => _withRelogin(
          action,
          bridge: bridge,
          session: session,
          settingsRepo: settingsRepo,
          isSameAccount: isSameAccount,
          renewIds: true,
        ),
        isSameAccount: isSameAccount,
      ).timeout(_dormPowerTimeout);
    } catch (e) {
      logIgnoredError('BackgroundSync.dormPower', e);
    }
    return finish(outcome);
  }

  static Future<NjustSession> _prepareSession({
    required SettingsRepository settingsRepo,
    required AppSettings appSettings,
    NjustSession? sessionOverride,
  }) async {
    final session = sessionOverride ?? NjustSession();
    session.proxyBaseUrl = appSettings.proxyBaseUrl;
    session.useWebVpn = switch (appSettings.networkMode) {
      NetworkMode.auto =>
        session.proxyBaseUrl.trim().isEmpty &&
            (await session.needsWebVpn() ?? false),
      NetworkMode.direct => false,
      NetworkMode.webVpn => true,
    };
    final cookiesJson = await settingsRepo.loadSessionCookies();
    if (cookiesJson.isNotEmpty) {
      session.cookieJar.loadFromJsonString(cookiesJson);
    }
    return session;
  }

  /// Runs [action], signing in once with the saved password if needed.
  ///
  /// [renewIds] is for sites other than JWC: a session that still works there
  /// says nothing about IDS.
  static Future<T> _withRelogin<T>(
    Future<T> Function() action, {
    required BackgroundSyncBridge bridge,
    required NjustSession session,
    required SettingsRepository settingsRepo,
    required Future<bool> Function() isSameAccount,
    bool renewIds = false,
  }) async {
    try {
      return await action();
    } on IdsLoginException catch (e) {
      if (e.needsCaptcha) rethrow;
      // The saved password may already be that of the next account.
      if (!await isSameAccount()) rethrow;
      final creds = await bridge.readCredentials();
      if (creds.studentId.isEmpty ||
          creds.password.isEmpty ||
          await settingsRepo.loadSavedPasswordRejected()) {
        // The user may have signed in another way, such as WeChat.
        if (!await session.renewFromTicket()) rethrow;
      } else {
        try {
          await session.login(
            username: creds.studentId,
            password: creds.password,
            forceIdsLogin: renewIds,
          );
        } on IdsLoginException catch (loginError) {
          if (loginError.credentialsRejected && await isSameAccount()) {
            await settingsRepo.saveSavedPasswordRejected(true);
          }
          rethrow;
        }
      }
      if (!await isSameAccount()) rethrow;
      await settingsRepo.saveSessionCookies(session.cookieJar.toJsonString());
      // The app must take the new session over even if no data changes.
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(dataVersionKey, DateTime.now().millisecondsSinceEpoch);
      return await action();
    }
  }

  static Future<({BackgroundSyncOutcome? outcome, _FetchedAcademicBundle? bundle})>
      _fetchWithRelogin({
    required BackgroundSyncBridge bridge,
    required NjustSession session,
    required SettingsRepository settingsRepo,
    required NjustJwcService jwc,
    required ScheduleResult prevSchedule,
    required Future<bool> Function() isSameAccount,
  }) async {
    CourseCategoryCatalog catalog = CourseCategoryCatalog.empty;
    try {
      catalog = await CourseCategoryService.loadCatalog();
    } catch (e) {
      logIgnoredError('BackgroundSync.loadCatalog', e);
    }

    Future<T> attempt<T>(Future<T> Function() action) => _withRelogin(
          action,
          bridge: bridge,
          session: session,
          settingsRepo: settingsRepo,
          isSameAccount: isSameAccount,
        );

    try {
      final nextSchedule = await attempt(() => jwc.fetchSchedule(catalog: catalog));
      DateTime? jxzlStart;
      if (nextSchedule.courses.isNotEmpty) {
        try {
          jxzlStart = await attempt(
            () => jwc.fetchSemesterStartDateFromJxzl(
              semester: nextSchedule.semester,
            ),
          );
        } on IdsLoginException {
          rethrow;
        } catch (e) {
          logIgnoredError('BackgroundSync.fetchSemesterStartDate', e);
        }
      }
      final nextScores = await attempt(() => jwc.fetchScores());
      final semester = nextSchedule.semester.isNotEmpty
          ? nextSchedule.semester
          : prevSchedule.semester;
      var nextExams = const <ExamEntry>[];
      String? examsError;
      try {
        nextExams = await attempt(
          () => jwc.fetchExams(semester: semester.isNotEmpty ? semester : null),
        );
      } on IdsLoginException {
        rethrow;
      } catch (e) {
        logIgnoredError('BackgroundSync.fetchExams', e);
        examsError = '$e';
      }
      return (
        outcome: null,
        bundle: _FetchedAcademicBundle(
          schedule: nextSchedule,
          jxzlStart: jxzlStart,
          scores: nextScores,
          exams: nextExams,
          examsError: examsError,
        ),
      );
    } on IdsLoginException catch (e) {
      // Both cases ask the user to sign in, so one notice covers them.
      final shouldNotify =
          await isSameAccount() && !await settingsRepo.loadExpiryNoticeSent();
      if (shouldNotify) {
        await bridge.notify(
          category: 'sync_status',
          title: e.needsCaptcha
              ? appL10n.bgCaptchaTitle
              : appL10n.bgSessionExpiredTitle,
          body: e.needsCaptcha
              ? appL10n.bgCaptchaBody
              : appL10n.bgSessionExpiredBody(e.message),
          route: '/login',
        );
        await settingsRepo.saveExpiryNoticeSent(true);
      }
      if (e.needsCaptcha) {
        return (
          outcome: BackgroundSyncOutcome(
            success: false,
            summary: appL10n.bgCaptchaSummary,
            needsCaptcha: true,
          ),
          bundle: null,
        );
      }
      return (
        outcome: BackgroundSyncOutcome(
          success: false,
          summary: appL10n.bgSessionInvalidSummary(e.message),
        ),
        bundle: null,
      );
    } catch (e) {
      return (
        outcome: BackgroundSyncOutcome(
          success: false,
          summary: appL10n.bgNetworkError('$e'),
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

    final scheduleDecision = SyncMergePolicy.decideSchedule(
      previous: prevSchedule,
      fetched: bundle.schedule,
      fetchSucceeded: true,
      accountChanged: false,
      jxzlStart: bundle.jxzlStart,
    );
    final scoresDecision = SyncMergePolicy.decideScores(
      previous: prevScores,
      fetched: bundle.scores,
      fetchSucceeded: true,
      accountChanged: false,
    );
    final examsDecision = SyncMergePolicy.decideExams(
      previous: prevExams,
      fetched: bundle.examsFetchSucceeded ? bundle.exams : null,
      fetchSucceeded: bundle.examsFetchSucceeded,
      accountChanged: false,
      clearOnConfirmedEmpty: false,
    );

    final scheduleDiffs = scheduleDecision.action ==
            SyncWriteAction.replaceWithFetched
        ? ScheduleDiffService.diffSchedules(
            previous: prevSchedule,
            next: scheduleDecision.effectiveValue,
          )
        : const <ScheduleChangeItem>[];
    final newScores = ScheduleDiffService.diffNewScores(
      previous: prevScores,
      next: bundle.scores,
      treatEmptyAsBaseline: true,
    );
    final newExams = bundle.examsFetchSucceeded
        ? ScheduleDiffService.diffNewExams(
            previous: prevExams,
            next: examsDecision.effectiveValue,
            treatEmptyAsBaseline: true,
          )
        : const <ExamEntry>[];

    var wroteData = false;
    if (scheduleDecision.shouldWrite) {
      await scheduleRepo.saveSchedule(scheduleDecision.effectiveValue);
      wroteData = true;
    }
    if (scoresDecision.shouldWrite) {
      await scoresRepo.saveScores(scoresDecision.effectiveValue);
      wroteData = true;
    }
    if (examsDecision.shouldWrite) {
      await examsRepo.saveSyncedExams(examsDecision.effectiveValue);
      wroteData = true;
    }
    final rawCustomExams = await examsRepo.loadCustomExams();
    final activeCustomExams = ExamEntry.removeFinished(rawCustomExams);
    if (activeCustomExams.length != rawCustomExams.length) {
      await examsRepo.saveCustomExams(activeCustomExams);
      wroteData = true;
    }

    if (scheduleDiffs.isNotEmpty || newScores.isNotEmpty || newExams.isNotEmpty) {
      await diffRepo.appendSnapshot(
        SyncDiffSnapshot(
          id: 'bg_${DateTime.now().millisecondsSinceEpoch}',
          detectedAt: DateTime.now(),
          semester: scheduleDecision.effectiveValue.semester,
          source: 'background',
          scheduleChanges: scheduleDiffs,
          newScores: newScores,
          newExams: newExams,
        ),
      );
      wroteData = true;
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
      effectiveSchedule: scheduleDecision.effectiveValue,
      syncedExams: examsDecision.effectiveValue,
      appSettings: appSettings,
      reminderSettings: reminderSettings,
    );

    final baseSummary = appL10n.bgSyncSummary(
      bundle.scores.length,
      newScores.length,
      examsDecision.effectiveValue.length,
      newExams.length,
      scheduleDiffs.length,
    );
    final summary = bundle.examsError == null
        ? baseSummary
        : '$baseSummary${appL10n.loginVmSeparator}${appL10n.loginVmExamsNotSynced(bundle.examsError!)}';

    return BackgroundSyncOutcome(
      success: bundle.examsError == null,
      wroteData: wroteData,
      summary: summary,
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
      final names = newScores
          .take(2)
          .map((e) => e.courseName)
          .join(appL10n.bgNameSeparator);
      final extra =
          newScores.length > 2 ? appL10n.bgScoresMore(newScores.length) : '';
      await bridge.notify(
        category: 'score',
        title: appL10n.bgNewScoresTitle(newScores.length),
        body: appL10n.bgNewScoresBody(names, extra),
        route: '/scores',
      );
    }
    if (reminderSettings.notifyNewExams && newExams.isNotEmpty) {
      final names = newExams
          .take(2)
          .map((e) => e.courseName)
          .join(appL10n.bgNameSeparator);
      final extra =
          newExams.length > 2 ? appL10n.bgExamsMore(newExams.length) : '';
      await bridge.notify(
        category: 'exam',
        title: appL10n.bgNewExamsTitle(newExams.length),
        body: appL10n.bgNewExamsBody(names, extra),
        route: '/exams',
      );
    }
    if (reminderSettings.notifyScheduleDiff && scheduleDiffs.isNotEmpty) {
      final first = scheduleDiffs.first;
      await bridge.notify(
        category: 'diff',
        title: appL10n.bgDiffTitle(scheduleDiffs.length),
        body: appL10n.bgDiffBody(first.courseName, first.detailText),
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
    final agendaRepo = AgendaRepository();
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
        agenda: Agenda(
          tasks: await agendaRepo.loadTasks(),
          notes: notes.values.toList(),
          labs: await agendaRepo.loadLabs(),
        ),
      ),
    );
    payload['liveCourseNotificationEnabled'] =
        reminderSettings.liveCourseNotificationEnabled;
    await bridge.refreshWidgets(jsonEncode(payload));
  }
}
