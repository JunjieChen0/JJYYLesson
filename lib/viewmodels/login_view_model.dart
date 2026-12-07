import 'package:flutter/foundation.dart';

import '../l10n/l10n.dart';

import '../models/account_type.dart';
import '../models/exam_entry.dart';
import '../models/score_entry.dart';
import '../models/sync_diff_models.dart';
import '../repositories/settings_repository.dart';
import '../repositories/sync_diff_repository.dart';
import '../services/campus_balance_service.dart';
import '../services/demo_mode_service.dart';
import '../services/diagnostic_log.dart';
import '../services/njust_jwc_service.dart';
import '../services/njust_session.dart';
import '../services/schedule_diff_service.dart';
import '../services/sync_merge_policy.dart';
import '../services/system_integration_service.dart';
import 'course_notes_view_model.dart';
import 'exams_view_model.dart';
import 'schedule_view_model.dart';
import 'scores_view_model.dart';
import 'settings_view_model.dart';

class LoginViewModel extends ChangeNotifier {
  LoginViewModel({
    required this._session,
    required this._settingsRepository,
    required ScheduleViewModel scheduleViewModel,
    required ScoresViewModel scoresViewModel,
    required ExamsViewModel examsViewModel,
    required SettingsViewModel settingsViewModel,
    CourseNotesViewModel? courseNotesViewModel,
    SyncDiffRepository? syncDiffRepository,
    SystemIntegrationService? systemIntegrationService,
    NjustJwcService Function(NjustSession session)? jwcFactory,
  })  : _jwcFactory = jwcFactory ?? NjustJwcService.new,
        _scheduleVm = scheduleViewModel,
        _scoresVm = scoresViewModel,
        _examsVm = examsViewModel,
        _settingsVm = settingsViewModel,
        _courseNotesVm = courseNotesViewModel,
        _syncDiffRepo = syncDiffRepository ?? SyncDiffRepository(),
        _systemIntegration = systemIntegrationService;

  final NjustSession _session;
  final SettingsRepository _settingsRepository;
  final ScheduleViewModel _scheduleVm;
  final ScoresViewModel _scoresVm;
  final ExamsViewModel _examsVm;
  final SettingsViewModel _settingsVm;
  final CourseNotesViewModel? _courseNotesVm;
  final SyncDiffRepository _syncDiffRepo;
  final SystemIntegrationService? _systemIntegration;
  final NjustJwcService Function(NjustSession session) _jwcFactory;

  AccountType _accountType = AccountType.undergraduate;
  String _lastStudentId = '';
  bool _isAuthenticated = false;
  bool _isDemoMode = false;
  bool _isBusy = false;
  bool _needsCaptcha = false;
  Uint8List? _captchaBytes;
  String _statusMessage = '';
  String? _errorMessage;
  bool _sessionExpired = false;
  int _sessionEpoch = 0;
  List<SyncDiffSnapshot> _diffHistory = const [];
  SyncDiffSnapshot? _latestSyncDiff;

  AccountType get accountType => _accountType;
  String get lastStudentId => _lastStudentId;
  bool get isAuthenticated => _isAuthenticated;
  bool get isDemoMode => _isDemoMode;
  bool get isBusy => _isBusy;
  bool get needsCaptcha => _needsCaptcha;
  Uint8List? get captchaBytes => _captchaBytes;
  String get statusMessage => _statusMessage;
  String? get errorMessage => _errorMessage;
  bool get sessionExpired => _sessionExpired;
  int get sessionEpoch => _sessionEpoch;
  bool get hasSessionCookies => !_session.cookieJar.isEmpty;

