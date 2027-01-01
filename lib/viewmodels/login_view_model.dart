import 'dart:async';

import 'package:flutter/foundation.dart';

import '../l10n/l10n.dart';

import '../models/account_type.dart';
import '../models/app_settings.dart';
import '../models/cet_score_entry.dart';
import '../models/course_adjustment.dart';
import '../models/course_block_data.dart';
import '../models/course_note.dart';
import '../models/exam_entry.dart';
import '../models/schedule_result.dart';
import '../models/score_entry.dart';
import '../models/sync_diff_models.dart';
import '../repositories/degree_plan_repository.dart';
import '../repositories/dorm_power_repository.dart';
import '../repositories/json_list_store.dart';
import '../repositories/feature_search_repository.dart';
import '../repositories/settings_repository.dart';
import '../repositories/sync_diff_repository.dart';
import '../services/campus_balance_service.dart';
import '../services/demo_mode_service.dart';
import '../services/diagnostic_log.dart';
import '../services/network_error.dart';
import '../services/njust_jwc_service.dart';
import '../services/njust_session.dart';
import '../services/relay_client.dart';
import '../services/schedule_diff_service.dart';
import '../services/sync_merge_policy.dart';
import '../services/system_integration_service.dart';
import 'agenda_view_model.dart';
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
    AgendaViewModel? agendaViewModel,
    SyncDiffRepository? syncDiffRepository,
    SystemIntegrationService? systemIntegrationService,
    NjustJwcService Function(NjustSession session)? jwcFactory,
  })  : _jwcFactory = jwcFactory ?? NjustJwcService.new,
        _scheduleVm = scheduleViewModel,
        _scoresVm = scoresViewModel,
        _examsVm = examsViewModel,
        _settingsVm = settingsViewModel,
        _courseNotesVm = courseNotesViewModel,
        _agendaVm = agendaViewModel,
        _syncDiffRepo = syncDiffRepository ?? SyncDiffRepository(),
        _systemIntegration = systemIntegrationService;

  final NjustSession _session;
  final SettingsRepository _settingsRepository;
  final ScheduleViewModel _scheduleVm;
  final ScoresViewModel _scoresVm;
  final ExamsViewModel _examsVm;
  final SettingsViewModel _settingsVm;
  final CourseNotesViewModel? _courseNotesVm;
  final AgendaViewModel? _agendaVm;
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
  bool _manualLoginInProgress = false;
  Future<bool>? _silentReloginInFlight;
  int _silentReloginCount = 0;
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
    _applyNetworkSettings();
    _diffHistory = await _syncDiffRepo.loadHistory();
    notifyListeners();
  }

  /// The web relay reaches JWC directly, so WebVPN and proxies do not apply.
  void _applyNetworkSettings() {
    final settings = _settingsVm.settings;
    _session.useWebVpn = !isWebRelay &&
        switch (settings.networkMode) {
          NetworkMode.auto =>
            _autoWebVpn && settings.proxyBaseUrl.trim().isEmpty,
          NetworkMode.direct => false,
          NetworkMode.webVpn => true,
        };
    _session.proxyBaseUrl = isWebRelay ? '' : settings.proxyBaseUrl;
  }

  /// What [NetworkMode.auto] came to, and when it was looked at; null when that
  /// has to be done again. Leaving the campus breaks the direct way at once,
  /// while WebVPN goes on working there.
  bool _autoWebVpn = false;
  DateTime? _routeCheckedAt;
  static const Duration _directMaxAge = Duration(minutes: 1);
  static const Duration _webVpnMaxAge = Duration(minutes: 10);

  static bool _isConnectionError(Object error) =>
      error is TimeoutException || isNetworkUnreachableError(error);

  /// Has the route looked at again before the next action if [error] may be due
  /// to it.
  void doubtRoute(Object error) {
    if (_isConnectionError(error)) _routeCheckedAt = null;
  }

  /// Like [_applyNetworkSettings], but first finds out which way works.
  Future<void> _chooseRoute() async {
    final settings = _settingsVm.settings;
    final checkedAt = _routeCheckedAt;
    final isKnown = checkedAt != null &&
        DateTime.now().difference(checkedAt) <
            (_autoWebVpn ? _webVpnMaxAge : _directMaxAge);
    if (!isWebRelay &&
        settings.networkMode == NetworkMode.auto &&
        settings.proxyBaseUrl.trim().isEmpty &&
        !isKnown) {
      final needsWebVpn = await _session.needsWebVpn();
      if (needsWebVpn != null) {
        if (needsWebVpn != _autoWebVpn) {
          _session.log
              .info('网络', needsWebVpn ? '直连不通，改走 WebVPN' : '恢复直连');
        }
        _autoWebVpn = needsWebVpn;
        _routeCheckedAt = DateTime.now();
      }
    }
    _applyNetworkSettings();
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
    // 避免导入的 Cookie 被进行中的自动登录覆盖。
    await _chooseRoute();
    await _silentReloginInFlight;
    _session.cookieJar.importRawCookieHeader(
      cookieHeader,
      domain: _session.useWebVpn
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
    // 请求期间用户可能已退出登录，此时不能再登录回去。
    if (!_isAuthenticated) return false;
    return _silentIdsReloginInternal();
  }

  /// 执行 [action]；会话过期时用已保存的密码自动登录一次并重试一次。
  /// 无法自动登录时抛出原来的 [IdsLoginException]，由调用方提示用户登录。
  ///
  /// 教务在重新登录的瞬间会返回学校的错误页，此时等登录结束后再执行一次。
  Future<T> runWithAutoRelogin<T>(Future<T> Function() action) async {
    final epoch = _sessionEpoch;
    try {
      return await _runWithRelogin(action);
    } on JwcServerErrorException {
      await (_silentReloginInFlight ?? Future<void>.delayed(_serverErrorDelay));
      if (_sessionEpoch != epoch) rethrow;
    }
    return _runWithRelogin(action);
  }

  static const _serverErrorDelay = Duration(seconds: 1);

  Future<T> _runWithRelogin<T>(Future<T> Function() action) async {
    final epoch = _sessionEpoch;
    final reloginCount = _silentReloginCount;
    if (!_isBusy && !_isDemoMode) await _chooseRoute();
    try {
      return await action();
    } on IdsLoginException catch (e) {
      // 会话版本变化说明请求期间用户已退出或重新登录，不再自动登录。
      if (e.needsCaptcha || _sessionEpoch != epoch) rethrow;
      // 请求期间其他页面已经登录成功，直接重试即可。
      final alreadyRenewed = _silentReloginCount != reloginCount;
      if (!alreadyRenewed && !await _silentIdsReloginInternal()) rethrow;
    } catch (e) {
      // 下次操作前重新选择线路。这里不重试：不知道刚才的请求学校是否已经收到。
      doubtRoute(e);
      rethrow;
    }
    return action();
  }

  /// 同时过期的多个请求共用同一次登录。
  Future<bool> _silentIdsReloginInternal() {
    // _needsCaptcha：用户正在手动填写验证码，自动登录会使其失效。
    if (_isDemoMode || _manualLoginInProgress || _needsCaptcha) {
      return Future.value(false);
    }
    return _silentReloginInFlight ??= _performSilentRelogin()
        .whenComplete(() => _silentReloginInFlight = null);
  }

  Future<bool> _performSilentRelogin() async {
    final sys = _systemIntegration;
    if (sys == null) return false;
    final epoch = _sessionEpoch;
    try {
      final studentId = (await sys.readVaultSecret('ids_student_id'))?.trim() ?? '';
      final password = await sys.readVaultSecret('ids_password') ?? '';
      await _chooseRoute();
      if (_sessionEpoch != epoch) return false;
      if (studentId.isEmpty ||
          password.isEmpty ||
          await _settingsRepository.loadSavedPasswordRejected()) {
        // 微信登录没有密码，已保存的密码被拒绝后手动登录成功前也不再提交，
        // 此时只能在学校的登录凭证有效期内续期。
        if (!await _session.renewFromTicket()) return false;
      } else {
        _session.resetPendingLogin();
        await _session.login(
          username: studentId,
          password: password,
          forceIdsLogin: true,
        );
      }
      if (_sessionEpoch != epoch) return false;
      await _settingsRepository.saveSessionCookies(
        _session.cookieJar.toJsonString(),
      );
      _silentReloginCount++;
      return true;
    } catch (e) {
      if (e is IdsLoginException && e.credentialsRejected) {
        await _settingsRepository.saveSavedPasswordRejected(true);
      }
      doubtRoute(e);
      _session.resetPendingLogin();
      _session.log.warn('IDS', '静默续登失败: $e');
      return false;
    } finally {
      // 登录期间用户已退出或清除会话，不能把会话恢复回来。
      if (_sessionEpoch != epoch) _session.cookieJar.clear();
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
      _agendaVm?.setDemoTasksInMemory(DemoModeService.buildDemoTasks());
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
      ?_agendaVm?.initialize(),
    ]);
  }

  Future<void> clearSession() async {
    _session.cookieJar.clear();
    _session.resetPendingLogin();
    _sessionEpoch++;
    await _settingsRepository.saveSessionCookies('');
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

    // 在首个 await 之前生效，避免进行中的请求又自动登录。
    _sessionEpoch++;
    _isAuthenticated = false;
    await _settingsRepository.saveSessionCookies('');
    await _settingsRepository.saveIsLoggedIn(false);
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
    if (clearCachedData) {
      await _settingsRepository.clearCampusBalancesCache(_lastStudentId);
      await const DormPowerRepository().clear(_lastStudentId);
      await const DegreePlanRepository().clear(_lastStudentId);
      await const FeatureSearchRepository().clearAll();
      _lastStudentId = '';
      await _settingsRepository.saveLastStudentId('');
      await _scheduleVm.clearAll();
      await _scoresVm.clearAll();
      await _examsVm.clearAll();
      await _courseNotesVm?.clearAll();
      await _agendaVm?.clearAll();
      await _syncDiffRepo.clearAll();
      await JsonListStore.discardDamagedCopies();
      _diffHistory = const [];
      _latestSyncDiff = null;
    }
    notifyListeners();
  }

  /// 微信登录在独立会话中进行，成功后交给 [loginAndSyncAll] 接管。
  /// [resumed]：上次没完成的登录，要沿用当时的线路。
  Future<NjustSession> createQrSession({QrLoginRequest? resumed}) async {
    if (resumed == null) await _chooseRoute();
    final session = _session.detached();
    if (resumed != null) session.useWebVpn = resumed.usesWebVpn;
    return session;
  }

  /// [signedInSession]：已通过微信登录的会话，此时不使用密码。
  /// [reuseSession]：同一账号先用现有会话同步，失效时才重新登录。
  Future<bool> loginAndSyncAll({
    required String studentId,
    required String password,
    String? captcha,
    bool syncSchedule = true,
    bool syncScores = true,
    bool syncExams = true,
    bool forceIdsLogin = false,
    bool verifyCredentials = false,
    NjustSession? signedInSession,
    bool reuseSession = false,
  }) async {
    if (_accountType == AccountType.graduate) {
      _errorMessage = appL10n.loginVmGraduateUnsupported;
      notifyListeners();
      return false;
    }

    // 上次同步出错时完整登录一次，避免一直停在有问题的会话上。
    final canReuse = reuseSession &&
        _errorMessage == null &&
        _isAuthenticated &&
        !_isDemoMode &&
        hasSessionCookies;
    _isBusy = true;
    _manualLoginInProgress = true;
    _errorMessage = null;
    _sessionExpired = false;
    _statusMessage = appL10n.loginVmConnecting;
    notifyListeners();
    // 两次登录共用同一个会话，先等自动登录结束。
    await _silentReloginInFlight;

    final trimmedId = studentId.trim();
    final savedId = await _settingsRepository.loadLastStudentId();
    final sameAccount = savedId.isEmpty || savedId == trimmedId;

    final prevLastStudentId = _lastStudentId;
    final prevIsAuthenticated = _isAuthenticated;
    final prevIsDemoMode = _isDemoMode;
    final prevSessionCookiesJson = _session.cookieJar.toJsonString();
    final prevSessionStudentId = _session.currentStudentId;
    final prevLastLoginVerified = _session.lastLoginVerifiedCredentials;
    final prevPersistedCookiesJson =
        await _settingsRepository.loadSessionCookies();
    final prevIsLoggedIn = await _settingsRepository.loadIsLoggedIn();
    var switchedCommitted = false;

    void restoreSessionIdentityInMemory() {
      _session.cookieJar.clear();
      if (prevSessionCookiesJson.isNotEmpty) {
        _session.cookieJar.loadFromJsonString(prevSessionCookiesJson);
      }
      _session.currentStudentId = prevSessionStudentId;
      _session.lastLoginVerifiedCredentials = prevLastLoginVerified;
      _session.resetPendingLogin();
      _lastStudentId = prevLastStudentId;
      _isAuthenticated = prevIsAuthenticated;
      _isDemoMode = prevIsDemoMode;
    }

    var reusing = false;
    Future<void> signIn() => _session.login(
          username: studentId,
          password: password,
          captcha: captcha,
          forceIdsLogin: forceIdsLogin,
          verifyCredentials: verifyCredentials || !sameAccount,
        );

    try {
      if (signedInSession == null) {
        await _chooseRoute();
      } else {
        // Its cookies are only good for the way it signed in.
        _autoWebVpn = signedInSession.useWebVpn;
        _routeCheckedAt = DateTime.now();
        _applyNetworkSettings();
        _session.useWebVpn = signedInSession.useWebVpn;
      }

      if (!sameAccount) {
        // The stored session belongs to the previous account; reusing it would
        // sync that account's data under the new student ID.
        _session.cookieJar.clear();
        _session.resetPendingLogin();
      }

      if (signedInSession != null) {
        _session.resetPendingLogin();
        _session.cookieJar
            .loadFromJsonString(signedInSession.cookieJar.toJsonString());
        _session.currentStudentId = trimmedId;
        _session.lastLoginVerifiedCredentials = false;
      } else if (canReuse && savedId == trimmedId) {
        _session.lastLoginVerifiedCredentials = false;
        reusing = true;
      } else {
        await signIn();
      }

      if (sameAccount) {
        // Leave the demo before syncing so real data is persisted, diffed against
        // the real baseline, and the user's custom courses/notes come back.
        if (_isDemoMode) {
          await _leaveDemoMode();
        }
        _lastStudentId = trimmedId;
        await _settingsRepository.saveLastStudentId(_lastStudentId);
        await _settingsRepository.saveSessionCookies(
          _session.cookieJar.toJsonString(),
        );

        Future<bool> sync() => _performJwcSync(
              syncSchedule: syncSchedule,
              syncScores: syncScores,
              syncExams: syncExams,
              successPrefix: appL10n.loginVmLoginSynced,
              allowScheduleDiff: !_isDemoMode,
              accountChanged: false,
            );
        bool syncOk;
        try {
          syncOk = await sync();
        } on IdsLoginException {
          if (!reusing) rethrow;
          _statusMessage = appL10n.loginVmConnecting;
          notifyListeners();
          await signIn();
          syncOk = await sync();
        }
        if (!syncOk) {
          return false;
        }

        _isAuthenticated = true;
        _isDemoMode = false;
        _sessionEpoch++;
        await _settingsRepository.saveIsLoggedIn(true);
        // 登录页只在同步成功后保存新密码，因此到这里才恢复自动登录。
        if (_session.lastLoginVerifiedCredentials) {
          await _settingsRepository.saveSavedPasswordRejected(false);
        }
        _needsCaptcha = false;
        _captchaBytes = null;
        return true;
      }

      // Account switch: stage all fetched primary data in memory first; never
      // wipe or overwrite the previous account until every required dataset is
      // verified ready to persist.
      final staged = await _fetchJwcStage(
        syncSchedule: syncSchedule,
        syncScores: syncScores,
        syncExams: syncExams,
        allowScheduleDiff: false,
        keepExistingOnEmpty: false,
        accountChanged: true,
      );

      final scheduleReady =
          !syncSchedule || (staged.fetchedSchedule && staged.shouldWriteSchedule);
      final scoresReady =
          !syncScores || (staged.fetchedScores && staged.shouldWriteScores);
      final examsOnlyReady =
          syncSchedule || syncScores || !syncExams || staged.fetchedExams;

      if (!scheduleReady || !scoresReady || !examsOnlyReady) {
        final msgs = <String>[...staged.errors, ...staged.warnings];
        _errorMessage = msgs.isEmpty
            ? appL10n.loginVmSyncFailed('primary data incomplete')
            : msgs.join(appL10n.loginVmSeparator);
        restoreSessionIdentityInMemory();
        return false;
      }

      if (_isDemoMode) {
        await _leaveDemoMode();
      }

      final snapSchedule = _scheduleVm.schedule;
      final snapCustomCourses =
          List<CourseBlockData>.of(_scheduleVm.customCourses);
      final snapAdjustments =
          List<CourseAdjustment>.of(_scheduleVm.adjustments);
      final snapScores = List<ScoreEntry>.of(_scoresVm.baseScores);
      final snapCetScores = List<CetScoreEntry>.of(_scoresVm.cetScores);
      final snapSyncedExams = List<ExamEntry>.of(_examsVm.syncedExams);
      final snapCustomExams = List<ExamEntry>.of(_examsVm.customExams);
      final snapNotes =
          List<CourseNoteData>.of(_courseNotesVm?.allNotes ?? const []);
      final snapTasks = _agendaVm?.tasks ?? const [];
      final snapLabs = _agendaVm?.labs ?? const [];
      final snapDiffHistory = await _syncDiffRepo.loadHistory();
      final snapLatestDiff = _latestSyncDiff;
      final snapVaultId =
          await _systemIntegration?.readVaultSecret('ids_student_id');
      final snapVaultPwd =
          await _systemIntegration?.readVaultSecret('ids_password');
      final snapBalances = savedId.isNotEmpty
          ? await _settingsRepository.loadCampusBalancesCache(savedId)
          : null;

      try {
        // Keeps a background sync of the previous account from writing while
        // the data is being replaced.
        await _settingsRepository.saveIsLoggedIn(false);
        await _systemIntegration?.deleteVaultSecret('ids_student_id');
        await _systemIntegration?.deleteVaultSecret('ids_password');
        await _settingsRepository.clearCampusBalancesCache(savedId);
        await const FeatureSearchRepository().clearAll();

        final nextSchedule =
            staged.schedule ?? const ScheduleResult(semester: '', courses: []);
        await _scheduleVm.replaceAll(
          schedule: nextSchedule,
          customCourses: const [],
          adjustments: const [],
          overrideStart: _settingsVm.settings.semesterStartDate,
          totalWeeks: _settingsVm.settings.totalWeeks,
          recalculateWeek: true,
        );
        await _scoresVm.replaceAll(
          scores: staged.scores ?? const [],
          cetScores: staged.cetScores ?? const [],
        );
        await _examsVm.replaceAll(
          synced: staged.exams ?? const [],
          custom: const [],
        );
        await _courseNotesVm?.clearAll();
        await _agendaVm?.clearAll();
        await _syncDiffRepo.clearAll();
        _diffHistory = const [];
        _latestSyncDiff = null;

        _lastStudentId = trimmedId;
        await _settingsRepository.saveLastStudentId(_lastStudentId);
        await _settingsRepository.saveSessionCookies(
          _session.cookieJar.toJsonString(),
        );
        await _settingsRepository.saveIsLoggedIn(true);
        _isAuthenticated = true;
        _isDemoMode = false;
        _sessionEpoch++;
        switchedCommitted = true;
        unawaited(const DormPowerRepository().clear(savedId));
        unawaited(const DegreePlanRepository().clear(savedId));
      } catch (e) {
        Future<void> bestEffort(Future<void> Function() action) async {
          try {
            await action();
          } catch (_) {}
        }

        await bestEffort(
          () => _scheduleVm.replaceAll(
            schedule: snapSchedule,
            customCourses: snapCustomCourses,
            adjustments: snapAdjustments,
            overrideStart: _settingsVm.settings.semesterStartDate,
            totalWeeks: _settingsVm.settings.totalWeeks,
            recalculateWeek: true,
          ),
        );
        await bestEffort(
          () => _scoresVm.replaceAll(
            scores: snapScores,
            cetScores: snapCetScores,
          ),
        );
        await bestEffort(
          () => _examsVm.replaceAll(
            synced: snapSyncedExams,
            custom: snapCustomExams,
          ),
        );
        if (_courseNotesVm != null) {
          await bestEffort(() => _courseNotesVm.replaceAll(snapNotes));
        }
        if (_agendaVm != null) {
          await bestEffort(() => _agendaVm.replaceTasks(snapTasks));
          await bestEffort(() => _agendaVm.replaceLabs(snapLabs));
        }
        await bestEffort(() => _syncDiffRepo.replaceHistory(snapDiffHistory));
        _diffHistory = snapDiffHistory;
        _latestSyncDiff = snapLatestDiff;
        if (snapVaultId != null && snapVaultId.isNotEmpty) {
          await bestEffort(
            () => _systemIntegration!.saveVaultSecret(
              'ids_student_id',
              snapVaultId,
            ),
          );
        }
        if (snapVaultPwd != null && snapVaultPwd.isNotEmpty) {
          await bestEffort(
            () => _systemIntegration!.saveVaultSecret(
              'ids_password',
              snapVaultPwd,
            ),
          );
        }
        if (snapBalances != null && savedId.isNotEmpty) {
          await bestEffort(
            () => _settingsRepository.saveCampusBalancesCache(
              savedId,
              snapBalances.balances,
            ),
          );
        }
        await bestEffort(
          () => _settingsRepository.saveLastStudentId(savedId),
        );
        await bestEffort(
          () => _settingsRepository.saveSessionCookies(prevPersistedCookiesJson),
        );
        await bestEffort(
          () => _settingsRepository.saveIsLoggedIn(prevIsLoggedIn),
        );
        restoreSessionIdentityInMemory();
        rethrow;
      }

      await _settingsRepository.saveSavedPasswordRejected(false);
      await _settingsRepository.saveExpiryNoticeSent(false);
      await JsonListStore.discardDamagedCopies();
      _applySyncSummary(
        staged: staged,
        successPrefix: appL10n.loginVmLoginSynced,
      );
      _needsCaptcha = false;
      _captchaBytes = null;
      return true;
    } on IdsLoginException catch (e) {
      if (!sameAccount && !switchedCommitted && !e.needsCaptcha) {
        restoreSessionIdentityInMemory();
      }
      _errorMessage = e.message;
      _needsCaptcha = e.needsCaptcha;
      if (_needsCaptcha) {
        _captchaBytes = await _session.fetchCaptcha();
      }
      return false;
    } catch (e) {
      if (!sameAccount && !switchedCommitted) {
        restoreSessionIdentityInMemory();
      }
      doubtRoute(e);
      _session.log.error('SYNC', '同步异常: $e');
      _errorMessage = appL10n.loginVmSyncFailed('$e');
      return false;
    } finally {
      _manualLoginInProgress = false;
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
    final epoch = _sessionEpoch;
    try {
      await _chooseRoute();
      if (_sessionEpoch != epoch) return false;
      return await _performJwcSync(
        syncSchedule: syncSchedule,
        syncScores: syncScores,
        syncExams: syncExams,
        successPrefix: appL10n.loginVmSessionSynced,
      );
    } on IdsLoginException catch (e) {
      // 期间用户已退出登录：不能再登录回去。
      if (_sessionEpoch != epoch) return false;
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
      doubtRoute(e);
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
  /// 会话过期时尝试自动登录；仍失败或网络异常时不提示用户，也不改动现有状态文字。
  Future<SyncDiffSnapshot?> autoRefreshScoresAndExams({DateTime? now}) async {
    final at = now ?? DateTime.now();
    if (!_isAuthenticated || _isDemoMode || _isBusy) return null;
    final last = _lastAutoRefreshAt;
    if (last != null && at.difference(last) < autoRefreshInterval) return null;
    _lastAutoRefreshAt = at;

    final prevStatus = _statusMessage;
    final prevError = _errorMessage;
    final prevLatest = _latestSyncDiff;
    final epoch = _sessionEpoch;
    _isBusy = true;
    notifyListeners();
    try {
      await _chooseRoute();
      if (_sessionEpoch != epoch) return null;
      await runWithAutoRelogin(
        () => _performJwcSync(
          syncSchedule: false,
          syncScores: true,
          syncExams: true,
          successPrefix: appL10n.loginVmAutoRefreshed,
          keepExistingOnEmpty: true,
        ),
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

  Future<({
    ScheduleResult? schedule,
    bool shouldWriteSchedule,
    bool fetchedSchedule,
    String scheduleSourceTag,
    List<ScoreEntry>? scores,
    bool shouldWriteScores,
    bool fetchedScores,
    List<CetScoreEntry>? cetScores,
    bool shouldWriteCet,
    bool fetchedCet,
    List<ExamEntry>? exams,
    SyncWriteAction examsAction,
    bool fetchedExams,
    List<ScheduleChangeItem> scheduleDiffs,
    List<ScoreEntry> newScores,
    List<ExamEntry> newExams,
    List<String> errors,
    List<String> warnings,
  })> _fetchJwcStage({
    required bool syncSchedule,
    required bool syncScores,
    required bool syncExams,
    required bool allowScheduleDiff,
    required bool keepExistingOnEmpty,
    required bool accountChanged,
  }) async {
    final jwc = _jwcFactory(_session);
    var scheduleSourceTag = '';

    final prevSchedule = _scheduleVm.schedule;
    final prevScores = accountChanged
        ? const <ScoreEntry>[]
        : List<ScoreEntry>.of(_scoresVm.baseScores);
    final prevCetScores = accountChanged
        ? const <CetScoreEntry>[]
        : List<CetScoreEntry>.of(_scoresVm.cetScores);
    final prevExams = accountChanged
        ? const <ExamEntry>[]
        : List<ExamEntry>.of(_examsVm.allExams);
    final wasBaselineReady = !accountChanged && _isAuthenticated;

    ScheduleResult? stagedSchedule;
    var shouldWriteSchedule = false;
    var fetchedSchedule = false;

    List<ScoreEntry>? stagedScores;
    var shouldWriteScores = false;
    var fetchedScores = false;

    List<CetScoreEntry>? stagedCetScores;
    var shouldWriteCet = false;
    var fetchedCet = false;

    List<ExamEntry>? stagedExams;
    var examsAction = SyncWriteAction.keepPrevious;
    var fetchedExams = false;

    var detectedScheduleDiffs = const <ScheduleChangeItem>[];
    var detectedNewScores = const <ScoreEntry>[];
    var detectedNewExams = const <ExamEntry>[];

    // 学校服务器时常卡住几秒，各项同时请求，避免逐项累加等待时间。
    // 状态文字显示仍未完成的第一项。
    final pending = <String>[
      if (syncSchedule) appL10n.loginVmFetchingSchedule,
      if (syncScores) appL10n.loginVmFetchingScores,
      if (syncScores) appL10n.loginVmFetchingCet,
      if (syncExams) appL10n.loginVmFetchingExams,
    ];
    void showPending() {
      if (pending.isEmpty) return;
      _statusMessage = pending.first;
      notifyListeners();
    }

    Future<void> track(String label, Future<void> Function() fetch) async {
      try {
        await fetch();
      } finally {
        pending.remove(label);
        showPending();
      }
    }

    // 校历和考试只需要学期，不必等整张课表；课表抓取失败时为 null。
    final semesterKnown = Completer<String?>();
    semesterKnown.future.ignore();
    void setSemester(String? semester) {
      if (!semesterKnown.isCompleted) semesterKnown.complete(semester);
    }

    Future<ScheduleResult> fetchRawSchedule() async {
      try {
        final raw = await jwc.fetchSchedule(catalog: _scheduleVm.catalog);
        setSemester(raw.semester);
        return raw;
      } on IdsLoginException catch (e) {
        if (!semesterKnown.isCompleted) semesterKnown.completeError(e);
        rethrow;
      } catch (_) {
        setSemester(null);
        rethrow;
      }
    }

    Future<DateTime?> fetchSemesterStart() async {
      final semester = await semesterKnown.future;
      if (semester == null) return null;
      try {
        return await jwc.fetchSemesterStartDateFromJxzl(semester: semester);
      } on IdsLoginException {
        rethrow;
      } catch (e) {
        _session.log.warn('SYNC', '教学周历抓取警告: $e');
        return null;
      }
    }

    String? scheduleError;
    String? scoresError;
    String? jxzlWarning;
    String? cetWarning;
    String? examsWarning;

    Future<void> stageSchedule() async {
      try {
        jwc.onSemesterKnown = setSemester;
        final rawFuture = fetchRawSchedule();
        final startFuture = fetchSemesterStart();
        await Future.wait([rawFuture, startFuture]);
        final rawSchedule = await rawFuture;
        final jxzlStart = await startFuture;
        if (jxzlStart == null) jxzlWarning = appL10n.loginVmJxzlNotSynced;
        final scheduleDecision = SyncMergePolicy.decideSchedule(
          previous: prevSchedule,
          fetched: rawSchedule,
          fetchSucceeded: true,
          accountChanged: accountChanged,
          jxzlStart: jxzlStart,
        );
        final resolvedSchedule = scheduleDecision.shouldWrite
            ? scheduleDecision.effectiveValue
            : SyncMergePolicy.applySemesterStartDate(
                previous: prevSchedule,
                fetched: rawSchedule,
                jxzlStart: jxzlStart,
                accountChanged: accountChanged,
              );
        shouldWriteSchedule = scheduleDecision.shouldWrite ||
            (prevSchedule.courses.isEmpty && rawSchedule.isComplete);
        stagedSchedule = resolvedSchedule;
        detectedScheduleDiffs = allowScheduleDiff
            ? ScheduleDiffService.diffSchedules(
                previous: prevSchedule,
                next: resolvedSchedule,
              )
            : const [];
        fetchedSchedule = true;
        if (resolvedSchedule.source.contains('print')) {
          scheduleSourceTag = appL10n.loginVmPrintExportTag;
        }
      } on IdsLoginException {
        rethrow;
      } catch (e) {
        doubtRoute(e);
        _session.log.error('SYNC', '课表抓取失败: $e');
        scheduleError = appL10n.loginVmScheduleFetchFailed('$e');
      }
    }

    Future<void> stageScores() async {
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
        shouldWriteScores = scoresDecision.shouldWrite;
        stagedScores = scoresDecision.effectiveValue;
        fetchedScores = true;
      } on IdsLoginException {
        rethrow;
      } catch (e) {
        doubtRoute(e);
        _session.log.error('SYNC', '成绩抓取失败: $e');
        scoresError = appL10n.loginVmScoresFetchFailed('$e');
      }
    }

    Future<void> stageCetScores() async {
      try {
        final cetScores = await jwc.fetchCetScores();
        final cetDecision = SyncMergePolicy.decideCetScores(
          previous: prevCetScores,
          fetched: cetScores,
          fetchSucceeded: true,
          accountChanged: accountChanged,
        );
        shouldWriteCet = cetDecision.shouldWrite;
        stagedCetScores = cetDecision.effectiveValue;
        fetchedCet = true;
      } on IdsLoginException {
        rethrow;
      } catch (e) {
        _session.log.warn('SYNC', '四六级/等级成绩抓取警告: $e');
        cetWarning = appL10n.loginVmCetNotSynced;
      }
    }

    Future<void> stageExams() async {
      try {
        final semester =
            (syncSchedule ? await semesterKnown.future : null) ?? '';
        final examSemester = semester.isNotEmpty
            ? semester
            : (!accountChanged ? prevSchedule.semester : '');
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
        examsAction = examsDecision.action;
        stagedExams = examsDecision.effectiveValue;
        fetchedExams = true;
      } on IdsLoginException {
        rethrow;
      } catch (e) {
        doubtRoute(e);
        _session.log.warn('SYNC', '考试安排抓取警告: $e');
        examsWarning = appL10n.loginVmExamsNotSynced('$e');
      }
    }

    showPending();
    // 登录失效时也等全部请求结束再抛出，避免重新登录期间旧请求仍在进行。
    await Future.wait([
      if (syncSchedule) track(appL10n.loginVmFetchingSchedule, stageSchedule),
      if (syncScores) track(appL10n.loginVmFetchingScores, stageScores),
      if (syncScores) track(appL10n.loginVmFetchingCet, stageCetScores),
      if (syncExams) track(appL10n.loginVmFetchingExams, stageExams),
    ]);

    final errors = [?scheduleError, ?scoresError];
    final warnings = [?jxzlWarning, ?cetWarning, ?examsWarning];

    return (
      schedule: stagedSchedule,
      shouldWriteSchedule: shouldWriteSchedule,
      fetchedSchedule: fetchedSchedule,
      scheduleSourceTag: scheduleSourceTag,
      scores: stagedScores,
      shouldWriteScores: shouldWriteScores,
      fetchedScores: fetchedScores,
      cetScores: stagedCetScores,
      shouldWriteCet: shouldWriteCet,
      fetchedCet: fetchedCet,
      exams: stagedExams,
      examsAction: examsAction,
      fetchedExams: fetchedExams,
      scheduleDiffs: detectedScheduleDiffs,
      newScores: detectedNewScores,
      newExams: detectedNewExams,
      errors: errors,
      warnings: warnings,
    );
  }

  void _applySyncSummary({
    required ({
      ScheduleResult? schedule,
      bool shouldWriteSchedule,
      bool fetchedSchedule,
      String scheduleSourceTag,
      List<ScoreEntry>? scores,
      bool shouldWriteScores,
      bool fetchedScores,
      List<CetScoreEntry>? cetScores,
      bool shouldWriteCet,
      bool fetchedCet,
      List<ExamEntry>? exams,
      SyncWriteAction examsAction,
      bool fetchedExams,
      List<ScheduleChangeItem> scheduleDiffs,
      List<ScoreEntry> newScores,
      List<ExamEntry> newExams,
      List<String> errors,
      List<String> warnings,
    }) staged,
    required String successPrefix,
  }) {
    final scheduleCoursesCount = _scheduleVm.schedule.courses.length;
    final scoresCount = staged.fetchedScores
        ? (staged.scores?.length ?? _scoresVm.baseScores.length)
        : _scoresVm.baseScores.length;
    final cetScoresCount = _scoresVm.cetScores.length;
    final details = <String>[...staged.errors, ...staged.warnings];
    final sep = appL10n.loginVmSeparator;
    _errorMessage = staged.errors.isEmpty ? null : staged.errors.join(sep);
    final suffix = details.isEmpty ? '' : '$sep${details.join(sep)}';
    final cetPart =
        cetScoresCount > 0 ? appL10n.loginVmCetPart(cetScoresCount) : '';
    _statusMessage = appL10n.loginVmSyncSummary(
      successPrefix,
      scheduleCoursesCount,
      staged.scheduleSourceTag,
      scoresCount,
      cetPart,
      suffix,
    );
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
    final epoch = _sessionEpoch;
    final staged = await _fetchJwcStage(
      syncSchedule: syncSchedule,
      syncScores: syncScores,
      syncExams: syncExams,
      allowScheduleDiff: allowScheduleDiff,
      keepExistingOnEmpty: keepExistingOnEmpty,
      accountChanged: accountChanged,
    );
    // 抓取期间用户已退出登录：不能再把数据写回来。
    if (_sessionEpoch != epoch) return false;

    if (staged.shouldWriteSchedule && staged.schedule != null) {
      await _scheduleVm.setSchedule(
        staged.schedule!,
        overrideStart: _settingsVm.settings.semesterStartDate,
        totalWeeks: _settingsVm.settings.totalWeeks,
      );
    }
    if (staged.shouldWriteScores && staged.scores != null) {
      await _scoresVm.setScores(
        staged.scores!,
        keepUserChoices: !accountChanged,
      );
    }
    if (staged.shouldWriteCet && staged.cetScores != null) {
      await _scoresVm.setCetScores(staged.cetScores!);
    }
    if (staged.examsAction == SyncWriteAction.replaceWithFetched &&
        staged.exams != null) {
      await _examsVm.setSyncedExams(staged.exams!);
    } else if (staged.examsAction == SyncWriteAction.pruneExpiredPrevious) {
      await _examsVm.pruneExpiredExams();
    }

    if (staged.scheduleDiffs.isNotEmpty ||
        staged.newScores.isNotEmpty ||
        staged.newExams.isNotEmpty) {
      final snapshot = SyncDiffSnapshot(
        id: 'diff_${DateTime.now().millisecondsSinceEpoch}',
        detectedAt: DateTime.now(),
        semester: _scheduleVm.schedule.semester,
        source: 'foreground',
        scheduleChanges: staged.scheduleDiffs,
        newScores: staged.newScores,
        newExams: staged.newExams,
      );
      _latestSyncDiff = snapshot;
      _diffHistory = await _syncDiffRepo.appendSnapshot(snapshot);
    }

    await _settingsRepository.saveSessionCookies(
      _session.cookieJar.toJsonString(),
    );

    final requestedPrimaryCount = (syncSchedule ? 1 : 0) + (syncScores ? 1 : 0);
    final succeededPrimaryCount =
        (staged.fetchedSchedule ? 1 : 0) + (staged.fetchedScores ? 1 : 0);

    if (requestedPrimaryCount > 0 && succeededPrimaryCount == 0) {
      _errorMessage = staged.errors.join(appL10n.loginVmSeparator);
      return false;
    }

    await _settingsRepository.saveExpiryNoticeSent(false);
    _applySyncSummary(staged: staged, successPrefix: successPrefix);
    return true;
  }
}
