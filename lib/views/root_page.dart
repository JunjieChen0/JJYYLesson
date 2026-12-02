import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../models/app_settings.dart';
import '../viewmodels/schedule_view_model.dart';
import '../widgets/floating_nav_bar.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/update_dialog.dart';
import 'exams_page.dart';
import 'features_page.dart';
import 'schedule_page.dart';
import 'scores_page.dart';
import 'settings_page.dart';

class RootPage extends StatefulWidget {
  const RootPage({super.key});

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  bool _checkedUpdate = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPendingLaunchRoute();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_checkedUpdate) return;
    _checkedUpdate = true;
    final controller = AppScope.of(context);
    if (!controller.enableAutoUpdateCheck ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _autoCheckUpdate(controller);
      _checkPendingLaunchRoute();
    });
  }

  Future<void> _checkPendingLaunchRoute() async {
    if (!mounted) return;
    final controller = AppScope.of(context);
    final route = await controller.systemIntegrationService.consumeLaunchRoute();
    if (!mounted || route == null) return;
    switch (route) {
      case 'exams':
        setState(() => _selectedIndex = 2);
        break;
      case 'schedule_week':
        controller.scheduleViewModel.setViewMode(ScheduleViewMode.week);
        setState(() => _selectedIndex = 0);
        break;
      case 'schedule_day':
        controller.scheduleViewModel.setViewMode(ScheduleViewMode.day);
        setState(() => _selectedIndex = 0);
        break;
    }
  }

  Future<void> _autoCheckUpdate(AppController controller) async {
    try {
      final shouldCheck = await controller.updateService.shouldAutoCheckNow();
      if (!shouldCheck || !mounted) return;
      final result = await controller.updateService.checkForUpdate(force: false);
      if (!mounted || !result.hasUpdate) return;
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
              body: IndexedStack(
                index: _selectedIndex,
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
                floating: floating,
                liquidGlass: liquidGlass,
                onSelect: (idx) => setState(() => _selectedIndex = idx),
              ),
            ),
          ],
        );
      },
    );
  }
}
