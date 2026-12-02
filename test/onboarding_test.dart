import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/services/onboarding_service.dart';
import 'package:njust_schedule/views/feature_onboarding_page.dart';
import 'package:njust_schedule/views/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'First install displays 6-page FeatureOnboardingPage, completes to LoginPage, and does not show on relaunch',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final controller = await AppController.create(
        loadAssets: false,
        enableOnboardingGate: true,
      );
      expect(controller.onboardingService.shouldShowOnboarding, isTrue);

      await tester.pumpWidget(NjustScheduleApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.byType(FeatureOnboardingPage), findsOneWidget);
      expect(find.text('教务同步与校外直连'), findsOneWidget);

      // Walk through pages 1 -> 6 via the primary Next button.
      final expectedTitles = [
        '多维课表、调课与作业 DDL',
        '成绩分析与交互式绩点模拟',
        '桌面小组件与准点本地提醒',
        '南理工专属校园工具箱',
        '液态玻璃外观与国内极速更新',
      ];
      for (final title in expectedTitles) {
        await tester.tap(find.byKey(const ValueKey('onboarding_next_btn')));
        await tester.pumpAndSettle();
        expect(find.text(title), findsOneWidget);
      }

      expect(find.text('开始使用'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('onboarding_next_btn')));
      await tester.pumpAndSettle();

      expect(controller.onboardingService.shouldShowOnboarding, isFalse);
      expect(find.text('欢迎使用 JJYY课表'), findsOneWidget);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(OnboardingService.keyOnboardingCompleted), isTrue);

      controller.dispose();

      // Relaunching after completion skips onboarding.
      final relaunched = await AppController.create(
        loadAssets: false,
        enableOnboardingGate: true,
      );
      addTearDown(relaunched.dispose);
      expect(relaunched.onboardingService.shouldShowOnboarding, isFalse);
    },
  );

  testWidgets(
    'First install persists completion flag immediately on display and supports Skip button',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final controller = await AppController.create(
        loadAssets: false,
        enableOnboardingGate: true,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(NjustScheduleApp(controller: controller));
      await tester.pumpAndSettle();

      // Even before tapping Skip/Finish, force-close won't re-trigger onboarding.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(OnboardingService.keyOnboardingCompleted), isTrue);

      await tester.tap(find.byKey(const ValueKey('onboarding_skip_btn')));
      await tester.pumpAndSettle();
      expect(find.text('欢迎使用 JJYY课表'), findsOneWidget);
    },
  );

  testWidgets(
    'Upgrading existing user detected via SharedPreferences footprint skips onboarding and boots into RootPage',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'njust_student_id': '924106840313',
        'jjyy_is_logged_in': true,
      });

      final controller = await AppController.create(
        loadAssets: false,
        enableOnboardingGate: true,
      );
      addTearDown(controller.dispose);

      expect(controller.onboardingService.shouldShowOnboarding, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(OnboardingService.keyOnboardingCompleted), isTrue);

      await tester.pumpWidget(NjustScheduleApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.byType(FeatureOnboardingPage), findsNothing);
      expect(find.text('课表'), findsOneWidget);
    },
  );

  test(
    'Update over prior install detected via Android PackageInfo timestamps suppresses onboarding',
    () async {
      SharedPreferences.setMockInitialValues({});
      const updaterChannel = MethodChannel('com.junjie.jjyylesson/updater');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(updaterChannel, (call) async {
        if (call.method == 'getAppInfo') {
          return {
            'versionName': '1.4.9',
            'versionCode': 10149,
            'abis': ['arm64-v8a'],
            'firstInstallTime': 1700000000000,
            'lastUpdateTime': 1700005000000,
          };
        }
        return null;
      });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(updaterChannel, null),
      );

      final service = OnboardingService();
      await service.initialize(enableGate: true);

      expect(service.shouldShowOnboarding, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(OnboardingService.keyOnboardingCompleted), isTrue);
      service.dispose();
    },
  );

  testWidgets(
    'Manual replay from SettingsPage opens FeatureOnboardingPage without overflow at 360px and closes cleanly',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        OnboardingService.keyOnboardingCompleted: true,
      });
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final controller = await AppController.create(
        loadAssets: false,
        enableOnboardingGate: true,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(home: SettingsPage()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('功能引导'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('功能引导'));
      await tester.pumpAndSettle();

      expect(find.byType(FeatureOnboardingPage), findsOneWidget);
      expect(find.text('关闭'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('onboarding_skip_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(FeatureOnboardingPage), findsNothing);
      expect(find.text('设置与外观'), findsOneWidget);
    },
  );
}