  /// Whether the last login really checked the password with CAS (see
  /// [NjustSession.lastLoginVerifiedCredentials]); only then may it be stored.
  bool get lastLoginVerifiedCredentials =>
      _session.lastLoginVerifiedCredentials;
  DiagnosticLog get log => _session.log;
  List<SyncDiffSnapshot> get diffHistory => List.unmodifiable(_diffHistory);
  SyncDiffSnapshot? get latestSyncDiff => _latestSyncDiff;
  SyncDiffSnapshot? get unacknowledgedDiff {
    final latest = _latestSyncDiff;
    if (latest != null && !latest.acknowledged && latest.hasAnyChange) {
      return latest;
    }
    for (final item in _diffHistory) {
      if (!item.acknowledged && item.hasAnyChange) return item;
    }
    return null;
  }

  Future<void> initialize() async {
    _lastStudentId = await _settingsRepository.loadLastStudentId();
    _isAuthenticated = await _settingsRepository.loadIsLoggedIn();
    _isDemoMode = false;
    final cookiesJson = await _settingsRepository.loadSessionCookies();
    if (cookiesJson.isNotEmpty) {
      _session.cookieJar.loadFromJsonString(cookiesJson);
    }
    _session.useWebVpn = _settingsVm.settings.useWebVpn;
    _session.proxyBaseUrl = _settingsVm.settings.proxyBaseUrl;
    _diffHistory = await _syncDiffRepo.loadHistory();
    notifyListeners();
  }

  Future<void> reloadDiffHistory() async {
    _diffHistory = await _syncDiffRepo.loadHistory();
    notifyListeners();
  }

  Future<void> acknowledgeDiffAlerts() async {
    _diffHistory = await _syncDiffRepo.markAllAcknowledged();
    if (_latestSyncDiff != null) {
      _latestSyncDiff = _latestSyncDiff!.copyWith(acknowledged: true);
    }
    notifyListeners();
  }

  Future<void> clearDiffHistory() async {
    await _syncDiffRepo.clearAll();
    _diffHistory = const [];
    _latestSyncDiff = null;
    notifyListeners();
  }

  @visibleForTesting
  void setAuthenticatedForTest(bool value) {
    _isAuthenticated = value;
    notifyListeners();
  }

  void setAccountType(AccountType type) {
    _accountType = type;
    notifyListeners();
  }

  Future<void> refreshCaptcha() async {
    _captchaBytes = await _session.fetchCaptcha();
    notifyListeners();
  }

  Future<void> importRawCookies(String cookieHeader) async {
    _session.cookieJar.importRawCookieHeader(
      cookieHeader,
      domain: _settingsVm.settings.useWebVpn
          ? 'webvpn.njust.edu.cn'
          : 'bkjw.njust.edu.cn',
    );
    await _settingsRepository.saveSessionCookies(
      _session.cookieJar.toJsonString(),
    );
    _sessionEpoch++;
    _statusMessage = appL10n.loginVmCookieImported;
    _errorMessage = null;
    _sessionExpired = false;
    notifyListeners();
  }

  Future<void> persistSessionCookies() async {
    if (_isDemoMode || _session.cookieJar.isEmpty) return;
    await _settingsRepository.saveSessionCookies(
      _session.cookieJar.toJsonString(),
    );
  }

  Future<({CampusBalances balances, DateTime cachedAt})?>
      loadCachedBalances() async {
    if (_isDemoMode || _lastStudentId.isEmpty) return null;
    return _settingsRepository.loadCampusBalancesCache(_lastStudentId);
  }

  Future<void> saveCachedBalances(CampusBalances balances) async {
    if (_isDemoMode || _lastStudentId.isEmpty) return;
    await _settingsRepository.saveCampusBalancesCache(_lastStudentId, balances);
  }

  /// Loads locally stored student ID and password when "remember password" is enabled.
  Future<({String studentId, String password})?> loadSavedCredentials() async {
    if (_isDemoMode || !_settingsVm.settings.rememberPassword) return null;
    final sys = _systemIntegration;
    if (sys == null) return null;
    final savedId = (await sys.readVaultSecret('ids_student_id'))?.trim() ?? '';
    final savedPwd = await sys.readVaultSecret('ids_password') ?? '';
    if (savedPwd.isEmpty) return null;
    final effectiveId = savedId.isNotEmpty ? savedId : _lastStudentId;
    if (effectiveId.isEmpty) return null;
    return (studentId: effectiveId, password: savedPwd);
  }

