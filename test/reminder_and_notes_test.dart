import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/data/schedule_time_format.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/models/course_adjustment.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/models/reminder_settings.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/repositories/course_notes_repository.dart';
import 'package:njust_schedule/services/backup_service.dart';
import 'package:njust_schedule/services/widget_schedule_evaluator.dart';
import 'package:njust_schedule/viewmodels/course_notes_view_model.dart';
import 'package:njust_schedule/views/reminder_widget_settings_page.dart';
import 'package:njust_schedule/widgets/course_detail_sheet.dart';
import 'package:njust_schedule/widgets/schedule_poster_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('WidgetScheduleEvaluator evaluates ongoing, next, noon, and tomorrow courses accurately', () {
    final start = DateTime(2026, 2, 23); // Week 1 Monday
    final schedule = ScheduleResult(
      semester: '2025-2026-2',
      semesterStartDate: start,
      courses: [
        CourseBlockData(
          id: 'c1',
          name: '高等数学',
          weekday: 1,
          startSection: 1,
          endSection: 2,
          weekSpec: WeekSpec.parse('1-16(周)'),
          classroom: '一工 101',
        ),
        CourseBlockData(
          id: 'c_noon',
          name: '素质拓展',
          weekday: 1,
          startSection: 14,
          endSection: 14,
          weekSpec: WeekSpec.parse('1-16(周)'),
          classroom: '报告厅',
        ),
        CourseBlockData(
          id: 'c_tue',
          name: '大学物理',
          weekday: 2,
          startSection: 1,
          endSection: 2,
          weekSpec: WeekSpec.parse('1-16(周)'),
          classroom: '四工 201',
        ),
      ],
    );

    // Week 1 Monday 08:20 (inside c1 08:00-09:35).
    final duringMorning = DateTime(2026, 2, 23, 8, 20);
    final eval1 = WidgetScheduleEvaluator.evaluateDay(
      schedule: schedule,
      baseCourses: schedule.courses,
      adjustments: const [],
      exams: const [],
      semesterStart: start,
      totalWeeks: 20,
      now: duringMorning,
    );
    expect(eval1.currentWeek, 1);
    expect(eval1.weekday, 1);
    expect(eval1.todayCourses.length, 2);
    expect(eval1.activeCourse?.course.name, '高等数学');
    expect(eval1.nextCourse?.course.name, '素质拓展');
    expect(eval1.minutesUntilNext, 75); // 09:35 - 08:20 = 75 min

    // Week 1 Monday 22:00 (after all Monday classes ended) -> tomorrow preview filled.
    final night = DateTime(2026, 2, 23, 22, 0);
    final eval2 = WidgetScheduleEvaluator.evaluateDay(
      schedule: schedule,
      baseCourses: schedule.courses,
      adjustments: const [],
      exams: const [],
      semesterStart: start,
      totalWeeks: 20,
      now: night,
    );
    expect(eval2.activeCourse, isNull);
    expect(eval2.nextCourse, isNull);
    expect(eval2.tomorrowFirstCourse?.course.name, '大学物理');
  });

  test('WidgetScheduleEvaluator builds reminder queue respecting mute list, cancellations, and exam settings', () {
    final start = DateTime(2026, 2, 23); // Monday
    final schedule = ScheduleResult(
      semester: '2025-2026-2',
      semesterStartDate: start,
      courses: [
        CourseBlockData(
          id: 'c1',
          name: '编译原理',
          weekday: 1,
          startSection: 1,
          endSection: 2,
          weekSpec: WeekSpec.parse('1-4(周)'),
          classroom: '四工 102',
        ),
        CourseBlockData(
          id: 'c2',
          name: '体育',
          weekday: 1,
          startSection: 3,
          endSection: 3,
          weekSpec: WeekSpec.parse('1-4(周)'),
          classroom: '操场',
        ),
      ],
    );
    final exams = [
      ExamEntry(
        id: 'e1',
        courseName: '编译原理',
        startDateTime: DateTime(2026, 2, 26, 9, 0),
        endDateTime: DateTime(2026, 2, 26, 11, 0),
        room: '四工 301',
        seat: '12',
      ),
    ];
    final adjustments = [
      // Cancel 编译原理 in week 1, so first occurrence is week 2 (2026-03-02).
      const CourseAdjustment(
        id: 'adj1',
        courseId: 'c1',
        courseName: '编译原理',
        kind: CourseAdjustmentKind.cancel,
        fromWeek: 1,
      ),
    ];

    final now = DateTime(2026, 2, 23, 7, 0);
    final queue = WidgetScheduleEvaluator.buildReminderQueue(
      schedule: schedule,
      baseCourses: schedule.courses,
      adjustments: adjustments,
      exams: exams,
      semesterStart: start,
      totalWeeks: 20,
      reminderSettings: const ReminderSettings(
        courseReminderEnabled: true,
        courseLeadMinutes: 15,
        mutedCourseNames: {'体育'},
        examReminderEnabled: true,
        examDayBeforeEvening: true,
        examLeadMinutes: 60,
      ),
      now: now,
    );

    // 体育 is muted, week 1 编译原理 is cancelled -> 编译原理 in weeks 2-4 + 2 exam reminders!
    expect(queue.any((r) => r.title.contains('体育')), isFalse);
    final courseItems = queue.where((r) => r.kind == 'course').toList();
    expect(courseItems.length, 3);
    final expectedCourseTrigger =
        ScheduleTimeFormat.beijingToUtc(DateTime(2026, 3, 2, 7, 45))
            .millisecondsSinceEpoch;
    expect(courseItems.first.triggerAtEpochMs, expectedCourseTrigger);

    final examItems = queue.where((r) => r.kind == 'exam').toList();
    expect(examItems.length, 2);
    expect(
      examItems[0].triggerAtEpochMs,
      ScheduleTimeFormat.beijingToUtc(DateTime(2026, 2, 25, 20, 0))
          .millisecondsSinceEpoch,
    );
    expect(
      examItems[1].triggerAtEpochMs,
      ScheduleTimeFormat.beijingToUtc(DateTime(2026, 2, 26, 8, 0))
          .millisecondsSinceEpoch,
    );
  });

  test('CourseNotesViewModel persists DDL tasks and BackupService round-trips v2 & v1 payloads', () async {
    SharedPreferences.setMockInitialValues({});
    final vm = CourseNotesViewModel(repository: CourseNotesRepository());
    await vm.initialize();

    await vm.saveNoteMetadata(
      '编译原理',
      noteText: '实验占30%',
      teacherContact: 'prof@njust.edu.cn',
      groupNumber: '123456789',
    );
    await vm.addTodo(
      '编译原理',
      '提交词法分析器',
      dueDate: DateTime(2026, 3, 10),
    );
    expect(vm.coursesWithPendingTodos, {'编译原理'});
    expect(vm.pendingCountFor('编译原理'), 1);

    final todoId = vm.noteFor('编译原理').todos.first.id;
    await vm.toggleTodo('编译原理', todoId);
    expect(vm.coursesWithPendingTodos, isEmpty);

    // Backup round-trip includes courseNotes and reminderSettings.
    final encoded = BackupService.encodeBackup(
      BackupPayload(
        schemaVersion: BackupService.currentSchemaVersion,
        exportedAt: DateTime(2026, 3, 1),
        schedule: const ScheduleResult(semester: '2025-2026-2', courses: []),
        customCourses: const [],
        adjustments: const [],
        scores: const [],
        exams: const [],
        settings: const AppSettings(),
        courseNotes: vm.allNotes,
        reminderSettings: const ReminderSettings(
          courseReminderEnabled: true,
          courseLeadMinutes: 20,
          examReminderEnabled: true,
        ),
      ),
    );
    final decoded = BackupService.decodeBackup(encoded);
    expect(decoded.courseNotes.length, 1);
    expect(decoded.courseNotes.first.groupNumber, '123456789');
    expect(decoded.reminderSettings?.courseReminderEnabled, isTrue);
    expect(decoded.reminderSettings?.courseLeadMinutes, 20);
  });

  testWidgets(
    'CourseDetailSheet DDL flow, SchedulePosterSheet, and ReminderWidgetSettingsPage work cleanly',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);

      final course = CourseBlockData(
        id: 'c_comp',
        name: '编译原理',
        weekday: 2,
        startSection: 1,
        endSection: 2,
        weekSpec: WeekSpec.parse('1-16(周)'),
        classroom: '第四教学楼 201',
        teacher: '张老师',
      );
      await controller.scheduleViewModel.setSchedule(
        ScheduleResult(semester: '2025-2026-2', courses: [course]),
      );

      // 1. CourseDetailSheet adds and toggles todo DDL.
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: MaterialApp(
            home: Scaffold(
              body: CourseDetailSheet(
                coursesAtSlot: [course],
                selectedWeek: 1,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('course_add_todo_btn')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('todo_title_input')),
        '实验一预习报告',
      );
      await tester.tap(find.text('添加'));
      await tester.pumpAndSettle();
      expect(find.text('实验一预习报告'), findsOneWidget);
      expect(controller.courseNotesViewModel.coursesWithPendingTodos, {'编译原理'});

      // 2. SchedulePosterSheet switches share vs lock wallpaper modes without overflow.
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(
            home: Scaffold(
              body: SchedulePosterSheet(selectedWeek: 1),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('导出课表图片 / 壁纸'), findsOneWidget);
      await tester.tap(find.text('锁屏壁纸 (9:20)'));
      await tester.pumpAndSettle();
      expect(find.text('保存到相册'), findsOneWidget);

      // 3. ReminderWidgetSettingsPage toggles reminders & lead minutes.
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(
            home: ReminderWidgetSettingsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('桌面小组件与上课提醒'), findsOneWidget);
      expect(find.text('今日课程与考试 (4×2)'), findsOneWidget);
      expect(find.text('课程与考试迷你卡 (2×2)'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('course_reminder_switch')),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('course_reminder_switch')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('提前20分钟'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('提前20分钟'));
      await tester.pumpAndSettle();

      expect(
        controller.systemIntegrationService.reminderSettings.courseReminderEnabled,
        isTrue,
      );
      expect(
        controller.systemIntegrationService.reminderSettings.courseLeadMinutes,
        20,
      );
    },
  );

  testWidgets(
    'ReminderWidgetSettingsPage shows installed widget badge and opens OEM shortcut permission guide when silent-blocked',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      const channel = MethodChannel('com.junjie.jjyylesson/system_integration');
      var openPermCalls = 0;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'getPermissionStatus':
            return {
              'notificationsGranted': true,
              'exactAlarmGranted': true,
            };
          case 'getWidgetStatus':
            return {
              'pinSupported': true,
              'manufacturer': 'xiaomi',
              'brand': 'redmi',
              'counts': {
                'today_list': 1,
                'next_course': 0,
                'week_overview': 0,
              },
            };
          case 'syncSnapshot':
            return true;
          case 'requestPinWidget':
            // Simulate OEM ROM returning true without launching confirmation dialog.
            return true;
          case 'openAppPermissionSettings':
            openPermCalls++;
            return true;
          default:
            return null;
        }
      });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(
            home: ReminderWidgetSettingsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Installed badge displays for today_list.
      expect(find.text('已在桌面添加 1 个'), findsOneWidget);

      // Tap add widget for next_course; silent block after 750ms opens OEM guide sheet.
      await tester.tap(find.byKey(const ValueKey('pin_widget_next_course')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pumpAndSettle();

      expect(find.text('未弹出系统添加框？2 步解决'), findsOneWidget);
      expect(find.textContaining('小米 HyperOS / MIUI'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('open_shortcut_perm_btn')));
      await tester.pumpAndSettle();
      expect(openPermCalls, 1);
    },
  );

  test('WidgetScheduleEvaluator evaluates todayExams in chronological order', () {
    final start = DateTime(2026, 2, 23);
    final schedule = ScheduleResult(
      semester: '2025-2026-2',
      semesterStartDate: start,
      courses: const [],
    );
    final exams = [
      ExamEntry(
        id: 'afternoon',
        courseName: '计算机网络',
        startDateTime: DateTime(2026, 6, 10, 14, 0),
        endDateTime: DateTime(2026, 6, 10, 16, 0),
      ),
      ExamEntry(
        id: 'tomorrow',
        courseName: '操作系统',
        startDateTime: DateTime(2026, 6, 11, 9, 0),
        endDateTime: DateTime(2026, 6, 11, 11, 0),
      ),
      ExamEntry(
        id: 'morning',
        courseName: '高等数学',
        startDateTime: DateTime(2026, 6, 10, 9, 0),
        endDateTime: DateTime(2026, 6, 10, 11, 0),
      ),
    ];

    final eval = WidgetScheduleEvaluator.evaluateDay(
      schedule: schedule,
      baseCourses: const [],
      adjustments: const [],
      exams: exams,
      semesterStart: start,
      totalWeeks: 20,
      now: DateTime(2026, 6, 10, 12, 0),
    );

    expect(eval.todayExams.map((e) => e.id).toList(), ['morning', 'afternoon']);
    expect(eval.upcomingExams.map((e) => e.id).toList(), ['afternoon', 'tomorrow']);
  });
}
