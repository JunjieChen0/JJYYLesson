import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/reminder_settings.dart';
import 'package:njust_schedule/services/onboarding_service.dart';
import 'package:njust_schedule/services/system_integration_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ReminderSettings> _loadWith(Map<String, Object> stored) async {
  SharedPreferences.setMockInitialValues({
    SystemIntegrationService.reminderSettingsKey: jsonEncode(stored),
  });
  final sys = SystemIntegrationService();
  await sys.initialize();
  return sys.reminderSettings;
}

void main() {
  group('background sync defaults', () {
    test('new installs default to a 1-hour interval', () {
      expect(const ReminderSettings().backgroundSyncIntervalHours, 1);
      expect(ReminderSettings.fromJson(const {}).backgroundSyncIntervalHours, 1);
    });

    test('enabled users still on the old 6h default move to 1h once',
        () async {
      final s = await _loadWith({
        'backgroundSyncEnabled': true,
        'backgroundSyncIntervalHours': 6,
      });
      expect(s.backgroundSyncIntervalHours, 1);
      expect(s.backgroundSyncEnabled, isTrue);
    });

    test('a custom interval is left alone', () async {
      final s = await _loadWith({
        'backgroundSyncEnabled': true,
        'backgroundSyncIntervalHours': 12,
      });
      expect(s.backgroundSyncIntervalHours, 12);
    });

    test('disabled users are not touched', () async {
      final s = await _loadWith({
        'backgroundSyncEnabled': false,
        'backgroundSyncIntervalHours': 6,
      });
      expect(s.backgroundSyncIntervalHours, 6);
      expect(s.backgroundSyncEnabled, isFalse);
    });

    test('migration runs only once, so choosing 6h later sticks', () async {
      SharedPreferences.setMockInitialValues({
        SystemIntegrationService.reminderSettingsKey: jsonEncode({
          'backgroundSyncEnabled': true,
          'backgroundSyncIntervalHours': 6,
        }),
      });
      final first = SystemIntegrationService();
      await first.initialize();
      await first.updateReminderSettings(
        first.reminderSettings.copyWith(backgroundSyncIntervalHours: 6),
      );

      final second = SystemIntegrationService();
      await second.initialize();
      expect(second.reminderSettings.backgroundSyncIntervalHours, 6);
    });
  });

  testWidgets('login page ticks background sync by default', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = await AppController.create(loadAssets: false);
    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    await tester.pumpAndSettle();

    final tile = tester.widget<CheckboxListTile>(
      find.widgetWithText(CheckboxListTile, '启用后台自动同步（Keystore 硬件加密）'),
    );
    expect(tile.value, isTrue);
  });

  testWidgets('first install shows About first, then starts the tour',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final controller = await AppController.create(
      loadAssets: false,
      enableOnboardingGate: true,
    );
    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    await tester.pumpAndSettle();

    controller.loginViewModel.setAuthenticatedForTest(true);
    await tester.pumpAndSettle();

    const tour = ValueKey('interactive_feature_tour_overlay');
    expect(find.byKey(const ValueKey('about_close_btn')), findsOneWidget);
    expect(find.byKey(tour), findsNothing);

    await tester.tap(find.byKey(const ValueKey('about_close_btn')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('about_close_btn')), findsNothing);
    expect(find.byKey(tour), findsOneWidget);
  });

  test('a replayed tour is not treated as a first run', () {
    final onboarding = OnboardingService()..requestInteractiveTourReplay();
    expect(onboarding.pendingInteractiveTour, isTrue);
    expect(onboarding.pendingFirstRunTour, isFalse);
  });
}
