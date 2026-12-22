import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/services/onboarding_service.dart';
import 'package:njust_schedule/widgets/app_about_dialog.dart';
import 'package:njust_schedule/widgets/app_brand_icon.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _verifyAndCloseAboutDialog(
  WidgetTester tester,
  ValueKey<String> buttonKey,
) async {
  await tester.tap(find.byKey(buttonKey));
  await tester.pumpAndSettle();

  expect(
    find.descendant(
      of: find.byType(AppAboutDialog),
      matching: find.byType(AppBrandIcon),
    ),
    findsOneWidget,
  );
  expect(find.text('陈俊杰'), findsOneWidget);
  expect(find.text('计算机科学与工程学院'), findsOneWidget);
  expect(find.text('junjie_chen@njust.edu.cn'), findsOneWidget);
  expect(find.text('https://cnb.cool/CJJJYY/JJYYLesson'), findsOneWidget);
  expect(find.text('https://github.com/JunjieChen0/JJYYLesson'), findsOneWidget);

  await tester.tap(find.byKey(const ValueKey('about_close_btn')));
  await tester.pumpAndSettle();
  expect(find.byKey(const ValueKey('about_close_btn')), findsNothing);

  await tester.tap(find.byKey(buttonKey));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('about_close_icon')));
  await tester.pumpAndSettle();
  expect(find.byType(AppAboutDialog), findsNothing);
}

void main() {
  testWidgets(
    'Every primary page shows top-right About button at 360px and opens full developer & repo dialog',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        OnboardingService.keyOnboardingCompleted: true,
      });
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final clipboardWrites = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          final args = call.arguments as Map<dynamic, dynamic>?;
          clipboardWrites.add((args?['text'] ?? '').toString());
        }
        return null;
      });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );

      final controller = await AppController.create(
        loadAssets: false,
        enableOnboardingGate: false,
        enableAutoUpdateCheck: false,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(NjustScheduleApp(controller: controller));
      await tester.pumpAndSettle();

      // 1. LoginPage top-right About button & brand icon.
      expect(find.byType(AppBrandIcon), findsOneWidget);
      await _verifyAndCloseAboutDialog(
        tester,
        const ValueKey('about_action_login'),
      );

      // Authenticate -> enters RootPage (5 primary tabs).
      controller.loginViewModel.setAuthenticatedForTest(true);
      await tester.pumpAndSettle();

      // 2. SchedulePage with maximum AppBar actions ('回到今天' visible).
      controller.scheduleViewModel.selectWeek(2);
      await tester.pumpAndSettle();
      await _verifyAndCloseAboutDialog(
        tester,
        const ValueKey('about_action_schedule'),
      );

      // 3. ScoresPage with maximum AppBar actions (simulationMode == true).
      await tester.tap(find.text('成绩'));
      await tester.pumpAndSettle();
      controller.scoresViewModel.toggleSimulationMode(true);
      await tester.pumpAndSettle();
      await _verifyAndCloseAboutDialog(
        tester,
        const ValueKey('about_action_scores'),
      );

      // Also stays visible on CET sub-tab.
      await tester.tap(find.text('四六级 / 考级'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('about_action_scores')), findsOneWidget);

      // 4. ExamsPage top-right About button.
      await tester.tap(find.text('考试'));
      await tester.pumpAndSettle();
      await _verifyAndCloseAboutDialog(
        tester,
        const ValueKey('about_action_exams'),
      );

      // 5. FeaturesPage top-right About button (next to 功能引导).
      await tester.tap(find.text('功能'));
      await tester.pumpAndSettle();
      await _verifyAndCloseAboutDialog(
        tester,
        const ValueKey('about_action_features'),
      );

      // 6. SettingsPage top-right About button + copy actions.
      await tester.tap(find.text('设置'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('about_action_settings')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('about_copy_email_btn')));
      await tester.tap(find.byKey(const ValueKey('about_copy_cnb_btn')));
      await tester.tap(find.byKey(const ValueKey('about_copy_github_btn')));
      await tester.pumpAndSettle();

      expect(
        clipboardWrites,
        containsAll([
          'junjie_chen@njust.edu.cn',
          'https://cnb.cool/CJJJYY/JJYYLesson',
          'https://github.com/JunjieChen0/JJYYLesson',
        ]),
      );

      await tester.tap(find.byKey(const ValueKey('about_close_btn')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
