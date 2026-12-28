import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/services/onboarding_service.dart';
import 'package:njust_schedule/viewmodels/schedule_view_model.dart';
import 'package:njust_schedule/views/diagnostic_page.dart';
import 'package:njust_schedule/views/feature_onboarding_page.dart';
import 'package:njust_schedule/views/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'First install lets user log in, launches interactive spotlight tour with pass-through clicks, and skips on relaunch',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final controller = await AppController.create(
        loadAssets: false,
        enableOnboardingGate: true,
      );
      expect(controller.onboardingService.pendingInteractiveTour, isTrue);

      await tester.pumpWidget(NjustScheduleApp(controller: controller));
      await tester.pumpAndSettle();

      // Unauthenticated startup goes straight to LoginPage rather than static slides.
      expect(find.text('欢迎使用 JJYY课表'), findsOneWidget);
      expect(find.byKey(const ValueKey('interactive_feature_tour_overlay')), findsNothing);

      // Logging in transitions to RootPage and immediately launches the live tour.
      controller.loginViewModel.setAuthenticatedForTest(true);
      await tester.pumpAndSettle();

      // Fresh install introduces the app (About) before the tour starts.
      await tester.ensureVisible(find.byKey(const ValueKey('about_close_btn')));
      await tester.tap(find.byKey(const ValueKey('about_close_btn')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('interactive_feature_tour_overlay')),
        findsOneWidget,
      );
      expect(find.text('切换日 / 周 / 学期课表'), findsOneWidget);
      expect(controller.scheduleViewModel.viewMode, ScheduleViewMode.week);

      // Persist completion immediately on display so force-close won't re-trigger.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(OnboardingService.keyOnboardingCompleted), isTrue);

      // Step 1: Tap the real view-mode switcher inside the spotlight hole multiple times!
      final switchBtn = find.byKey(const ValueKey('schedule_view_switch_btn'));
      await tester.tap(switchBtn);
      await tester.pumpAndSettle();
      expect(controller.scheduleViewModel.viewMode, ScheduleViewMode.semester);
      // Should stay on Step 1 instead of jumping away while the user explores.
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.text('切换日 / 周 / 学期课表'), findsOneWidget);

      // Tap again to preview Day view cleanly.
      await tester.tap(switchBtn);
      await tester.pumpAndSettle();
      expect(controller.scheduleViewModel.viewMode, ScheduleViewMode.day);
      expect(find.text('下一步'), findsOneWidget);

      // Advance smoothly to Step 2 when user is ready.
      await tester.tap(find.byKey(const ValueKey('tour_next_step_btn')));
      await tester.pumpAndSettle();
      expect(find.text('调课、全屏与锁屏壁纸'), findsOneWidget);

      // Step 2: Skip step to Step 3 (Scores tab).
      await tester.tap(find.byKey(const ValueKey('tour_next_step_btn')));
      await tester.pumpAndSettle();
      expect(find.text('进入成绩与绩点'), findsOneWidget);

      // Step 3: Tap the real '成绩' bottom-nav destination through the spotlight hole!
      await tester.tap(find.text('成绩'));
      await tester.pump(const Duration(milliseconds: 220));
      await tester.pumpAndSettle();
      expect(find.text('按学期查看成绩'), findsOneWidget);

      // Step 4: Tap the real semester chip inside the spotlight hole!
      await tester.tap(find.text('全部').first);
      await tester.pumpAndSettle();
      expect(find.text('下一步'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('tour_next_step_btn')));
      await tester.pumpAndSettle();
      expect(find.text('打开南理工校园工具箱'), findsOneWidget);

      // Step 5: Tapping '功能' leads to the exam card at its top.
      await tester.tap(find.text('功能').last);
      await tester.pump(const Duration(milliseconds: 220));
      await tester.pumpAndSettle();
      expect(find.text('查看考试倒计时'), findsOneWidget);

      // Skip remaining tour cleanly via '跳过引导'.
      await tester.tap(find.byKey(const ValueKey('tour_skip_all_btn')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('interactive_feature_tour_overlay')),
        findsNothing,
      );

      controller.dispose();

      // Relaunching after completion skips interactive tour.
      final relaunched = await AppController.create(
        loadAssets: false,
        enableOnboardingGate: true,
      );
      addTearDown(relaunched.dispose);
      expect(relaunched.onboardingService.pendingInteractiveTour, isFalse);
    },
  );

  testWidgets(
    'Skip tour button dismisses overlay at Step 1 and persists completion',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final controller = await AppController.create(
        loadAssets: false,
        enableOnboardingGate: true,
      );
      addTearDown(controller.dispose);
      controller.loginViewModel.setAuthenticatedForTest(true);

      await tester.pumpWidget(NjustScheduleApp(controller: controller));
      await tester.pumpAndSettle();

      // Fresh install introduces the app (About) before the tour starts.
      await tester.ensureVisible(find.byKey(const ValueKey('about_close_btn')));
      await tester.tap(find.byKey(const ValueKey('about_close_btn')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('interactive_feature_tour_overlay')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('tour_skip_all_btn')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('interactive_feature_tour_overlay')),
        findsNothing,
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(OnboardingService.keyOnboardingCompleted), isTrue);
    },
  );

  testWidgets(
    'Upgrading existing user detected via SharedPreferences footprint suppresses interactive tour',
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

      expect(controller.onboardingService.pendingInteractiveTour, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(OnboardingService.keyOnboardingCompleted), isTrue);

      await tester.pumpWidget(NjustScheduleApp(controller: controller));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('interactive_feature_tour_overlay')),
        findsNothing,
      );
      expect(find.text('课表'), findsOneWidget);
    },
  );

  test(
    'Update over prior install detected via Android PackageInfo timestamps suppresses interactive tour',
    () async {
      SharedPreferences.setMockInitialValues({});
      const updaterChannel = MethodChannel('com.junjie.jjyylesson/updater');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(updaterChannel, (call) async {
        if (call.method == 'getAppInfo') {
          return {
            'versionName': '1.5.1',
            'versionCode': 10151,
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

      expect(service.pendingInteractiveTour, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(OnboardingService.keyOnboardingCompleted), isTrue);
      service.dispose();
    },
  );

  testWidgets(
    'SettingsPage retains both interactive tour trigger and static FeatureOnboardingPage replay at 360px',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        OnboardingService.keyOnboardingCompleted: true,
        'jjyy_is_logged_in': true,
      });
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final controller = await AppController.create(
        loadAssets: false,
        enableOnboardingGate: true,
      );
      addTearDown(controller.dispose);
      expect(controller.onboardingService.pendingInteractiveTour, isFalse);

      await tester.pumpWidget(NjustScheduleApp(controller: controller));
      await tester.pumpAndSettle();

      // Open Settings tab and scroll to '图文功能导览'.
      await tester.tap(find.text('设置'));
      await tester.pumpAndSettle();

      final settingsScroll = find.descendant(
        of: find.byType(SettingsPage),
        matching: find.byType(Scrollable),
      ).first;
      await tester.scrollUntilVisible(
        find.text('图文功能导览'),
        220,
        scrollable: settingsScroll,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('图文功能导览'));
      await tester.pumpAndSettle();
      expect(find.byType(FeatureOnboardingPage), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('onboarding_skip_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(FeatureOnboardingPage), findsNothing);

      // The log for the developer can be opened from here.
      final diagnostic =
          find.byKey(const ValueKey('settings_diagnostic_tile'));
      await tester.scrollUntilVisible(
        diagnostic,
        220,
        scrollable: settingsScroll,
      );
      await tester.ensureVisible(diagnostic);
      await tester.pumpAndSettle();
      await tester.tap(diagnostic);
      await tester.pumpAndSettle();
      expect(find.byType(DiagnosticPage), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('settings_start_interactive_tour_tile')),
      );
      await tester.pumpAndSettle();

      // Now trigger '实操交互引导' -> jumps back to Schedule tab with spotlight overlay.
      await tester.tap(
        find.byKey(const ValueKey('settings_start_interactive_tour_tile')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('interactive_feature_tour_overlay')),
        findsOneWidget,
      );
      expect(find.text('切换日 / 周 / 学期课表'), findsOneWidget);
    },
  );
}
