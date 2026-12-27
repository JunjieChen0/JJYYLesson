import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/l10n/l10n.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/views/campus_map_page.dart';
import 'package:njust_schedule/views/exams_page.dart';
import 'package:njust_schedule/views/feature_onboarding_page.dart';
import 'package:njust_schedule/views/root_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _phone = Size(360, 740);
const _stepCount = 9;
const _examsStep = 6;
const _toolsStep = 7;

final _overlay = find.byKey(const ValueKey('interactive_feature_tour_overlay'));
final _hole = find.byKey(const ValueKey('tour_spotlight_hole'));
final _next = find.byKey(const ValueKey('tour_next_step_btn'));
final _skip = find.byKey(const ValueKey('tour_skip_all_btn'));

double _contrast(Color a, Color b) {
  final la = a.computeLuminance() + 0.05;
  final lb = b.computeLuminance() + 0.05;
  return la > lb ? la / lb : lb / la;
}

void main() {
  // Real glyph widths: the default test font draws every glyph 1em wide.
  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root == null) return;
    final loader = FontLoader('Roboto');
    for (final name in ['Regular', 'Medium', 'Bold']) {
      final file =
          File('$root/bin/cache/artifacts/material_fonts/Roboto-$name.ttf');
      if (file.existsSync()) {
        loader.addFont(
          Future.value(ByteData.sublistView(file.readAsBytesSync())),
        );
      }
    }
    await loader.load();
  });

  /// Opens the app as a new user and closes About, so the tour is showing.
  Future<void> startTour(
    WidgetTester tester, {
    AppLanguage language = AppLanguage.zh,
    ThemeMode themeMode = ThemeMode.light,
    int skippedSteps = 0,
  }) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(_phone);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = await AppController.create(
      loadAssets: false,
      enableOnboardingGate: true,
    );
    addTearDown(controller.dispose);
    await controller.settingsViewModel.setLanguage(language);
    await controller.settingsViewModel.setThemeMode(themeMode);
    await controller.loginViewModel.enterDemoMode();
    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    await tester.pumpAndSettle();
    final close = find.byKey(const ValueKey('about_close_btn'));
    await tester.ensureVisible(close);
    await tester.tap(close);
    await tester.pumpAndSettle();
    for (var i = 0; i < skippedSteps; i++) {
      await tester.tap(_next);
      await tester.pumpAndSettle();
    }
  }

  for (final (language, scale) in [
    (AppLanguage.zh, 1.0),
    (AppLanguage.en, 1.0),
    (AppLanguage.en, 1.3),
  ]) {
    testWidgets('every tour card is fully on screen ($language, x$scale)', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await startTour(tester, language: language);

      for (var step = 1; step <= _stepCount; step++) {
        final skip = tester.getRect(_skip);
        final next = tester.getRect(_next);
        expect(skip.top, greaterThanOrEqualTo(0), reason: 'step $step');
        expect(next.bottom, lessThanOrEqualTo(_phone.height),
            reason: 'step $step');
        expect(_skip.hitTestable(), findsOneWidget, reason: 'step $step');
        expect(_next.hitTestable(), findsOneWidget, reason: 'step $step');
        expect(tester.getRect(_hole).overlaps(skip.expandToInclude(next)),
            isFalse, reason: 'step $step');
        await tester.tap(_next);
        await tester.pumpAndSettle();
      }
      expect(_overlay, findsNothing);
    });
  }

  testWidgets('the tools step opens a tool and leaves the bottom bar alone', (
    tester,
  ) async {
    await startTour(tester, skippedSteps: _toolsStep - 1);
    final hole = tester.getRect(_hole);
    expect(hole.overlaps(tester.getRect(find.text('设置').last)), isFalse);

    // The edge of the spotlight opens nothing, so nothing was tried out yet.
    await tester.tapAt(hole.topLeft + const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(find.text('实操引导 $_toolsStep/$_stepCount'), findsOneWidget);
    expect(find.text('跳过此步'), findsOneWidget);

    await tester.tapAt(hole.center);
    await tester.pumpAndSettle();
    expect(find.byType(CampusMapPage), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('实操引导 ${_toolsStep + 1}/$_stepCount'), findsOneWidget);
  });

  testWidgets('the exams step opens the exams and moves on after them', (
    tester,
  ) async {
    await startTour(tester, skippedSteps: _examsStep - 1);
    await tester.tapAt(tester.getCenter(_hole));
    await tester.pumpAndSettle();
    expect(find.byType(ExamsPage), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('实操引导 $_toolsStep/$_stepCount'), findsOneWidget);
  });

  testWidgets('back closes the tour instead of the app', (tester) async {
    await startTour(tester, skippedSteps: 2);
    final calls = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add(call.method);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_overlay, findsNothing);
    expect(calls, isNot(contains('SystemNavigator.pop')));

    // Without the tour, back leaves the app as before.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(calls, contains('SystemNavigator.pop'));
  });

  for (final locale in const [Locale('zh'), Locale('en')]) {
    test('tour texts name the real menu item for the calendar ($locale)', () {
      final l10n = lookupAppLocalizations(locale);
      expect(l10n.interactiveFeatureTour1, contains(l10n.scheduleViewByDate));
      expect(l10n.onboard17, contains(l10n.scheduleViewByDate));
    });
  }

  for (final dark in [false, true]) {
    testWidgets('guide: selected tab and small text are visible (dark: $dark)',
        (tester) async {
      await startTour(
        tester,
        language: AppLanguage.en,
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      );
      await tester.tap(_skip);
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(RootPage))).push(
        MaterialPageRoute<void>(
          builder: (_) => const FeatureOnboardingPage(isReplay: true),
        ),
      );
      await tester.pumpAndSettle();

      final l10n = lookupAppLocalizations(const Locale('en'));
      final pages = [
        (l10n.onboard1, l10n.onboard69, const Color(0xFF2563EB)),
        (l10n.onboard11, l10n.onboard71, const Color(0xFF0EA5E9)),
        (l10n.onboard23, l10n.onboard74, const Color(0xFF7C3AED)),
        (l10n.onboard33, l10n.onboard77, const Color(0xFF16A34A)),
        (l10n.onboard43, l10n.onboard80, const Color(0xFFD97706)),
        (l10n.onboard53, l10n.onboard83, const Color(0xFFDB2777)),
      ];
      for (final (index, (badge, label, accent)) in pages.indexed) {
        final chip = tester.getRect(
          find.byWidgetPredicate((w) => w is ChoiceChip && w.selected),
        );
        expect(chip.left, greaterThanOrEqualTo(0), reason: badge);
        expect(chip.right, lessThanOrEqualTo(_phone.width), reason: badge);

        // The most tinted card these texts are drawn on.
        final background = dark
            ? Color.lerp(const Color(0xFF0E1016), accent, 0.40)!
            : Color.lerp(const Color(0xFFF0F2FC), accent, 0.28)!;
        for (final text in [
          badge,
          label,
          l10n.onboard62(index + 1, pages.length),
        ]) {
          final color = tester.widget<Text>(find.text(text)).style!.color!;
          expect(_contrast(color, background), greaterThanOrEqualTo(4.5),
              reason: text);
        }
        if (index < pages.length - 1) {
          await tester.tap(find.byKey(const ValueKey('onboarding_next_btn')));
          await tester.pumpAndSettle();
        }
      }
    });
  }
}
