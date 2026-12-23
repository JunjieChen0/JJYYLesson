import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/services/onboarding_service.dart';
import 'package:njust_schedule/views/donate_page.dart';
import 'package:njust_schedule/widgets/app_about_dialog.dart';
import 'package:njust_schedule/widgets/donate_action_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('every page with a title bar has the heart', () {
    final missing = [
      for (final file in Directory('lib/views').listSync().whereType<File>())
        if (!file.path.endsWith('donate_page.dart'))
          if (file.readAsStringSync() case final source
              when RegExp(r'\bAppBar\(').hasMatch(source) &&
                  !source.contains('DonateActionButton('))
            file.path,
    ];
    expect(missing, isEmpty);
  });

  testWidgets('the heart opens the tip page from login and every tab', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      OnboardingService.keyOnboardingCompleted: true,
    });
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = await AppController.create(
      loadAssets: false,
      enableOnboardingGate: false,
      enableAutoUpdateCheck: false,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    await tester.pumpAndSettle();

    Future<void> openAndReturn() async {
      final heart = find.byType(DonateActionButton).hitTestable();
      final about = find.byType(AppAboutActionButton).hitTestable();
      // About always stays at the far right, with the heart beside it.
      expect(tester.getRect(heart).right,
          lessThanOrEqualTo(tester.getRect(about).left));
      expect(tester.getRect(about).right, greaterThan(340));
      await tester.tap(heart);
      await tester.pumpAndSettle();
      expect(find.byType(DonatePage), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(DonatePage), findsNothing);
      expect(tester.takeException(), isNull);
    }

    await openAndReturn();
    controller.loginViewModel.setAuthenticatedForTest(true);
    await tester.pumpAndSettle();
    for (final tab in ['课表', '成绩', '考试', '功能', '设置']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      await openAndReturn();
    }
  });
}