  /// Clears stored credentials from the hardware-backed vault and turns off
  /// background sync since it relies on them.
  Future<void> clearSavedCredentials() async {
    final sys = _systemIntegration;
    if (sys == null) return;
    await sys.deleteVaultSecret('ids_student_id');
    await sys.deleteVaultSecret('ids_password');
    if (sys.reminderSettings.backgroundSyncEnabled) {
      await sys.updateReminderSettings(
        sys.reminderSettings.copyWith(backgroundSyncEnabled: false),
      );
    }
  }

  /// 使用本机安全区保存的统一身份认证凭证静默刷新会话（需要验证码时直接放弃）。
  Future<bool> trySilentIdsRelogin() async {
    if (_isDemoMode || _isBusy) return false;
    return _silentIdsReloginInternal();
  }

  Future<bool> _silentIdsReloginInternal() async {
    if (_isDemoMode) return false;
    final sys = _systemIntegration;
    if (sys == null) return false;
    try {
      final studentId = (await sys.readVaultSecret('ids_student_id'))?.trim() ?? '';
      final password = await sys.readVaultSecret('ids_password') ?? '';
      if (studentId.isEmpty || password.isEmpty) return false;
      _session.useWebVpn = _settingsVm.settings.useWebVpn;
      _session.proxyBaseUrl = _settingsVm.settings.proxyBaseUrl;
      await _session.login(
        username: studentId,
        password: password,
        forceIdsLogin: true,
      );
      await _settingsRepository.saveSessionCookies(
        _session.cookieJar.toJsonString(),
      );
      return true;
    } catch (e) {
      _session.log.warn('BALANCE', '静默续登失败: $e');
      return false;
    }
  }

