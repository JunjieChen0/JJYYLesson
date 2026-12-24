import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/data/schedule_time_format.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/reminder_settings.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/repositories/schedule_repository.dart';
import 'package:njust_schedule/services/system_integration_service.dart';
import 'package:njust_schedule/services/widget_schedule_evaluator.dart';
import 'package:njust_schedule/utils/live_clock.dart';
import 'package:njust_schedule/viewmodels/schedule_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _channel = MethodChannel('com.junjie.jjyylesson/system_integration');

/// Wednesday of week 2 for a semester starting on Monday 2026-09-07.
final _semesterStart = DateTime(2026, 9, 7);

/// Makes the app read [beijing] as the current Beijing time.
void _setNow(DateTime beijing) => ScheduleTimeFormat.systemClock =
    () => ScheduleTimeFormat.beijingToUtc(beijing);

void _mockChannel({required bool exactAlarm}) {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(_channel, (call) async {
    if (call.method == 'getPermissionStatus') {
      return {'notificationsGranted': true, 'exactAlarmGranted': exactAlarm};
    }
    return null;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
}

CourseBlockData _course(int weekday, int start, int end) => CourseBlockData(
      id: 'c$weekday-$start',
      name: '编译原理$start',
      weekday: weekday,
      startSection: start,
      endSection: end,
      weekSpec: WeekSpec.parse('1-20(周)'),
      classroom: 'IV-201',
      isCustom: true,
    );

Future<AppController> _pumpApp(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  _mockChannel(exactAlarm: true);
  final controller = await AppController.create(loadAssets: false);
  addTearDown(controller.dispose);
  controller.loginViewModel.setAuthenticatedForTest(true);
  await controller.settingsViewModel.update(
    AppSettings(semesterStartDate: _semesterStart),
  );
  await controller.scheduleViewModel.addCustomCourse(_course(3, 1, 2));
  controller.scheduleViewModel
    ..jumpToToday(overrideStart: _semesterStart)
    ..setViewMode(ScheduleViewMode.day);
  await tester.pumpWidget(NjustScheduleApp(controller: controller));
  await tester.pumpAndSettle();
  return controller;
}

void main() {
  tearDown(() => ScheduleTimeFormat.systemClock = DateTime.now);

  test('waits until just after the next full minute', () {
    expect(
      LiveClock.untilNextMinute(DateTime(2026, 9, 16, 7, 59, 40, 500)),
      const Duration(seconds: 19, milliseconds: 550),
    );
  });

  testWidgets('ticks every minute, pauses when hidden, ticks on return',
      (tester) async {
    _setNow(DateTime(2026, 9, 16, 7, 40));
    final clock = LiveClock();
    var ticks = 0;
    void listener() => ticks++;
    clock.addListener(listener);

    await tester.pump(const Duration(seconds: 61));
    expect(ticks, 1);

    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump(const Duration(minutes: 10));
    expect(ticks, 1);

    for (final s in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    expect(ticks, 2);

    clock.removeListener(listener);
    await tester.pump(const Duration(minutes: 2));
    expect(ticks, 2);
  });

  testWidgets('day view status follows the clock without any touch',
      (tester) async {
    _setNow(DateTime(2026, 9, 16, 7, 40));
    await _pumpApp(tester);
    expect(find.textContaining('20分钟后'), findsOneWidget);

    _setNow(DateTime(2026, 9, 16, 7, 41));
    await tester.pump(const Duration(seconds: 61));
    await tester.pump();
    expect(find.textContaining('19分钟后'), findsOneWidget);

    _setNow(DateTime(2026, 9, 16, 8, 0));
    await tester.pump(const Duration(seconds: 61));
    await tester.pump();
    expect(find.textContaining('分钟后'), findsNothing);
  });

  testWidgets('today on screen moves to the new day after midnight',
      (tester) async {
    _setNow(DateTime(2026, 9, 20, 23, 59));
    final controller = await _pumpApp(tester);
    final vm = controller.scheduleViewModel;
    expect((vm.selectedWeek, vm.selectedWeekday), (2, 7));

    _setNow(DateTime(2026, 9, 21, 0, 0));
    await tester.pump(const Duration(seconds: 61));
    await tester.pumpAndSettle();
    expect((vm.selectedWeek, vm.selectedWeekday), (3, 1));
  });

  group('followDayChange', () {
    ScheduleViewModel build(ScheduleViewMode mode, int week, int weekday) =>
        ScheduleViewModel(repository: ScheduleRepository())
          ..setViewMode(mode)
          ..selectWeek(week)
          ..selectWeekday(weekday);
    void follow(ScheduleViewModel vm) => vm.followDayChange(
          previousToday: DateTime(2026, 9, 20),
          today: DateTime(2026, 9, 21),
          overrideStart: _semesterStart,
        );

    test('leaves another day alone in the day view', () {
      final vm = build(ScheduleViewMode.day, 2, 5);
      follow(vm);
      expect((vm.selectedWeek, vm.selectedWeekday), (2, 5));
    });

    test('moves the week view on when the current week was shown', () {
      final vm = build(ScheduleViewMode.week, 2, 5);
      follow(vm);
      expect((vm.selectedWeek, vm.selectedWeekday), (3, 1));
    });

    test('leaves another week alone in the week view', () {
      final vm = build(ScheduleViewMode.week, 6, 7);
      follow(vm);
      expect(vm.selectedWeek, 6);
    });
  });

  test('a busy timetable keeps reminders for 30 days', () {
    final courses = [
      for (var d = 1; d <= 5; d++)
        for (final s in [1, 4, 8, 11]) _course(d, s, s + 1),
    ];
    final now = DateTime(2026, 9, 7, 6);
    final queue = WidgetScheduleEvaluator.buildReminderQueue(
      schedule: const ScheduleResult(semester: '2026-2027-1', courses: []),
      baseCourses: courses,
      adjustments: const [],
      exams: const [],
      semesterStart: _semesterStart,
      totalWeeks: 20,
      reminderSettings: const ReminderSettings(courseReminderEnabled: true),
      now: now,
    );
    final last = DateTime.fromMillisecondsSinceEpoch(
      queue.last.triggerAtEpochMs,
      isUtc: true,
    );
    // 2026-10-06 is the 30th day.
    expect(last.isAfter(DateTime.utc(2026, 10, 6)), isTrue);
  });

  group('exact alarm prompt', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    Future<SystemIntegrationService> service({required bool reminders}) async {
      SharedPreferences.setMockInitialValues({});
      final s = SystemIntegrationService();
      await s.updateReminderSettings(
        ReminderSettings(courseReminderEnabled: reminders),
      );
      return s;
    }

    test('is shown once when reminders lack the permission', () async {
      _mockChannel(exactAlarm: false);
      final s = await service(reminders: true);
      expect(await s.consumeExactAlarmPrompt(), isTrue);
      expect(await s.consumeExactAlarmPrompt(), isFalse);
    });

    test('is not shown when allowed or when reminders are off', () async {
      _mockChannel(exactAlarm: true);
      expect(
        await (await service(reminders: true)).consumeExactAlarmPrompt(),
        isFalse,
      );
      _mockChannel(exactAlarm: false);
      expect(
        await (await service(reminders: false)).consumeExactAlarmPrompt(),
        isFalse,
      );
    });
  });
}
