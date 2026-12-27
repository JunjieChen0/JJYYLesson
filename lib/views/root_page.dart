import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../data/schedule_time_format.dart';
import '../l10n/l10n.dart';
import '../models/app_settings.dart';
import '../utils/live_clock.dart';
import '../services/agenda_reminders.dart';
import '../services/dorm_power_alert.dart';
import '../utils/wide_layout.dart';
import '../viewmodels/schedule_view_model.dart';
import '../widgets/academic_updates_dialog.dart';
import '../widgets/app_about_dialog.dart';
import '../widgets/floating_nav_bar.dart';
import '../widgets/interactive_feature_tour.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/swipe_tab_pager.dart';
import '../widgets/update_dialog.dart';
import '../widgets/whats_new_dialog.dart';
import 'agenda_page.dart';
import 'backup_page.dart';
import 'dorm_power_page.dart';
import 'exams_page.dart';
import 'features_page.dart';
import 'library_page.dart';
import 'login_page.dart';
import 'schedule_page.dart';
import 'scores_page.dart';
import 'settings_page.dart';

class RootPage extends StatefulWidget {
  const RootPage({super.key});

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage>
    with WidgetsBindingObserver, RouteAware {
  int _selectedIndex = 0;

  /// 页面滑动中的小数页码，供底栏指示器跟手移动；空闲时为 null。
  final ValueNotifier<double?> _pagePosition = ValueNotifier<double?>(null);

  /// The part of the grades tab on show.
  final ValueNotifier<int> _scoresTab = ValueNotifier<int>(0);
  bool _checkedUpdate = false;
  bool _tourActive = false;
  bool _coveredByChildRoute = false;
  int _childRouteReturnTick = 0;
  Timer? _childReturnTimer;
  AppController? _controller;
  DateTime _today = ScheduleTimeFormat.todayBeijing();

  /// 启动提示（更新说明、更新检查）是否已走完；之前不弹新成绩/新考试提醒。
  bool _startupPromptsDone = false;

  /// 当前是否有本页发起的弹窗，避免多个提醒叠在一起。
  bool _promptOpen = false;
  bool _firstRunAboutOpen = false;
  bool _updateCheckRunning = false;
  bool _watchingScreenshots = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    liveClock.addListener(_onClockTick);
  }

  /// 跨过零点后，正在看今天（或本周）的课表自动换到新的一天。
  void _onClockTick() {
    final controller = _controller;
    final today = ScheduleTimeFormat.todayBeijing();
    if (controller == null || today == _today) return;
    final previous = _today;
    _today = today;
    final settings = controller.settingsViewModel.settings;
    controller.scheduleViewModel.followDayChange(
      previousToday: previous,
      today: today,
      overrideStart: settings.semesterStartDate,
      totalWeeks: settings.totalWeeks,
    );
  }

