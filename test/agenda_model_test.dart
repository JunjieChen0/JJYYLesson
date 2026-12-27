import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/models/agenda.dart';
import 'package:njust_schedule/models/agenda_models.dart';
import 'package:njust_schedule/models/course_note.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/models/lab_models.dart';
import 'package:njust_schedule/models/site_option.dart';
import 'package:njust_schedule/repositories/agenda_repository.dart';
import 'package:njust_schedule/viewmodels/agenda_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

AgendaTask _task(
  String title,
  DateTime due, {
  AgendaRepeat repeat = AgendaRepeat.none,
  bool hasTime = false,
  int? remind,
}) =>
    AgendaTask(
      id: title,
      title: title,
      due: due,
      hasTime: hasTime,
      repeat: repeat,
      remindMinutes: remind,
    );

void main() {
  final now = DateTime(2026, 12, 16, 10);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a task comes back on the right days', () {
    final start = DateTime(2026, 12, 16, 15);
    List<int> days(AgendaRepeat repeat) => [
          for (var d = -14; d <= 28; d++)
            if (_task('a', start, repeat: repeat)
                .occursOn(DateTime(2026, 12, 16 + d)))
              d,
        ];
    expect(days(AgendaRepeat.none), [0]);
    expect(days(AgendaRepeat.daily), [for (var d = 0; d <= 28; d++) d]);
    expect(days(AgendaRepeat.weekly), [0, 7, 14, 21, 28]);
    expect(days(AgendaRepeat.biweekly), [0, 14, 28]);
  });

  test('ticking off one occurrence leaves the others open', () {
    final task = _task('a', now, repeat: AgendaRepeat.weekly)
        .withDone(DateTime(2026, 12, 23), isDone: true);
    expect(task.isDoneOn(DateTime(2026, 12, 16)), isFalse);
    expect(task.isDoneOn(DateTime(2026, 12, 23)), isTrue);
  });

  test('the reminder of an all-day task counts from the morning', () {
    final day = DateTime(2026, 12, 20);
    expect(_task('a', day, remind: 0).remindAt(day), DateTime(2026, 12, 20, 9));
    expect(
      _task('a', day, remind: 1440).remindAt(day),
      DateTime(2026, 12, 19, 9),
    );
    expect(
      _task('a', DateTime(2026, 12, 20, 0, 10), hasTime: true, remind: 30)
          .remindAt(day),
      DateTime(2026, 12, 19, 23, 40),
    );
    expect(_task('a', day).remindAt(day), isNull);
  });

  test('gathers tasks, to-dos, exams and lab reports', () {
    final agenda = Agenda(
      tasks: [
        _task('开会', DateTime(2026, 12, 16, 15), hasTime: true),
        _task('旧任务', DateTime(2026, 12, 14)),
        _task('打卡', DateTime(2026, 12, 1), repeat: AgendaRepeat.daily),
      ],
      notes: [
        CourseNoteData(
          courseKey: '操作系统',
          todos: [
            CourseTodoItem(id: '1', title: '作业', dueDate: DateTime(2026, 12, 16, 23)),
            const CourseTodoItem(id: '2', title: '没有日期'),
            CourseTodoItem(id: '3', title: '很久以前', dueDate: DateTime(2026, 9, 1)),
            CourseTodoItem(
              id: '4',
              title: '做完了',
              dueDate: DateTime(2026, 12, 16),
              completed: true,
            ),
          ],
        ),
      ],
      exams: [
        ExamEntry(
          id: 'e',
          courseName: '高数',
          startDateTime: DateTime(2026, 12, 16, 9),
          endDateTime: DateTime(2026, 12, 16, 11),
        ),
        const ExamEntry(
          id: 'f',
          courseName: '待定',
          startDateTime: null,
          endDateTime: null,
        ),
      ],
      labs: [
        for (final (day, isReport) in [(15, false), (15, true), (16, true)])
          LabDeadline(
            courseId: 'c',
            course: '电路',
            name: '实验$day$isReport',
            due: DateTime(2026, 12, day),
            isReport: isReport,
          ),
      ],
    );
    expect(
      agenda.on(now).map((e) => e.title),
      ['作业', '实验16true', '打卡', '高数', '开会', '做完了'],
    );
    expect(
      agenda.overdue(now).map((e) => e.title),
      ['很久以前', '旧任务', '实验15true'],
    );
    expect(
      agenda.overdue(now, withinDays: 7).map((e) => e.title),
      ['旧任务', '实验15true'],
    );
    expect(agenda.undated.map((e) => e.title), ['没有日期']);
  });

  group('AgendaViewModel', () {
    LabTable<LabTask> table(String course, List<LabTask> rows) => LabTable(
          terms: const [],
          term: '',
          courses: const [
            SiteOption('a', '[未完成][0402]电路:2.5学分8学时'),
            SiteOption('b', '物理'),
          ],
          course: course,
          rows: rows,
        );

    test('keeps tasks and what was ticked off', () async {
      final vm = AgendaViewModel(repository: AgendaRepository());
      await vm.initialize();
      final task = _task('a', now, remind: 30);
      await vm.addTask(task);
      await vm.toggleTask(TaskEntry(task, agendaDay(now)));
      final again = AgendaViewModel(repository: AgendaRepository());
      await again.initialize();
      expect(again.tasks.single.toJson(), vm.tasks.single.toJson());
      expect(again.tasks.single.isDoneOn(now), isTrue);
      await again.deleteTask('a');
      expect(await AgendaRepository().loadTasks(), isEmpty);
    });

    test('takes over the deadlines of the lab system', () async {
      final vm = AgendaViewModel(repository: AgendaRepository());
      const open = LabTask(
        name: '实验一',
        previewDue: '2026-12-20',
        reportDue: '2026-12-27',
      );
      await vm.saveLabTables([
        table('a', const [
          open,
          LabTask(name: '实验二', reportDue: '2026-12-28', state: '完成'),
          LabTask(name: '实验三', reportDue: '待定'),
        ]),
        table('b', const [LabTask(name: '光学', reportDue: '2026-12-29')]),
      ]);
      expect(vm.labs.map((l) => '${l.course}${l.name}${l.isReport}'),
          ['电路实验一false', '电路实验一true', '物理光学true']);

      await vm.toggleLab(vm.labs[1]);
      await vm.saveLabTable(table('a', const [open]));
      expect({for (final l in vm.labs) l.id: l.isDone}, {
        'b|光学|report': false,
        'a|实验一|preview': false,
        'a|实验一|report': true,
      });
    });

    test('demo tasks never reach the disk', () async {
      final task = _task('mine', now);
      await AgendaRepository().saveTasks([task]);
      final vm = AgendaViewModel(repository: AgendaRepository())
        ..setDemoTasksInMemory([_task('demo', now)]);
      await vm.addTask(_task('x', now));
      expect(vm.tasks, hasLength(2));
      await vm.initialize();
      expect(vm.tasks.single.id, 'mine');
    });
  });
}