  Future<void> enterDemoMode() async {
    _isBusy = true;
    _errorMessage = null;
    _sessionExpired = false;
    notifyListeners();
    try {
      final now = DateTime.now();
      _scheduleVm.setDemoScheduleInMemory(
        DemoModeService.buildDemoSchedule(now: now),
      );
      _scoresVm.setDemoScoresInMemory(
        scores: DemoModeService.buildDemoScores(),
        cetScores: DemoModeService.buildDemoCetScores(),
      );
      _examsVm.setDemoExamsInMemory(DemoModeService.buildDemoExams(now: now));
      _courseNotesVm?.setDemoNotesInMemory(DemoModeService.buildDemoNotes());
      _lastStudentId = 'DEMO2025001';
      _isDemoMode = true;
      _isAuthenticated = true;
      _needsCaptcha = false;
      _captchaBytes = null;
      _statusMessage = appL10n.loginVmDemoMode;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Single exit path from demo mode: drops the in-memory demo state and
  /// reloads real data from disk, which also re-enables persistence in every
  /// data ViewModel. Every way out of the demo must go through here.
  Future<void> _leaveDemoMode() async {
    _isDemoMode = false;
    await Future.wait([
      _scheduleVm.initialize(
        overrideStart: _settingsVm.settings.semesterStartDate,
        totalWeeks: _settingsVm.settings.totalWeeks,
      ),
      _scoresVm.initialize(),
      _examsVm.initialize(),
      ?_courseNotesVm?.initialize(),
    ]);
  }

  Future<void> clearSession() async {
    _session.cookieJar.clear();
    _session.resetPendingLogin();
    await _settingsRepository.saveSessionCookies('');
    _sessionEpoch++;
    _statusMessage = appL10n.loginVmCookieCleared;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> logout({bool clearCachedData = false}) async {
    final wasDemo = _isDemoMode;
    _session.cookieJar.clear();
    _session.resetPendingLogin();
    _isDemoMode = false;
    _needsCaptcha = false;
    _captchaBytes = null;
    _statusMessage = '';
    _errorMessage = null;
    _sessionExpired = false;

    // Demo mode is only reachable from the login gate and never touched disk,
    // so leaving it just restores the real data; clearCachedData must not wipe it.
    if (wasDemo) {
      await initialize();
      await _leaveDemoMode();
      notifyListeners();
      return;
    }

    await _settingsRepository.saveSessionCookies('');
    await _settingsRepository.saveIsLoggedIn(false);
    _sessionEpoch++;
    final sys = _systemIntegration;
    if (sys != null) {
      if (clearCachedData || !_settingsVm.settings.rememberPassword) {
        await sys.deleteVaultSecret('ids_student_id');
        await sys.deleteVaultSecret('ids_password');
      }
      if (sys.reminderSettings.backgroundSyncEnabled) {
        await sys.updateReminderSettings(
          sys.reminderSettings.copyWith(backgroundSyncEnabled: false),
        );
      }
    }
    _isAuthenticated = false;
    if (clearCachedData) {
      await _settingsRepository.clearCampusBalancesCache(_lastStudentId);
      _lastStudentId = '';
      await _settingsRepository.saveLastStudentId('');
      await _scheduleVm.clearAll();
      await _scoresVm.clearAll();
      await _examsVm.clearAll();
      await _courseNotesVm?.clearAll();
      await _syncDiffRepo.clearAll();
      _diffHistory = const [];
      _latestSyncDiff = null;
    }
    notifyListeners();
  }

  Future<bool> loginAndSyncAll({
    required String studentId,
    required String password,
    String? captcha,
    bool syncSchedule = true,
    bool syncScores = true,
    bool syncExams = true,
    bool forceIdsLogin = false,
    bool verifyCredentials = false,
  }) async {
    if (_accountType == AccountType.graduate) {
      _errorMessage = appL10n.loginVmGraduateUnsupported;
      notifyListeners();
      return false;
    }

    _isBusy = true;
    _errorMessage = null;
    _sessionExpired = false;
    _statusMessage = appL10n.loginVmConnecting;
    notifyListeners();

    try {
      _session.useWebVpn = _settingsVm.settings.useWebVpn;
      _session.proxyBaseUrl = _settingsVm.settings.proxyBaseUrl;

      final trimmedId = studentId.trim();
      final savedId = await _settingsRepository.loadLastStudentId();
      final sameAccount = savedId.isEmpty || savedId == trimmedId;
      if (!sameAccount) {
        // The stored session belongs to the previous account; reusing it would
        // sync that account's data under the new student ID.
        _session.cookieJar.clear();
        _session.resetPendingLogin();
      }

      await _session.login(
        username: studentId,
        password: password,
        captcha: captcha,
        forceIdsLogin: forceIdsLogin,
        verifyCredentials: verifyCredentials || !sameAccount,
      );
      // Leave the demo before syncing so real data is persisted, diffed against
      // the real baseline, and the user's custom courses/notes come back.
      if (_isDemoMode) {
        await _leaveDemoMode();
      }
      if (!sameAccount) {
        // Never let the previous account's data, custom edits, or vaulted
        // credentials survive under the newly signed-in student ID.
        await _systemIntegration?.deleteVaultSecret('ids_student_id');
        await _systemIntegration?.deleteVaultSecret('ids_password');
        await _settingsRepository.clearCampusBalancesCache(savedId);
        await _scheduleVm.clearAll();
        await _scoresVm.clearAll();
        await _examsVm.clearAll();
        await _courseNotesVm?.clearAll();
        await _syncDiffRepo.clearAll();
        _diffHistory = const [];
        _latestSyncDiff = null;
      }
      _lastStudentId = trimmedId;
      await _settingsRepository.saveLastStudentId(_lastStudentId);
      await _settingsRepository.saveSessionCookies(
        _session.cookieJar.toJsonString(),
      );

      final syncOk = await _performJwcSync(
        syncSchedule: syncSchedule,
        syncScores: syncScores,
        syncExams: syncExams,
        successPrefix: appL10n.loginVmLoginSynced,
        allowScheduleDiff: sameAccount && !_isDemoMode,
        accountChanged: !sameAccount,
      );
      if (!syncOk) {
        return false;
      }

      _isAuthenticated = true;
      _isDemoMode = false;
      _sessionEpoch++;
      await _settingsRepository.saveIsLoggedIn(true);
      _needsCaptcha = false;
      _captchaBytes = null;
      return true;
    } on IdsLoginException catch (e) {
      _errorMessage = e.message;
      _needsCaptcha = e.needsCaptcha;
      if (_needsCaptcha) {
        _captchaBytes = await _session.fetchCaptcha();
      }
      return false;
    } catch (e) {
      _session.log.error('SYNC', '同步异常: $e');
      _errorMessage = appL10n.loginVmSyncFailed('$e');
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> syncWithExistingSession({
    bool syncSchedule = true,
    bool syncScores = true,
    bool syncExams = true,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    _sessionExpired = false;
    _statusMessage = appL10n.loginVmReusingSession;
    notifyListeners();
    try {
      _session.useWebVpn = _settingsVm.settings.useWebVpn;
      _session.proxyBaseUrl = _settingsVm.settings.proxyBaseUrl;
      return await _performJwcSync(
        syncSchedule: syncSchedule,
        syncScores: syncScores,
        syncExams: syncExams,
        successPrefix: appL10n.loginVmSessionSynced,
      );
    } on IdsLoginException catch (e) {
      if (!e.needsCaptcha && await _silentIdsReloginInternal()) {
        try {
          return await _performJwcSync(
            syncSchedule: syncSchedule,
            syncScores: syncScores,
            syncExams: syncExams,
            successPrefix: appL10n.loginVmSessionSynced,
          );
        } on IdsLoginException catch (retryErr) {
          _errorMessage = retryErr.message;
          _sessionExpired = true;
          _needsCaptcha = retryErr.needsCaptcha;
          if (_needsCaptcha) {
            _captchaBytes = await _session.fetchCaptcha();
          }
          return false;
        }
      }
      _errorMessage = e.message;
      _sessionExpired = true;
      _needsCaptcha = e.needsCaptcha;
      if (_needsCaptcha) {
        _captchaBytes = await _session.fetchCaptcha();
      }
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// 进入或回到应用时自动刷新的最短间隔。
  static const Duration autoRefreshInterval = Duration(minutes: 30);
  DateTime? _lastAutoRefreshAt;

  /// 进入或回到应用时静默抓取成绩与考试，发现新成绩或新考试时返回本次变动。
  ///
  /// 未登录、演示模式、正在同步或距上次不足 [autoRefreshInterval] 时跳过；
  /// 会话过期、网络异常等失败不提示用户，也不改动现有状态文字。
  Future<SyncDiffSnapshot?> autoRefreshScoresAndExams({DateTime? now}) async {
    final at = now ?? DateTime.now();
    if (!_isAuthenticated || _isDemoMode || _isBusy) return null;
    final last = _lastAutoRefreshAt;
    if (last != null && at.difference(last) < autoRefreshInterval) return null;
    _lastAutoRefreshAt = at;

    final prevStatus = _statusMessage;
    final prevError = _errorMessage;
    final prevLatest = _latestSyncDiff;
    _isBusy = true;
    notifyListeners();
    try {
      _session.useWebVpn = _settingsVm.settings.useWebVpn;
      _session.proxyBaseUrl = _settingsVm.settings.proxyBaseUrl;
      await _performJwcSync(
        syncSchedule: false,
        syncScores: true,
        syncExams: true,
        successPrefix: appL10n.loginVmAutoRefreshed,
        keepExistingOnEmpty: true,
      );
    } catch (e) {
      _session.log.warn('AUTO', '自动刷新成绩/考试跳过: $e');
    } finally {
      _statusMessage = prevStatus;
      _errorMessage = prevError;
      _isBusy = false;
      notifyListeners();
    }

    final latest = _latestSyncDiff;
    if (latest == null || identical(latest, prevLatest)) return null;
    return latest.hasScoreChanges || latest.hasExamChanges ? latest : null;
  }

  Future<bool> _performJwcSync({
    required bool syncSchedule,
    required bool syncScores,
    required bool syncExams,
    required String successPrefix,
    bool allowScheduleDiff = true,
    // 自动刷新时接口返回空列表可能只是异常，保留已有数据不覆盖。
    bool keepExistingOnEmpty = false,
    // 换了账号：抓到空结果也必须覆盖，不能保留上一个账号的数据。
    bool accountChanged = false,
  }) async {
    final jwc = _jwcFactory(_session);
    var scheduleCoursesCount = _scheduleVm.schedule.courses.length;
    var scoresCount = _scoresVm.baseScores.length;
    var cetScoresCount = _scoresVm.cetScores.length;
    var fetchedSchedule = false;
    var fetchedScores = false;
    var scheduleSourceTag = '';
    final errors = <String>[];
    final warnings = <String>[];

    final prevSchedule = _scheduleVm.schedule;
    final prevScores = List<ScoreEntry>.of(_scoresVm.baseScores);
    final prevExams = List<ExamEntry>.of(_examsVm.allExams);
    final wasBaselineReady = _isAuthenticated;

    var detectedScheduleDiffs = const <ScheduleChangeItem>[];
    var detectedNewScores = const <ScoreEntry>[];
    var detectedNewExams = const <ExamEntry>[];

    if (syncSchedule) {
      _statusMessage = appL10n.loginVmFetchingSchedule;
      notifyListeners();
      try {
        var schedule = await jwc.fetchSchedule(catalog: _scheduleVm.catalog);
        final jxzlStart = await jwc.fetchSemesterStartDateFromJxzl(
          semester: schedule.semester,
        );
        if (jxzlStart != null) {
          schedule = schedule.copyWith(semesterStartDate: jxzlStart);
        }
        detectedScheduleDiffs = allowScheduleDiff
            ? ScheduleDiffService.diffSchedules(
                previous: prevSchedule,
                next: schedule,
              )
            : const [];
        final scheduleDecision = SyncMergePolicy.decideSchedule(
          previous: prevSchedule,
          fetched: schedule,
          fetchSucceeded: true,
          accountChanged: accountChanged,
        );
        if (scheduleDecision.shouldWrite ||
            (prevSchedule.courses.isEmpty && schedule.isComplete)) {
          await _scheduleVm.setSchedule(
            schedule,
            overrideStart: _settingsVm.settings.semesterStartDate,
            totalWeeks: _settingsVm.settings.totalWeeks,
          );
        }
        fetchedSchedule = true;
        scheduleCoursesCount = _scheduleVm.schedule.courses.length;
        if (_scheduleVm.schedule.source.contains('print')) {
          scheduleSourceTag = appL10n.loginVmPrintExportTag;
        }
      } on IdsLoginException {
        rethrow;
      } catch (e) {
        _session.log.error('SYNC', '课表抓取失败: $e');
        errors.add(appL10n.loginVmScheduleFetchFailed('$e'));
      }
    }

    if (syncScores) {
      _statusMessage = appL10n.loginVmFetchingScores;
      notifyListeners();
      try {
        final scores = await jwc.fetchScores();
        detectedNewScores = ScheduleDiffService.diffNewScores(
          previous: prevScores,
          next: scores,
          treatEmptyAsBaseline: wasBaselineReady,
        );
        final scoresDecision = SyncMergePolicy.decideScores(
          previous: prevScores,
          fetched: scores,
          fetchSucceeded: true,
          accountChanged: accountChanged,
        );
        if (scoresDecision.shouldWrite) {
          await _scoresVm.setScores(scores, keepUserChoices: !accountChanged);
        }
        fetchedScores = true;
        scoresCount = scores.length;
      } on IdsLoginException {
        rethrow;
      } catch (e) {
        _session.log.error('SYNC', '成绩抓取失败: $e');
        errors.add(appL10n.loginVmScoresFetchFailed('$e'));
      }

      _statusMessage = appL10n.loginVmFetchingCet;
      notifyListeners();
      try {
        final cetScores = await jwc.fetchCetScores();
        final cetDecision = SyncMergePolicy.decideCetScores(
          previous: _scoresVm.cetScores,
          fetched: cetScores,
          fetchSucceeded: true,
          accountChanged: accountChanged,
        );
        if (cetDecision.shouldWrite) {
          await _scoresVm.setCetScores(cetDecision.effectiveValue);
        }
        cetScoresCount = _scoresVm.cetScores.length;
      } on IdsLoginException {
        rethrow;
      } catch (e) {
        _session.log.warn('SYNC', '四六级/等级成绩抓取警告: $e');
        warnings.add(appL10n.loginVmCetNotSynced);
      }
    }

    if (syncExams) {
      _statusMessage = appL10n.loginVmFetchingExams;
      notifyListeners();
      try {
        final examSemester = _scheduleVm.schedule.semester;
        final rawExams = await jwc.fetchExams(
          semester: examSemester.isNotEmpty ? examSemester : null,
        );
        final examsDecision = SyncMergePolicy.decideExams(
          previous: prevExams,
          fetched: rawExams,
          fetchSucceeded: true,
          accountChanged: accountChanged,
          clearOnConfirmedEmpty: !keepExistingOnEmpty,
        );
        detectedNewExams = ScheduleDiffService.diffNewExams(
          previous: prevExams,
          next: examsDecision.effectiveValue,
          treatEmptyAsBaseline: wasBaselineReady,
        );
        if (examsDecision.action == SyncWriteAction.replaceWithFetched) {
          await _examsVm.setSyncedExams(examsDecision.effectiveValue);
        } else if (examsDecision.action ==
            SyncWriteAction.pruneExpiredPrevious) {
          await _examsVm.pruneExpiredExams();
        }
      } on IdsLoginException {
        rethrow;
      } catch (e) {
        _session.log.warn('SYNC', '考试安排抓取警告: $e');
        warnings.add(appL10n.loginVmExamsNotSynced('$e'));
      }
    }

    if (detectedScheduleDiffs.isNotEmpty ||
        detectedNewScores.isNotEmpty ||
        detectedNewExams.isNotEmpty) {
      final snapshot = SyncDiffSnapshot(
        id: 'diff_${DateTime.now().millisecondsSinceEpoch}',
        detectedAt: DateTime.now(),
        semester: _scheduleVm.schedule.semester,
        source: 'foreground',
        scheduleChanges: detectedScheduleDiffs,
        newScores: detectedNewScores,
        newExams: detectedNewExams,
      );
      _latestSyncDiff = snapshot;
      _diffHistory = await _syncDiffRepo.appendSnapshot(snapshot);
    }

    await _settingsRepository.saveSessionCookies(
      _session.cookieJar.toJsonString(),
    );

    final requestedPrimaryCount = (syncSchedule ? 1 : 0) + (syncScores ? 1 : 0);
    final succeededPrimaryCount = (fetchedSchedule ? 1 : 0) + (fetchedScores ? 1 : 0);

    if (requestedPrimaryCount > 0 && succeededPrimaryCount == 0) {
      _errorMessage = errors.join(appL10n.loginVmSeparator);
      return false;
    }

    final details = <String>[...errors, ...warnings];
    final sep = appL10n.loginVmSeparator;
    _errorMessage = errors.isEmpty ? null : errors.join(sep);
    final suffix = details.isEmpty ? '' : '$sep${details.join(sep)}';
    final cetPart =
        cetScoresCount > 0 ? appL10n.loginVmCetPart(cetScoresCount) : '';
    _statusMessage = appL10n.loginVmSyncSummary(
      successPrefix,
      scheduleCoursesCount,
      scheduleSourceTag,
      scoresCount,
      cetPart,
      suffix,
    );
    return true;
  }
}
