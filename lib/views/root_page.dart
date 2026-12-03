import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../models/app_settings.dart';
import '../viewmodels/schedule_view_model.dart';
import '../widgets/floating_nav_bar.dart';
import '../widgets/interactive_feature_tour.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/swipe_tab_pager.dart';
import '../widgets/update_dialog.dart';
import '../widgets/whats_new_dialog.dart';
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
  bool _checkedUpdate = false;
  bool _tourActive = false;
  bool _coveredByChildRoute = false;
  int _childRouteReturnTick = 0;
  Timer? _childReturnTimer;
  AppController? _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _childReturnTimer?.cancel();
    _pagePosition.dispose();
    _controller?.onboardingService.removeListener(_onOnboardingChanged);
    _controller?.routeObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_controller?.reloadFromDiskAfterBackgroundSync());
      _checkPendingLaunchRoute();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = AppScope.of(context);
    if (_controller != controller) {
      _controller?.onboardingService.removeListener(_onOnboardingChanged);
      _controller = controller;
      controller.onboardingService.addListener(_onOnboardingChanged);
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
    await _consumeTourIfPending();
    if (!mounted || _tourActive) return;
    if (!controller.loginViewModel.isDemoMode) {
      final note = await controller.whatsNewService.consumePendingNote();
      if (mounted && note != null) {
        await WhatsNewDialog.show(context, entry: note);
      }
    }
    if (!mounted || _tourActive) return;
    if (controller.enableAutoUpdateCheck &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android) {
      await _checkPendingLaunchRoute();
      await _autoCheckUpdate(controller);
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
    });
  }

  void _onOnboardingChanged() {
    _consumeTourIfPending();
  }

  Future<void> _consumeTourIfPending() async {
    if (!mounted) return;
    final controller = _controller ?? AppScope.of(context);
    if (!controller.onboardingService.pendingInteractiveTour) return;
    final started =
        await controller.onboardingService.consumeInteractiveTourRequest();
    if (!mounted || !started) return;
    setState(() {
      _selectedIndex = 0;
      _coveredByChildRoute = false;
      _tourActive = true;
    });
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
        setState(() => _selectedIndex = 2);
        break;
      case 'schedule_week':
        controller.scheduleViewModel.setViewMode(ScheduleViewMode.week);
        setState(() => _selectedIndex = 0);
        break;
      case 'schedule_day':
      case '/schedule':
        controller.scheduleViewModel.setViewMode(ScheduleViewMode.day);
        setState(() => _selectedIndex = 0);
        break;
      case 'library':
      case '/library':
        setState(() => _selectedIndex = 3);
        Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const LibraryPage()),
        );
        break;
      case 'login':
      case '/login':
        Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const LoginPage()),
        );
        break;
    }
  }

  Future<void> _autoCheckUpdate(AppController controller) async {
    try {
      if (_tourActive) return;
      final shouldCheck = await controller.updateService.shouldAutoCheckNow();
      if (!shouldCheck || !mounted || _tourActive) return;
      final result = await controller.updateService.checkForUpdate(force: false);
      if (!mounted || !result.hasUpdate || _tourActive) return;
      await UpdateDialog.show(
        context,
        result: result,
        service: controller.updateService,
        allowIgnore: true,
      );
    } catch (_) {}
  }

  static const List<NavDestinationItem> _destinations = [
    NavDestinationItem(
      icon: Icons.calendar_view_week_outlined,
      selectedIcon: Icons.calendar_view_week_rounded,
      label: '课表',
    ),
    NavDestinationItem(
      icon: Icons.analytics_outlined,
      selectedIcon: Icons.analytics_rounded,
      label: '成绩',
    ),
    NavDestinationItem(
      icon: Icons.event_note_outlined,
      selectedIcon: Icons.event_note_rounded,
      label: '考试',
    ),
    NavDestinationItem(
      icon: Icons.widgets_outlined,
      selectedIcon: Icons.widgets_rounded,
      label: '功能',
    ),
    NavDestinationItem(
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
      label: '设置',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final anchors = controller.tourAnchors;
    return ListenableBuilder(
      listenable: controller.settingsViewModel,
      builder: (context, _) {
        final settings = controller.settingsViewModel.settings;
        const floating = AppSettings.fixedFloatingNavBar;
        final liquidGlass = settings.liquidGlass;
        return Stack(
          fit: StackFit.expand,
          children: [
            if (liquidGlass) const LiquidGlassBackdrop(),
            Scaffold(
              backgroundColor: liquidGlass ? Colors.transparent : null,
              extendBody: floating,
              body: SwipeTabPager(
                index: _selectedIndex,
                onIndexChanged: (idx) => setState(() => _selectedIndex = idx),
                // 课表页横滑用于切换周/日，需长按后左右拖动才切换页面
                longPressOnlyIndexes: const {0},
                trackingPosition: _pagePosition,
                children: const [
                  SchedulePage(),
                  ScoresPage(),
                  ExamsPage(),
                  FeaturesPage(),
                  SettingsPage(),
                ],
              ),
              bottomNavigationBar: FloatingNavBar(
                selectedIndex: _selectedIndex,
                destinations: _destinations,
                itemKeys: [
                  null,
                  anchors.navScoresTabKey,
                  anchors.navExamsTabKey,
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
                },
              ),
          ],
        );
      },
    );
  }
}
