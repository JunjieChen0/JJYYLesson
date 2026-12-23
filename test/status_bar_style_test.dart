import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/services/onboarding_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final liquidGlass in [true, false]) {
    testWidgets('status bar text contrasts with the page, glass=$liquidGlass', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        OnboardingService.keyOnboardingCompleted: true,
      });
      final controller = await AppController.create(
        loadAssets: false,
        enableOnboardingGate: false,
        enableAutoUpdateCheck: false,
      );
      addTearDown(controller.dispose);
      controller.loginViewModel.setAuthenticatedForTest(true);
      final settingsVm = controller.settingsViewModel;
      await tester.pumpWidget(NjustScheduleApp(controller: controller));

      for (final (mode, icons) in [
        (ThemeMode.light, Brightness.dark),
        (ThemeMode.dark, Brightness.light),
      ]) {
        await settingsVm.update(
          settingsVm.settings.copyWith(
            themeMode: mode,
            liquidGlass: liquidGlass,
          ),
        );
        await tester.pumpAndSettle();
        expect(SystemChrome.latestStyle?.statusBarIconBrightness, icons,
            reason: '$mode');
      }
    });
  }
}
