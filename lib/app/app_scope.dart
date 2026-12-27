import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/agenda.dart';
import '../models/course_category_catalog.dart';
import '../repositories/agenda_repository.dart';
import '../repositories/course_notes_repository.dart';
import '../repositories/exams_repository.dart';
import '../repositories/schedule_repository.dart';
import '../repositories/scores_repository.dart';
import '../repositories/settings_repository.dart';
import '../services/app_update_service.dart';
import '../services/background_sync_service.dart';
import '../services/course_category_service.dart';
import '../services/diagnostic_log.dart';
import '../services/feedback_service.dart';
import '../services/njust_jwc_service.dart';
import '../services/njust_session.dart';
import '../services/onboarding_service.dart';
import '../services/relay_client.dart';
import '../services/relay_invite.dart';
import '../services/system_integration_service.dart';
import '../services/whats_new_service.dart';
import '../viewmodels/agenda_view_model.dart';
import '../viewmodels/course_notes_view_model.dart';
import '../viewmodels/exams_view_model.dart';
import '../viewmodels/login_view_model.dart';
import '../viewmodels/schedule_view_model.dart';
import '../viewmodels/scores_view_model.dart';
import '../viewmodels/settings_view_model.dart';
import '../widgets/interactive_feature_tour.dart';

/// Dependency container holding initialized repositories, services, and ViewModels.
class AppController {
  AppController._({
    required this.diagnosticLog,
    required this.session,
    required this.relayInvite,
    required this.updateService,
    required this.feedbackService,
    required this.systemIntegrationService,
    required this.onboardingService,
    required this.whatsNewService,
    required this.enableAutoUpdateCheck,
    required this.settingsViewModel,
    required this.scheduleViewModel,
    required this.scoresViewModel,
    required this.examsViewModel,
    required this.courseNotesViewModel,
    required this.agendaViewModel,
    required this.loginViewModel,
  }) {
    scheduleViewModel.addListener(_scheduleNativeSync);
    examsViewModel.addListener(_scheduleNativeSync);
    settingsViewModel.addListener(_scheduleNativeSync);
    courseNotesViewModel.addListener(_scheduleNativeSync);
    agendaViewModel.addListener(_scheduleNativeSync);
    systemIntegrationService.addListener(_scheduleNativeSync);
  }

  final DiagnosticLog diagnosticLog;
  final NjustSession session;

  /// Only set in the web build that signs in through the relay.
  final RelayInvite? relayInvite;
  final AppUpdateService updateService;
  final FeedbackService feedbackService;
  final SystemIntegrationService systemIntegrationService;
  final OnboardingService onboardingService;
  final WhatsNewService whatsNewService;
  final bool enableAutoUpdateCheck;
  final SettingsViewModel settingsViewModel;
  final ScheduleViewModel scheduleViewModel;
  final ScoresViewModel scoresViewModel;
  final ExamsViewModel examsViewModel;
  final CourseNotesViewModel courseNotesViewModel;
  final AgendaViewModel agendaViewModel;

  /// Everything with a date, gathered from the view models.
  Agenda get agenda => Agenda(
        tasks: agendaViewModel.tasks,
        notes: courseNotesViewModel.allNotes,
        exams: examsViewModel.allExams,
        labs: agendaViewModel.labs,
      );
  final LoginViewModel loginViewModel;
  final TourAnchors tourAnchors = TourAnchors();
  final RouteObserver<ModalRoute<dynamic>> routeObserver =
      RouteObserver<ModalRoute<dynamic>>();

  Timer? _nativeSyncDebounce;
  bool _disposed = false;

  /// Last [BackgroundSyncService.dataVersionKey] value already loaded into memory.
  int _appliedBgVersion = 0;

  void _scheduleNativeSync() {
    if (_disposed) return;
    _nativeSyncDebounce?.cancel();
    _nativeSyncDebounce = Timer(const Duration(milliseconds: 180), () {
      if (!_disposed) {
        unawaited(syncNativeWidgetsAndReminders());
      }
    });
  }

  Future<void> syncNativeWidgetsAndReminders() async {
    await systemIntegrationService.syncAppLanguage(
      settingsViewModel.settings.language,
    );
    // Demo data must never reach home-screen widgets or schedule real alarms.
    if (loginViewModel.isDemoMode) return;
    return systemIntegrationService.syncToNative(
      schedule: scheduleViewModel.schedule,
      baseCourses: scheduleViewModel.allBaseCourses,
      adjustments: scheduleViewModel.adjustments,
      exams: examsViewModel.allExams,
      settings: settingsViewModel.settings,
      coursesWithPendingTodos: courseNotesViewModel.coursesWithPendingTodos,
      agenda: agenda,
    );
  }

