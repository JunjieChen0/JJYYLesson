import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/data/schedule_time_format.dart';
import 'package:njust_schedule/l10n/l10n.dart';
import 'package:njust_schedule/models/agenda_models.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/services/onboarding_service.dart';
import 'package:njust_schedule/views/agenda_page.dart';
import 'package:njust_schedule/views/schedule_page.dart';
import 'package:njust_schedule/widgets/agenda_tray.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _channel = MethodChannel('com.junjie.jjyylesson/system_integration');

void main() {
  final today = DateTime(2026, 12, 16);
  String? route;
  late bool canRemind;

  setUp(() {
    route = null;
    canRemind = true;
    // 10:20 in Beijing.
    ScheduleTimeFormat.systemClock = () => DateTime.utc(2026, 12, 16, 2, 20);
    TestWidgetsFlutterBinding.ensureInitialized()
        .defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
      switch (call.method) {
        case 'consumeLaunchRoute':
          final next = route;
          route = null;
          return next;
        case 'getPermissionStatus':
          return {
            'notificationsGranted': true,
            'exactAlarmGranted': canRemind,
          };
      }
      return null;
    });
  });
  tearDown(() => ScheduleTimeFormat.systemClock = DateTime.now);

  Future<AppController> createController(WidgetTester tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(360, 800);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      OnboardingService.keyOnboardingCompleted: true,
    });
    final controller = await AppController.create(
      loadAssets: false,
      enableOnboardingGate: false,
      enableAutoUpdateCheck: false,
    );
    addTearDown(controller.dispose);
    return controller;
  }

  Future<AppController> open(WidgetTester tester, Widget page) async {
    final controller = await createController(tester);
    await tester.pumpWidget(
      AppScope(controller: controller, child: MaterialApp(home: page)),
    );
    await tester.pumpAndSettle();
    return controller;
  }

  AgendaTask task(
    String title,
    DateTime due, {
    bool hasTime = false,
    AgendaRepeat repeat = AgendaRepeat.none,
  }) =>
      AgendaTask(
        id: title,
        title: title,
        due: due,
        hasTime: hasTime,
        repeat: repeat,
      );

  Future<void> tap(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey(key));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder tile(String title) => find.byWidgetPredicate(
        (widget) => widget.key == ValueKey('agenda_entry_$title'),
      );

  testWidgets('a line becomes a task on its day', (tester) async {
    final controller = await open(tester, const AgendaPage());
    await tester.enterText(
      find.byKey(const ValueKey('agenda_quick_field')),
      '明天下午3点 交实验报告',
    );
    await tester.pump();
    expect(
      find.textContaining('12月17日 周四 · 明天 · 15:00 · 提前30分钟'),
      findsOneWidget,
    );
    await tap(tester, 'agenda_quick_add');

    final added = controller.agendaViewModel.tasks.single;
    expect(added.title, '交实验报告');
    expect(added.due, DateTime(2026, 12, 17, 15));
    expect(added.remindMinutes, 30);
    expect(find.text('交实验报告'), findsOneWidget);
    expect(find.text('15:00'), findsOneWidget);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(
      controller.agendaViewModel.tasks.single.isDoneOn(added.due),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('says when reminders may be late', (tester) async {
    canRemind = false;
    await open(tester, const AgendaPage());
    await tester.enterText(
      find.byKey(const ValueKey('agenda_quick_field')),
      '明天 买书',
    );
    await tester.pump();
    await tap(tester, 'agenda_quick_add');
    expect(find.textContaining('提醒可能不准时'), findsOneWidget);
  });

  testWidgets('a task is edited, deleted and brought back', (tester) async {
    final controller = await open(tester, const AgendaPage());
    final vm = controller.agendaViewModel;
    await vm.addTask(task('组会', DateTime(2026, 12, 16, 15), hasTime: true));
    await tester.pumpAndSettle();

    await tester.tap(find.text('组会'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('agenda_title_field')),
      '项目组会',
    );
    await tester.tap(find.text('隔周'));
    await tester.tap(find.text('提前1小时'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('全天'));
    await tester.pumpAndSettle();
    expect(find.text('当天 9:00'), findsOneWidget);
    await tap(tester, 'agenda_save_btn');
    final saved = vm.tasks.single;
    expect(saved.title, '项目组会');
    expect(saved.repeat, AgendaRepeat.biweekly);
    expect(saved.hasTime, isFalse);
    expect(saved.remindMinutes, 0);

    await tester.tap(find.text('项目组会'));
    await tester.pumpAndSettle();
    await tap(tester, 'agenda_delete_btn');
    expect(vm.tasks, isEmpty);
    await tester.tap(find.text('撤销'));
    await tester.pumpAndSettle();
    expect(vm.tasks.single.toJson(), saved.toJson());
  });

  testWidgets('shows the same entries by day, week and month', (tester) async {
    final controller = await open(tester, const AgendaPage());
    await controller.agendaViewModel.replaceTasks([
      task('旧任务', DateTime(2026, 12, 14)),
      task('今天的', today),
      task('周日的', DateTime(2026, 12, 20)),
      task('元旦的', DateTime(2027, 1, 1)),
    ]);
    await controller.courseNotesViewModel.addTodo('操作系统', '没有日期的');
    await tester.pumpAndSettle();
    expect(find.text('已逾期'), findsOneWidget);
    expect(find.text('旧任务'), findsOneWidget);
    expect(find.text('今天的'), findsOneWidget);
    expect(find.text('没有日期的'), findsOneWidget);
    expect(find.text('周日的'), findsNothing);

    await tester.tap(find.text('周'));
    await tester.pumpAndSettle();
    expect(find.text('12月14日 – 12月20日'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('周日的'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(AgendaPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, 2000));
    await tester.pumpAndSettle();

    await tester.tap(find.text('月'));
    await tester.pumpAndSettle();
    expect(find.text('2026年12月'), findsOneWidget);
    await tap(tester, 'agenda_day_2026-12-20');
    expect(find.text('周日的'), findsOneWidget);
    await tap(tester, 'agenda_next');
    expect(find.text('2027年1月'), findsOneWidget);
    await tap(tester, 'agenda_day_2027-01-01');
    expect(find.text('元旦的'), findsOneWidget);
    await tap(tester, 'agenda_today');
    expect(find.text('2026年12月'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('the tray above the timetable', () {
    testWidgets('is there only while something is left to do', (tester) async {
      final controller = await open(tester, const SchedulePage());
      expect(find.byKey(const ValueKey('agenda_tray')), findsNothing);

      final vm = controller.agendaViewModel;
      await vm.replaceTasks([
        task('太久以前', DateTime(2026, 11, 1)),
        task('明天的', DateTime(2026, 12, 17)),
      ]);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('agenda_tray')), findsNothing);

      await vm.replaceTasks([
        task('昨天的', DateTime(2026, 12, 15)),
        task('今天的', DateTime(2026, 12, 16, 15), hasTime: true),
      ]);
      await tester.pumpAndSettle();
      expect(find.text('今日 1 项 · 逾期 1 项'), findsOneWidget);
      expect(find.text('15:00 今天的'), findsOneWidget);
      expect(find.byType(Checkbox), findsNothing);

      await tap(tester, 'agenda_tray_header');
      for (var left = 2; left > 0; left--) {
        expect(find.byType(Checkbox), findsNWidgets(left));
        await tester.tap(find.byType(Checkbox).first);
        await tester.pumpAndSettle();
      }
      expect(find.byKey(const ValueKey('agenda_tray')), findsNothing);
    });

    testWidgets('leaves out exams that are over', (tester) async {
      final controller = await createController(tester);
      ExamEntry exam(String name, int from) => ExamEntry(
            id: name,
            courseName: name,
            startDateTime: DateTime(2026, 12, 16, from),
            endDateTime: DateTime(2026, 12, 16, from + 2),
          );
      controller.examsViewModel
          .setDemoExamsInMemory([exam('考完的', 8), exam('下午考', 14)]);
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: MaterialApp(
            home: Scaffold(
              body: AgendaTray(
                agenda: controller.agenda,
                now: ScheduleTimeFormat.nowBeijing(),
                liquidGlass: false,
              ),
            ),
          ),
        ),
      );
      expect(find.text('今日 1 项'), findsOneWidget);
      expect(find.text('14:00 下午考'), findsOneWidget);
    });

    testWidgets('can be switched off', (tester) async {
      final controller = await open(tester, const SchedulePage());
      await controller.agendaViewModel.addTask(task('今天的', today));
      await tester.pumpAndSettle();
      await tap(tester, 'agenda_tray_header');
      await tap(tester, 'agenda_tray_all');
      expect(find.byType(AgendaPage), findsOneWidget);
      expect(tile('今天的_2026-12-16'), findsWidgets);
      await tap(tester, 'agenda_menu');
      await tester.tap(find.text('在课表上方显示今日待办'));
      await tester.pumpAndSettle();
      expect(controller.settingsViewModel.settings.showAgendaTray, isFalse);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('agenda_tray')), findsNothing);
    });
  });

  testWidgets('a tapped reminder opens the agenda', (tester) async {
    final controller = await createController(tester);
    controller.loginViewModel.setAuthenticatedForTest(true);
    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    await tester.pumpAndSettle();
    route = 'agenda';
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(AgendaPage), findsOneWidget);
  });

  testWidgets('fits a narrow screen with large English text', (tester) async {
    final controller = await createController(tester);
    tester.view.physicalSize = const Size(320, 640);
    await controller.agendaViewModel.replaceTasks([
      task('A rather long title of a task that needs two lines', today),
      task('weekly', today, repeat: AgendaRepeat.biweekly),
    ]);
    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: const AgendaPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (final view in ['Week', 'Month']) {
      await tester.tap(find.text(view));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: view);
    }
  });
}