  @override
  void dispose() {
    _childReturnTimer?.cancel();
    _pagePosition.dispose();
    _scoresTab.dispose();
    _controller?.onboardingService.removeListener(_onOnboardingChanged);
    _controller?.loginViewModel.removeListener(_onLoginChanged);
    _controller?.routeObserver.unsubscribe(this);
    _watchScreenshots(false);
    WidgetsBinding.instance.removeObserver(this);
    liveClock.removeListener(_onClockTick);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_onResumed());
      _checkPendingLaunchRoute();
    }
  }

  /// 回到前台：载入后台同步结果，静默刷新成绩/考试并提醒，再按间隔检查更新。
  Future<void> _onResumed() async {
    final controller = _controller;
    if (controller == null) return;
    await controller.reloadFromDiskAfterBackgroundSync();
    await controller.examsViewModel.pruneExpiredExams();
    if (!mounted || !_startupPromptsDone) return;
    await _refreshAcademicAndNotify(controller);
    if (!mounted || _tourActive) return;
    if (_canAutoCheckUpdate(controller)) await _autoCheckUpdate(controller);
  }

  bool _canAutoCheckUpdate(AppController controller) =>
      controller.enableAutoUpdateCheck &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;

  Future<void> _refreshAcademicAndNotify(AppController controller) async {
    await controller.loginViewModel.autoRefreshScoresAndExams();
    await _maybeShowAcademicUpdates();
  }

  void _onLoginChanged() {
    if (_promptOpen || !_startupPromptsDone) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_maybeShowAcademicUpdates());
    });
  }

  /// 有未读的新成绩/新考试时弹窗提醒；引导中、子页面覆盖或已有弹窗时暂缓。
  Future<void> _maybeShowAcademicUpdates() async {
    final controller = _controller;
    if (!mounted ||
        controller == null ||
        !_startupPromptsDone ||
        _tourActive ||
        _coveredByChildRoute ||
        _promptOpen) {
      return;
    }
    final loginVm = controller.loginViewModel;
    final pending = loginVm.unacknowledgedDiff;
    if (pending == null ||
        !(pending.hasScoreChanges || pending.hasExamChanges)) {
      return;
    }
    _promptOpen = true;
    AcademicUpdatesAction action = AcademicUpdatesAction.dismiss;
    try {
      // 先标记已读，避免弹窗期间状态变化再次触发。
      await loginVm.acknowledgeDiffAlerts();
      if (!mounted) return;
      action = await AcademicUpdatesDialog.show(context, pending);
    } finally {
      _promptOpen = false;
    }
    if (!mounted) return;
    switch (action) {
      case AcademicUpdatesAction.viewScores:
        setState(() => _selectedIndex = 1);
      case AcademicUpdatesAction.viewExams:
        _openExams();
      case AcademicUpdatesAction.dismiss:
        break;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = AppScope.of(context);
    if (_controller != controller) {
      _controller?.onboardingService.removeListener(_onOnboardingChanged);
      _controller?.loginViewModel.removeListener(_onLoginChanged);
      _controller = controller;
      controller.onboardingService.addListener(_onOnboardingChanged);
      controller.loginViewModel.addListener(_onLoginChanged);
    }

    final route = ModalRoute.of(context);
    if (route != null) {
      controller.routeObserver.unsubscribe(this);
      controller.routeObserver.subscribe(this, route);
    }

    if (!_checkedUpdate) {
      _checkedUpdate = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_runStartupPrompts(controller));
      });
    }
  }

  Future<void> _runStartupPrompts(AppController controller) async {
    try {
      await _consumeTourIfPending();
      if (!mounted || _tourActive) return;
      if (!controller.loginViewModel.isDemoMode) {
        final note = await controller.whatsNewService.consumePendingNote();
        if (mounted && note != null) {
          _promptOpen = true;
          try {
            await WhatsNewDialog.show(context, entry: note);
          } finally {
            _promptOpen = false;
          }
        }
      }
      if (!mounted || _tourActive) return;
      await _maybePromptExactAlarm(controller);
      if (!mounted || _tourActive) return;
      if (_canAutoCheckUpdate(controller)) {
        await _checkPendingLaunchRoute();
        await _autoCheckUpdate(controller);
      }
    } finally {
      _startupPromptsDone = true;
    }
    if (!mounted || _tourActive) return;
    await _refreshAcademicAndNotify(controller);
  }

  /// 开了提醒却没有精确闹钟权限时，提醒一次可能不准时。
  Future<void> _maybePromptExactAlarm(AppController controller) async {
    final service = controller.systemIntegrationService;
    if (!await service.consumeExactAlarmPrompt() || !mounted) return;
    _promptOpen = true;
    try {
      final open = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(context.l10n.exactAlarmPromptTitle),
          content: Text(context.l10n.exactAlarmPromptBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.exactAlarmPromptLater),
            ),
            FilledButton(
              key: const ValueKey('exact_alarm_prompt_open_btn'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.remind41),
            ),
          ],
        ),
      );
      if (open == true) await service.openExactAlarmSettings();
    } finally {
      _promptOpen = false;
    }
  }

  @override
  void didPushNext() {
    _childReturnTimer?.cancel();
    if (mounted && !_coveredByChildRoute) {
      setState(() => _coveredByChildRoute = true);
    }
  }

  @override
  void didPopNext() {
    _childReturnTimer?.cancel();
    _childReturnTimer = Timer(const Duration(milliseconds: 160), () {
      if (!mounted) return;
      setState(() {
        _coveredByChildRoute = false;
        _childRouteReturnTick++;
      });
      // 子页面（如登录页手动同步）期间发现的新成绩/新考试，返回后再提醒。
      unawaited(_maybeShowAcademicUpdates());
    });
  }

  void _onOnboardingChanged() {
    _consumeTourIfPending();
  }

  Future<void> _consumeTourIfPending() async {
    if (!mounted) return;
    final controller = _controller ?? AppScope.of(context);
    if (!controller.onboardingService.pendingInteractiveTour) return;
    // Fresh install: introduce the app (About) before the feature tour.
    // Manual replays from Settings skip straight to the tour.
    if (controller.onboardingService.pendingFirstRunTour) {
      // Listener callbacks may re-enter while About is open; let the first
      // call finish the About → tour sequence.
      if (_firstRunAboutOpen) return;
      _firstRunAboutOpen = true;
      _promptOpen = true;
      try {
        await AppAboutDialog.show(context);
      } finally {
        _promptOpen = false;
        _firstRunAboutOpen = false;
      }
      if (!mounted) return;
    }
    final started =
        await controller.onboardingService.consumeInteractiveTourRequest();
    if (!mounted || !started) return;
    setState(() {
      _selectedIndex = 0;
      _coveredByChildRoute = false;
      _tourActive = true;
    });
  }

  /// Back from the exams leads to the tools page, which holds their card.
  void _openExams() {
    setState(() => _selectedIndex = 2);
    ExamsPage.open(context);
  }

  Future<void> _checkPendingLaunchRoute() async {
    if (!mounted) return;
    final controller = AppScope.of(context);
    final route = await controller.systemIntegrationService.consumeLaunchRoute();
    if (!mounted || route == null) return;
    switch (route) {
      case 'scores':
      case '/scores':
        setState(() => _selectedIndex = 1);
        break;
      case 'exams':
      case '/exams':
        _openExams();
        break;
      case 'schedule_week':
      case '/schedule':
        controller.scheduleViewModel.setViewMode(ScheduleViewMode.week);
        setState(() => _selectedIndex = 0);
        break;
      case 'schedule_day':
        controller.scheduleViewModel.setViewMode(ScheduleViewMode.day);
        setState(() => _selectedIndex = 0);
        break;
      case 'library':
      case '/library':
        setState(() => _selectedIndex = 2);
        Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const LibraryPage()),
        );
        break;
      case AgendaReminders.launchRoute:
        await AgendaPage.open(context);
        break;
      case DormPowerAlert.launchRoute:
        setState(() => _selectedIndex = 2);
        await Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const DormPowerPage()),
        );
        break;
      case 'backup_file':
        _promptOpen = true;
        try {
          await BackupPage.restoreIncoming(context, controller);
        } finally {
          _promptOpen = false;
        }
        break;
      case 'login':
      case '/login':
        Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const LoginPage(isGate: false)),
        );
        break;
    }
  }

  /// The grades tab shows grades and the settings tab the student ID.
  bool _showsPersonalData(AppController controller) =>
      (_selectedIndex == 1 || _selectedIndex == 3) &&
      !_coveredByChildRoute &&
      !controller.loginViewModel.isDemoMode;

  void _watchScreenshots(bool watch) {
    if (watch == _watchingScreenshots) return;
    _watchingScreenshots = watch;
    unawaited(
      _controller?.systemIntegrationService
          .watchScreenshots(watch ? _onScreenshot : null),
    );
  }

  void _onScreenshot() {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.screenshotHint)));
  }

  Future<void> _autoCheckUpdate(AppController controller) async {
    if (_updateCheckRunning) return;
    _updateCheckRunning = true;
    try {
      if (_tourActive) return;
      final shouldCheck = await controller.updateService.shouldAutoCheckNow();
      if (!shouldCheck || !mounted || _tourActive) return;
      final result = await controller.updateService.checkForUpdate(force: false);
      if (!mounted || !result.hasUpdate || _tourActive || _promptOpen) return;
      _promptOpen = true;
      try {
        await UpdateDialog.show(
          context,
          result: result,
          service: controller.updateService,
          allowIgnore: true,
        );
      } finally {
        _promptOpen = false;
      }
    } catch (_) {
    } finally {
      _updateCheckRunning = false;
    }
  }

  static List<NavDestinationItem> _destinations(AppLocalizations l10n) => [
        NavDestinationItem(
          icon: Icons.calendar_view_week_outlined,
          selectedIcon: Icons.calendar_view_week_rounded,
          label: l10n.navSchedule,
        ),
        NavDestinationItem(
          icon: Icons.analytics_outlined,
          selectedIcon: Icons.analytics_rounded,
          label: l10n.navScores,
        ),
        NavDestinationItem(
          icon: Icons.widgets_outlined,
          selectedIcon: Icons.widgets_rounded,
          label: l10n.navFeatures,
        ),
        NavDestinationItem(
          icon: Icons.settings_outlined,
          selectedIcon: Icons.settings_rounded,
          label: l10n.navSettings,
        ),
      ];

  Widget _navigationRail(BuildContext context) {
    final anchors = AppScope.of(context).tourAnchors;
    final keys = [
      null,
      anchors.navScoresTabKey,
      anchors.navFeaturesTabKey,
      anchors.navSettingsTabKey,
    ];
    return NavigationRail(
      backgroundColor: Colors.transparent,
      labelType: NavigationRailLabelType.all,
      groupAlignment: 0,
      selectedIndex: _selectedIndex,
      onDestinationSelected: (index) => setState(() => _selectedIndex = index),
      destinations: [
        for (final (i, item) in _destinations(context.l10n).indexed)
          NavigationRailDestination(
            // Only one of the two is there at a time.
            icon: KeyedSubtree(key: keys[i], child: Icon(item.icon)),
            selectedIcon:
                KeyedSubtree(key: keys[i], child: Icon(item.selectedIcon)),
            label: Text(item.label),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final anchors = controller.tourAnchors;
    _watchScreenshots(_showsPersonalData(controller));
    return ListenableBuilder(
      listenable: controller.settingsViewModel,
      builder: (context, _) {
        final settings = controller.settingsViewModel.settings;
        const floating = AppSettings.fixedFloatingNavBar;
        final liquidGlass = settings.liquidGlass;
        final wide = isWideLayout(context);
        return Stack(
          fit: StackFit.expand,
          children: [
            if (liquidGlass) const LiquidGlassBackdrop(),
            Scaffold(
              backgroundColor: liquidGlass ? Colors.transparent : null,
              extendBody: floating,
              body: Row(
                children: [
                  // Always there, so that turning a tablet keeps the pages.
                  if (wide)
                    _navigationRail(context)
                  else
                    const SizedBox.shrink(),
                  // Lifts tab pages' FABs above the floating bar.
                  Expanded(child: FloatingNavBodyInsets(
                child: SwipeTabPager(
                  index: _selectedIndex,
                  onIndexChanged: (idx) =>
                      setState(() => _selectedIndex = idx),
                  // 课表页横滑用于切换周/日，需长按后左右拖动才切换页面
                  longPressOnlyIndexes: const {0},
                  trackingPosition: _pagePosition,
                  children: [
                    const SchedulePage(),
                    ScoresPage(tab: _scoresTab),
                    FeaturesPage(
                      onOpenSettings: () => setState(() => _selectedIndex = 3),
                      onOpenScores: (tab) {
                        _scoresTab.value = tab;
                        setState(() => _selectedIndex = 1);
                      },
                    ),
                    const SettingsPage(),
                  ],
                ),
              )),
                ],
              ),
              bottomNavigationBar: wide ? null : FloatingNavBar(
                selectedIndex: _selectedIndex,
                destinations: _destinations(context.l10n),
                itemKeys: [
                  null,
                  anchors.navScoresTabKey,
                  anchors.navFeaturesTabKey,
                  anchors.navSettingsTabKey,
                ],
                floating: floating,
                liquidGlass: liquidGlass,
                trackingPosition: _pagePosition,
                onSelect: (idx) => setState(() => _selectedIndex = idx),
              ),
            ),
            if (_tourActive)
              InteractiveFeatureTourOverlay(
                anchors: anchors,
                currentTabIndex: _selectedIndex,
                isCoveredByChildRoute: _coveredByChildRoute,
                childRouteReturnTick: _childRouteReturnTick,
                onSelectTab: (idx) => setState(() => _selectedIndex = idx),
                onFinish: () {
                  if (!mounted) return;
                  setState(() => _tourActive = false);
                  unawaited(
                    _checkPendingLaunchRoute().then((_) async {
                      if (mounted) await _refreshAcademicAndNotify(controller);
                    }),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}
