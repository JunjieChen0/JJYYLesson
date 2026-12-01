import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../data/course_color_sets.dart';
import '../views/login_page.dart';
import '../views/root_page.dart';
import 'app_scope.dart';

const bool _kLocalUiDebugBypassGate = bool.fromEnvironment(
  'LOCAL_UI_DEBUG',
  defaultValue: false,
);

class NjustScheduleApp extends StatelessWidget {
  const NjustScheduleApp({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: controller,
      child: ListenableBuilder(
        listenable: Listenable.merge([
          controller.settingsViewModel,
          controller.loginViewModel,
        ]),
        builder: (context, _) {
          final settings = controller.settingsViewModel.settings;
          final colorSet = CourseColorSets.byId(settings.colorSetId);
          final isAuthenticated = controller.loginViewModel.isAuthenticated;

          return MaterialApp(
            title: 'JJYY课表',
            debugShowCheckedModeBanner: false,
            themeMode: settings.themeMode,
            locale: const Locale('zh', 'CN'),
            supportedLocales: const [
              Locale('zh', 'CN'),
              Locale('en', 'US'),
            ],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: ThemeData(
              useMaterial3: true,
              colorSchemeSeed: colorSet.seedColor,
              brightness: Brightness.light,
            ),
            darkTheme: ThemeData(
              useMaterial3: true,
              colorSchemeSeed: colorSet.seedColor,
              brightness: Brightness.dark,
            ),
            home: (isAuthenticated || (kDebugMode && _kLocalUiDebugBypassGate))
                ? const RootPage()
                : const LoginPage(isGate: true),
          );
        },
      ),
    );
  }
}
