import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../widgets/floating_nav_bar.dart';
import 'backup_page.dart';
import 'exams_page.dart';
import 'schedule_page.dart';
import 'scores_page.dart';
import 'settings_page.dart';

class RootPage extends StatefulWidget {
  const RootPage({super.key});

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  int _selectedIndex = 0;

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
      icon: Icons.sync_outlined,
      selectedIcon: Icons.sync_rounded,
      label: '同步',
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
        final floating = controller.settingsViewModel.settings.floatingNavBar;
        return Scaffold(
          extendBody: floating,
          body: IndexedStack(
            index: _selectedIndex,
            children: const [
              SchedulePage(),
              ScoresPage(),
              ExamsPage(),
              BackupPage(),
              SettingsPage(),
            ],
          ),
          bottomNavigationBar: FloatingNavBar(
            selectedIndex: _selectedIndex,
            destinations: _destinations,
            floating: floating,
            onSelect: (idx) => setState(() => _selectedIndex = idx),
          ),
        );
      },
    );
  }
}
