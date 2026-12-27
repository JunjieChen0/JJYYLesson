import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/data/schedule_time_format.dart';
import 'package:njust_schedule/models/agenda.dart';
import 'package:njust_schedule/models/agenda_models.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/models/course_note.dart';
import 'package:njust_schedule/models/reminder_settings.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/services/backup_service.dart';
import 'package:njust_schedule/services/widget_schedule_evaluator.dart';
import 'package:njust_schedule/views/backup_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final now = DateTime(2026, 12, 16, 10);

  AgendaTask task(
    String title,
    DateTime due, {
    int? remind = 0,
    AgendaRepeat repeat = AgendaRepeat.none,
  }) =>
      AgendaTask(
        id: title,
        title: title,
        note: '带电脑',
        due: due,
        hasTime: true,
        repeat: repeat,
        remindMinutes: remind,
      );

  List<Map<String, dynamic>> remindersOf(
    Agenda agenda, {
    ReminderSettings settings = const ReminderSettings(),
  }) =>
      (WidgetScheduleEvaluator.buildSnapshotPayload(
        schedule: const ScheduleResult(semester: '', courses: []),
        baseCourses: const [],
        adjustments: const [],
        exams: const [],
        settings: const AppSettings(),
        reminderSettings: settings,
        coursesWithPendingTodos: const {},
        agenda: agenda,
        now: now,
      )['reminders'] as List)
          .cast<Map<String, dynamic>>();

  int epochOf(DateTime beijing) =>
      ScheduleTimeFormat.beijingToUtc(beijing).millisecondsSinceEpoch;

  test('a repeated task far ahead still rings', () {
    final reminders = remindersOf(
      Agenda(
        tasks: [
          task('开学组会', DateTime(2027, 3, 1, 19), repeat: AgendaRepeat.weekly),
          task(
            '提前很久',
            DateTime(2026, 12, 16, 9),
            repeat: AgendaRepeat.weekly,
            remind: 31 * 24 * 60,
          ),
        ],
      ),
    );
    final titles = [for (final r in reminders) r['title']];
    expect(titles, contains('开学组会'));
    expect(titles, contains('提前很久'));

    // Done ahead for the first time, it rings for the second.
    final next = remindersOf(
      Agenda(
        tasks: [
          task('开学组会', DateTime(2027, 3, 1, 19), repeat: AgendaRepeat.weekly)
              .withDone(DateTime(2027, 3, 1), isDone: true),
        ],
      ),
    );
    expect(next.single['id'], contains(agendaDayKey(DateTime(2027, 3, 8))));

    // The same at the end of the days looked at.
    final last = remindersOf(
      Agenda(
        tasks: [
          task('组会', DateTime(2027, 1, 13, 19), repeat: AgendaRepeat.weekly)
              .withDone(DateTime(2027, 1, 13), isDone: true),
        ],
      ),
    );
    expect(last.single['id'], contains(agendaDayKey(DateTime(2027, 1, 20))));
  });

  test('a task rings at the time it was given', () {
    final reminders = remindersOf(
      Agenda(
        tasks: [
          task('开会', DateTime(2026, 12, 17, 15), remind: 30),
          task('明年的', DateTime(2027, 6, 1, 8)),
          task('刚过', DateTime(2026, 12, 16, 10, 20), remind: 30),
          task('不提醒', DateTime(2026, 12, 18, 8), remind: null),
          task('做完了', DateTime(2026, 12, 19, 8))
              .withDone(DateTime(2026, 12, 19), isDone: true),
        ],
      ),
    );
    expect(reminders.map((r) => r['title']), ['开会', '明年的']);
    expect(
      reminders.first['triggerAtEpochMs'],
      epochOf(DateTime(2026, 12, 17, 14, 30)),
    );
    expect(reminders.first['body'], '12月17日 周四 15:00 · 带电脑');
    expect(reminders.first['kind'], 'agenda');
    expect(reminders.first['launchRoute'], 'agenda');
  });

  test('a repeated task rings each time it is not done', () {
    final weekly =
        task('周会', DateTime(2026, 12, 9, 15), repeat: AgendaRepeat.weekly)
            .withDone(DateTime(2026, 12, 23), isDone: true);
    expect(
      remindersOf(Agenda(tasks: [weekly])).map((r) => r['triggerAtEpochMs']),
      [
        for (final (month, day) in [(12, 16), (12, 30)])
          epochOf(DateTime(2026, month, day, 15)),
        for (final day in [6, 13]) epochOf(DateTime(2027, 1, day, 15)),
      ],
    );
  });

  test('a moved task rings again', () {
    String idAt(int hour) => remindersOf(
          Agenda(tasks: [task('a', DateTime(2026, 12, 16, hour))]),
        ).single['id'] as String;
    expect(idAt(15), isNot(idAt(16)));
  });

  test('other deadlines ring the evening before, if wanted', () {
    final agenda = Agenda(
      notes: [
        CourseNoteData(
          courseKey: '操作系统',
          todos: [
            CourseTodoItem(id: '1', title: '作业', dueDate: DateTime(2026, 12, 18)),
            CourseTodoItem(
              id: '2',
              title: '完成的',
              dueDate: DateTime(2026, 12, 18),
              completed: true,
            ),
            const CourseTodoItem(id: '3', title: '没有日期'),
          ],
        ),
      ],
      labs: [
        LabDeadline(
          courseId: 'c',
          course: '电路',
          name: '实验一',
          due: DateTime(2026, 12, 20),
          isReport: true,
        ),
      ],
    );
    expect(remindersOf(agenda), isEmpty);
    final reminders = remindersOf(
      agenda,
      settings: ReminderSettings.fromJson(
        const ReminderSettings(deadlineReminderEnabled: true).toJson(),
      ),
    );
    expect(
      [for (final r in reminders) '${r['title']}|${r['body']}'],
      ['明天截止：作业|操作系统', '明天截止：实验一|电路'],
    );
    expect(
      reminders.first['triggerAtEpochMs'],
      epochOf(DateTime(2026, 12, 17, 20)),
    );
  });

  group('backups', () {
    BackupPayload payload(List<AgendaTask>? tasks) => BackupPayload(
          schemaVersion: BackupService.currentSchemaVersion,
          exportedAt: now,
          schedule: null,
          customCourses: const [],
          adjustments: const [],
          scores: const [],
          exams: const [],
          settings: const AppSettings(),
          agendaTasks: tasks,
        );

    test('bring the tasks back; older ones leave them alone', () async {
      SharedPreferences.setMockInitialValues({});
      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);
      final vm = controller.agendaViewModel;
      await vm.addTask(task('手机上的', now));

      final old = BackupService.decodeBackup(
        BackupService.encodeBackup(payload(null)),
      );
      expect(old.agendaTasks, isNull);
      await BackupPage.applyRestoredPayload(controller, old);
      expect(vm.tasks.single.title, '手机上的');

      final backup = BackupService.decodeBackup(
        BackupService.encodeBackup(payload([task('备份里的', now)])),
      );
      await BackupPage.applyRestoredPayload(controller, backup);
      expect(vm.tasks.single.title, '备份里的');
      await vm.initialize();
      expect(vm.tasks.single.title, '备份里的');
      final prefs = BackupService.prepareRestorePrefsMap(
        backup,
        preservedProxyBaseUrl: '',
      );
      expect(jsonDecode(prefs['njust_agenda_tasks_v1']!), hasLength(1));
    });

    test('demo mode and leaving the account treat tasks as data', () async {
      SharedPreferences.setMockInitialValues({});
      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);
      final vm = controller.agendaViewModel;
      await vm.addTask(task('我的', now));
      await controller.loginViewModel.enterDemoMode();
      expect(vm.tasks.map((t) => t.title), isNot(contains('我的')));
      await controller.loginViewModel.logout();
      expect(vm.tasks.single.title, '我的');
      await controller.loginViewModel.logout(clearCachedData: true);
      expect(vm.tasks, isEmpty);
    });
  });
}
