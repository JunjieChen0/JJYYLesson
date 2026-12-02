import 'package:flutter/widgets.dart';

import '../models/course_category_catalog.dart';
import '../repositories/exams_repository.dart';
import '../repositories/schedule_repository.dart';
import '../repositories/scores_repository.dart';
import '../repositories/settings_repository.dart';
import '../services/app_update_service.dart';
import '../services/course_category_service.dart';
import '../services/diagnostic_log.dart';
import '../services/feedback_service.dart';
import '../services/njust_session.dart';
import '../viewmodels/exams_view_model.dart';
import '../viewmodels/login_view_model.dart';
import '../viewmodels/schedule_view_model.dart';
import '../viewmodels/scores_view_model.dart';
import '../viewmodels/settings_view_model.dart';

/// Dependency container holding initialized repositories, services, and ViewModels.
class AppController {
  AppController._({
    required this.diagnosticLog,
    required this.session,
    required this.updateService,
    required this.feedbackService,
    required this.enableAutoUpdateCheck,
    required this.settingsViewModel,
    required this.scheduleViewModel,
    required this.scoresViewModel,
    required this.examsViewModel,
    required this.loginViewModel,
  });

  final DiagnosticLog diagnosticLog;
  final NjustSession session;
  final AppUpdateService updateService;
  final FeedbackService feedbackService;
  final bool enableAutoUpdateCheck;
  final SettingsViewModel settingsViewModel;
  final ScheduleViewModel scheduleViewModel;
  final ScoresViewModel scoresViewModel;
  final ExamsViewModel examsViewModel;
  final LoginViewModel loginViewModel;

  static Future<AppController> create({
    bool loadAssets = true,
    bool? enableAutoUpdateCheck,
    FeedbackService? feedbackService,
  }) async {
    final log = DiagnosticLog();
    final session = NjustSession(log: log);
    final updateService = AppUpdateService();
    final fbService = feedbackService ?? FeedbackService();
    final settingsRepo = SettingsRepository();
    final scheduleRepo = ScheduleRepository();
    final scoresRepo = ScoresRepository();
    final examsRepo = ExamsRepository();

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

    final loginVm = LoginViewModel(
      session: session,
      settingsRepository: settingsRepo,
      scheduleViewModel: scheduleVm,
      scoresViewModel: scoresVm,
      examsViewModel: examsVm,
      settingsViewModel: settingsVm,
    );
    await loginVm.initialize();

    return AppController._(
      diagnosticLog: log,
      session: session,
      updateService: updateService,
      feedbackService: fbService,
      enableAutoUpdateCheck: enableAutoUpdateCheck ?? loadAssets,
      settingsViewModel: settingsVm,
      scheduleViewModel: scheduleVm,
      scoresViewModel: scoresVm,
      examsViewModel: examsVm,
      loginViewModel: loginVm,
    );
  }

  void dispose() {
    session.dispose();
    updateService.dispose();
    feedbackService.dispose();
    settingsViewModel.dispose();
    scheduleViewModel.dispose();
    scoresViewModel.dispose();
    examsViewModel.dispose();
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
