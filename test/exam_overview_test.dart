import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/data/schedule_time_format.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/views/exams_page.dart';
import 'package:njust_schedule/widgets/exam_overview_card.dart';
import 'package:njust_schedule/widgets/floating_nav_bar.dart';
import 'package:njust_schedule/widgets/liquid_glass.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _card = find.byKey(const ValueKey('exam_overview_card'));

ExamEntry _exam(
  String name, {
  Duration? startsIn,
  Duration length = const Duration(hours: 2),
  String room = '考场甲',
  String seat = '12',
}) {
  final start =
      startsIn == null ? null : ScheduleTimeFormat.nowBeijing().add(startsIn);
  return ExamEntry(
    id: name,
    courseName: name,
    startDateTime: start,
    endDateTime: start?.add(length),
    room: room,
    seat: seat,
    isCustom: true,
  );
}

void main() {
  /// The route a widget or notification asks for, handed over once.
  String? launchRoute;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    launchRoute = null;
    TestWidgetsFlutterBinding.ensureInitialized()
        .defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.junjie.jjyylesson/system_integration'),
      (call) async {
        if (call.method != 'consumeLaunchRoute') return null;
        final route = launchRoute;
        launchRoute = null;
        return route;
      },
    );
  });

  Future<AppController> openApp(
    WidgetTester tester, {
    List<ExamEntry> exams = const [],
    bool liquidGlass = false,
    bool openTools = true,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(400, 900);
    addTearDown(tester.view.reset);
    final controller = await AppController.create(
      loadAssets: false,
      enableOnboardingGate: false,
      enableAutoUpdateCheck: false,
    );
    addTearDown(controller.dispose);
    await controller.settingsViewModel.update(
      controller.settingsViewModel.settings.copyWith(liquidGlass: liquidGlass),
    );
    for (final exam in exams) {
      await controller.examsViewModel.addCustomExam(exam);
    }
    controller.loginViewModel.setAuthenticatedForTest(true);
    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    await tester.pumpAndSettle();
    if (openTools) {
      await tester.tap(find.text('功能'));
      await tester.pumpAndSettle();
    }
    return controller;
  }

  Finder inCard(String text) =>
      find.descendant(of: _card, matching: find.textContaining(text));

  testWidgets('the bottom bar has four pages', (tester) async {
    await openApp(tester);
    final bar = tester.widget<FloatingNavBar>(find.byType(FloatingNavBar));
    expect(
      bar.destinations.map((e) => e.label),
      ['课表', '成绩', '功能', '设置'],
    );
  });

  testWidgets('without exams a single line still leads to the list', (
    tester,
  ) async {
    await openApp(tester);
    expect(inCard('暂无考试安排'), findsOneWidget);
    expect(tester.getSize(_card).height, lessThan(70));
    await tester.tap(_card);
    await tester.pumpAndSettle();
    expect(find.byType(ExamsPage), findsOneWidget);
    expect(find.text('新增考试'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('校园功能'), findsOneWidget);
  });

  testWidgets('shows the next exam and follows changes', (tester) async {
    final controller = await openApp(
      tester,
      exams: [
        _exam('后考的课', startsIn: const Duration(days: 9)),
        _exam('先考的课', startsIn: const Duration(days: 3)),
        _exam('考完的课', startsIn: const Duration(days: -2)),
        _exam('待定的课'),
      ],
    );
    expect(inCard('先考的课'), findsOneWidget);
    expect(inCard('3 天后'), findsOneWidget);
    expect(inCard('考场甲 · 12座'), findsOneWidget);
    expect(inCard('共 3 场'), findsOneWidget);

    await controller.examsViewModel.deleteExam('先考的课');
    await tester.pumpAndSettle();
    expect(inCard('后考的课'), findsOneWidget);
    expect(inCard('共 2 场'), findsOneWidget);
  });

  testWidgets('an exam under way comes first', (tester) async {
    await openApp(
      tester,
      exams: [
        _exam('接着考', startsIn: const Duration(hours: 3)),
        _exam('正在考', startsIn: const Duration(minutes: -30)),
      ],
    );
    expect(inCard('正在考'), findsOneWidget);
    expect(inCard('进行中'), findsOneWidget);
    expect(inCard('共 2 场'), findsOneWidget);
  });

  testWidgets('an exam without a date or room says so', (tester) async {
    await openApp(tester, exams: [_exam('待定的课', room: '', seat: '')]);
    expect(inCard('待定的课'), findsOneWidget);
    expect(inCard('时间待定'), findsOneWidget);
    expect(inCard('考场待定'), findsOneWidget);
  });

  testWidgets('the tools search finds the exams', (tester) async {
    await openApp(tester);
    await tester.enterText(
      find.byKey(const ValueKey('feature_search_field')),
      '考场',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, '考试'));
    await tester.pumpAndSettle();
    expect(find.byType(ExamsPage), findsOneWidget);
  });

  Future<void> launchWith(WidgetTester tester, String route) async {
    launchRoute = route;
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(launchRoute, isNull, reason: 'the route was picked up');
  }

  final android = TargetPlatformVariant.only(TargetPlatform.android);

  for (final route in ['exams', '/exams']) {
    testWidgets('a widget or notification opens the exams ($route)', (
      tester,
    ) async {
      await openApp(tester, openTools: false);
      await launchWith(tester, route);
      expect(find.byType(ExamsPage), findsOneWidget);
      // Asking again does not stack a second copy.
      await launchWith(tester, route);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(ExamsPage), findsNothing);
      expect(find.text('校园功能'), findsOneWidget);
    }, variant: android);
  }

  testWidgets('other launch routes reach the right pages', (tester) async {
    await openApp(tester, openTools: false);
    await launchWith(tester, 'library');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('校园功能'), findsOneWidget);
    await launchWith(tester, 'scores');
    expect(find.text('成绩与绩点'), findsOneWidget);
  }, variant: android);

  testWidgets('the exam list has its own backdrop with liquid glass', (
    tester,
  ) async {
    await openApp(tester, liquidGlass: true);
    await tester.tap(_card);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(ExamsPage),
        matching: find.byType(LiquidGlassBackdrop),
      ),
      findsOneWidget,
    );
  });

  testWidgets('fits a small screen with large text', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    final controller = await AppController.create(loadAssets: false);
    addTearDown(controller.dispose);
    final exam = _exam(
      '一门名字特别特别长的专业选修课程设计与综合实践',
      startsIn: const Duration(days: 120),
      room: '名字很长的教学楼第一阶梯教室',
    );
    Future<void> show() async {
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: MaterialApp(
            builder: (context, child) => MediaQuery.withClampedTextScaling(
              minScaleFactor: 1.5,
              maxScaleFactor: 1.5,
              child: child!,
            ),
            home: Scaffold(
              body: ListView(
                children: [
                  ExamOverviewCard(liquidGlass: false, onTap: () {}),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    await show();
    await controller.examsViewModel.addCustomExam(exam);
    await show();
    expect(find.text(exam.courseName), findsOneWidget);
  });
}
