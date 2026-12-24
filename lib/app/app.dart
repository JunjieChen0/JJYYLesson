import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/course_color_sets.dart';
import '../l10n/l10n.dart';
import '../services/relay_client.dart';
import '../views/invite_page.dart';
import '../views/login_page.dart';
import '../views/root_page.dart';
import '../views/web_import_page.dart';
import '../widgets/app_background.dart';
import '../widgets/liquid_glass.dart';
import 'app_scope.dart';

const bool _kLocalUiDebugBypassGate = bool.fromEnvironment(
  'LOCAL_UI_DEBUG',
  defaultValue: false,
);

class NjustScheduleApp extends StatelessWidget {
  const NjustScheduleApp({
    super.key,
    required this.controller,
    this.webImport = isImportOnlyWeb,
  });

  final AppController controller;

  /// Browsers cannot sign in to JWC: start from an imported timetable instead.
  final bool webImport;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: controller,
      child: ListenableBuilder(
        listenable: Listenable.merge([
          controller.settingsViewModel,
          controller.loginViewModel,
          if (webImport) controller.scheduleViewModel,
          ?controller.relayInvite,
        ]),
        builder: (context, _) {
          final settings = controller.settingsViewModel.settings;
          final colorSet = CourseColorSets.byId(settings.colorSetId);
          final isAuthenticated = controller.loginViewModel.isAuthenticated;
          final invite = controller.relayInvite;

          return MaterialApp(
            onGenerateTitle: (context) => context.l10n.appTitle,
            builder: (context, child) {
              appL10n = context.l10n;
              // Phones keep a field focused on outside taps by default, so the
              // keyboard would return whenever a dialog or page closes.
              return Actions(
                actions: {
                  EditableTextTapOutsideIntent:
                      CallbackAction<EditableTextTapOutsideIntent>(
                    onInvoke: (intent) {
                      intent.focusNode.unfocus();
                      return null;
                    },
                  ),
                },
                child: AppBackground(
                  path: settings.backgroundImagePath,
                  opacity: settings.backgroundOpacity,
                  liquidGlass: settings.liquidGlass,
                  child: child ?? const SizedBox.shrink(),
                ),
              );
            },
            debugShowCheckedModeBanner: false,
            navigatorObservers: [controller.routeObserver],
            themeMode: settings.themeMode,
            scrollBehavior: settings.liquidGlass
                ? const LiquidGlassScrollBehavior()
                : null,
            locale: settings.language.locale,
            localeResolutionCallback: (deviceLocale, _) =>
                resolveSystemLocale(deviceLocale),
            supportedLocales: const [
              Locale('zh', 'CN'),
              Locale('en', 'US'),
            ],
            localizationsDelegates: const [
              AppLocalizations.delegate,
              // material_ui's plural list also registers the matching widgets and
              // Cupertino delegates (mixing in flutter_localizations' leaves zh_CN
              // without a CupertinoLocalizations).
              ...GlobalMaterialLocalizations.delegates,
            ],
            theme: _buildTheme(
              colorSet.seedColor,
              Brightness.light,
              settings.liquidGlass,
            ),
            darkTheme: _buildTheme(
              colorSet.seedColor,
              Brightness.dark,
              settings.liquidGlass,
            ),
            home: invite != null && invite.value == null
                ? InvitePage(invite: invite)
                : (isAuthenticated ||
                    (kDebugMode && _kLocalUiDebugBypassGate) ||
                    (webImport &&
                        controller
                            .scheduleViewModel.schedule.courses.isNotEmpty))
                ? const RootPage()
                : webImport
                    ? const WebImportPage()
                    : const LoginPage(isGate: true),
          );
        },
      ),
    );
  }

  static ThemeData _buildTheme(
    Color seedColor,
    Brightness brightness,
    bool liquidGlass,
  ) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );
    if (!liquidGlass) {
      return ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        fontFamilyFallback: webFontFallback,
      );
    }
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamilyFallback: webFontFallback,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        // A transparent bar counts as dark, which would turn the clock and
        // battery white on the light theme.
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarBrightness: brightness,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          systemStatusBarContrastEnforced: false,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface.withValues(alpha: isDark ? 0.50 : 0.66),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: Colors.white.withValues(alpha: isDark ? 0.16 : 0.72),
            width: 1.0,
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: isDark
            ? const Color(0xFF2C2C2E).withValues(alpha: 0.92)
            : Colors.white.withValues(alpha: 0.90),
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: Colors.white.withValues(alpha: isDark ? 0.12 : 0.85),
            width: 1.0,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark
            ? const Color(0xFF1C1C1E).withValues(alpha: 0.92)
            : Colors.white.withValues(alpha: 0.92),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: Colors.white.withValues(alpha: isDark ? 0.12 : 0.88),
            width: 1.0,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark
            ? const Color(0xFF1C1C1E).withValues(alpha: 0.92)
            : Colors.white.withValues(alpha: 0.92),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          side: BorderSide(
            color: Colors.white.withValues(alpha: isDark ? 0.12 : 0.88),
            width: 1.0,
          ),
        ),
      ),
    );
  }
}