  /// Reloads persisted state from SharedPreferences after a headless background sync.
  /// Only acts when a background sync has written newer data than what is in
  /// memory; otherwise (returning from a picker, another app, etc.) it is a no-op.
  Future<void> reloadFromDiskAfterBackgroundSync() async {
    // Skip during demo or an in-flight foreground sync; a later resume retries.
    if (_disposed || loginViewModel.isDemoMode || loginViewModel.isBusy) return;
    final SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      await prefs.reload();
    } catch (_) {
      return;
    }
    final version = prefs.getInt(BackgroundSyncService.dataVersionKey) ?? 0;
    if (_disposed || version == _appliedBgVersion) return;
    // A background re-login may have rotated the session cookies; take them
    // over so the next foreground save does not write the stale ones back.
    final cookiesJson = await SettingsRepository().loadSessionCookies();
    if (cookiesJson.isNotEmpty) {
      session.cookieJar.loadFromJsonString(cookiesJson);
    }
    await settingsViewModel.initialize();
    final settings = settingsViewModel.settings;
    await Future.wait([
      scheduleViewModel.initialize(
        overrideStart: settings.semesterStartDate,
        totalWeeks: settings.totalWeeks,
        preserveSelection: true,
      ),
      scoresViewModel.initialize(),
      examsViewModel.initialize(),
      courseNotesViewModel.initialize(),
      loginViewModel.reloadDiffHistory(),
      systemIntegrationService.initialize(),
    ]);
    if (!_disposed) {
      _appliedBgVersion = version;
    }
  }

  static Future<AppController> create({
    bool loadAssets = true,
    bool? enableAutoUpdateCheck,
    bool? enableOnboardingGate,
    bool? enableWhatsNewPrompt,
    WhatsNewService? whatsNewService,
    FeedbackService? feedbackService,
    CourseNotesRepository? courseNotesRepository,
    NjustSession? session,
    NjustJwcService Function(NjustSession session)? jwcFactory,
  }) async {
    final onboardingService = OnboardingService();
    await onboardingService.initialize(
      enableGate: enableOnboardingGate ?? loadAssets,
      checkPlatformInstallTime: loadAssets,
    );

    final whatsNew = whatsNewService ?? WhatsNewService();
    if (whatsNewService == null) {
      await whatsNew.initialize(
        enablePrompt: enableWhatsNewPrompt ?? loadAssets,
        checkPlatformInstallTime: loadAssets,
        isFreshInstallHint: onboardingService.pendingInteractiveTour,
      );
    }

    final log = session?.log ?? DiagnosticLog();
    final relayInvite = isWebRelay ? await RelayInvite.load() : null;
    final effectiveSession = session ??
        NjustSession(
          log: log,
          client:
              relayInvite == null ? null : RelayClient(invite: relayInvite),
        );
    final updateService = AppUpdateService();
    final fbService = feedbackService ?? FeedbackService();
    final sysIntegration = SystemIntegrationService();
    await sysIntegration.initialize();

    final settingsRepo = SettingsRepository();
    final scheduleRepo = ScheduleRepository();
    final scoresRepo = ScoresRepository();
    final examsRepo = ExamsRepository();
    final notesRepo = courseNotesRepository ?? CourseNotesRepository();

    final catalog = loadAssets
        ? await CourseCategoryService.loadCatalog()
        : CourseCategoryCatalog.empty;

    final settingsVm = SettingsViewModel(repository: settingsRepo);
    await settingsVm.initialize();

    final scheduleVm = ScheduleViewModel(
      repository: scheduleRepo,
      catalog: catalog,
    );
    await scheduleVm.initialize(
      overrideStart: settingsVm.settings.semesterStartDate,
      totalWeeks: settingsVm.settings.totalWeeks,
    );

    final scoresVm = ScoresViewModel(repository: scoresRepo);
    await scoresVm.initialize();

    final examsVm = ExamsViewModel(repository: examsRepo);
    await examsVm.initialize();

    final notesVm = CourseNotesViewModel(repository: notesRepo);
    await notesVm.initialize();

    final agendaVm = AgendaViewModel(repository: AgendaRepository());
    await agendaVm.initialize();

    final loginVm = LoginViewModel(
      session: effectiveSession,
      settingsRepository: settingsRepo,
      scheduleViewModel: scheduleVm,
      scoresViewModel: scoresVm,
      examsViewModel: examsVm,
      settingsViewModel: settingsVm,
      courseNotesViewModel: notesVm,
      agendaViewModel: agendaVm,
      systemIntegrationService: sysIntegration,
      jwcFactory: jwcFactory,
    );
    await loginVm.initialize();

    final controller = AppController._(
      diagnosticLog: log,
      session: effectiveSession,
      relayInvite: relayInvite,
      updateService: updateService,
      feedbackService: fbService,
      systemIntegrationService: sysIntegration,
      onboardingService: onboardingService,
      whatsNewService: whatsNew,
      enableAutoUpdateCheck: enableAutoUpdateCheck ?? loadAssets,
      settingsViewModel: settingsVm,
      scheduleViewModel: scheduleVm,
      scoresViewModel: scoresVm,
      examsViewModel: examsVm,
      courseNotesViewModel: notesVm,
      agendaViewModel: agendaVm,
      loginViewModel: loginVm,
    );
    final prefs = await SharedPreferences.getInstance();
    controller._appliedBgVersion =
        prefs.getInt(BackgroundSyncService.dataVersionKey) ?? 0;
    unawaited(controller.syncNativeWidgetsAndReminders());
    return controller;
  }

  void dispose() {
    _disposed = true;
    _nativeSyncDebounce?.cancel();
    scheduleViewModel.removeListener(_scheduleNativeSync);
    examsViewModel.removeListener(_scheduleNativeSync);
    settingsViewModel.removeListener(_scheduleNativeSync);
    courseNotesViewModel.removeListener(_scheduleNativeSync);
    agendaViewModel.removeListener(_scheduleNativeSync);
    systemIntegrationService.removeListener(_scheduleNativeSync);
    session.dispose();
    relayInvite?.dispose();
    updateService.dispose();
    feedbackService.dispose();
    systemIntegrationService.dispose();
    onboardingService.dispose();
    whatsNewService.dispose();
    settingsViewModel.dispose();
    scheduleViewModel.dispose();
    scoresViewModel.dispose();
    examsViewModel.dispose();
    courseNotesViewModel.dispose();
    agendaViewModel.dispose();
    loginViewModel.dispose();
  }
}

class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final AppController controller;

  static AppController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree');
    return scope!.controller;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      controller != oldWidget.controller;
}
