import 'agenda_models.dart';
import 'course_note.dart';
import 'exam_entry.dart';

/// Everything with a date, whichever part of the app it was entered in.
class Agenda {
  const Agenda({
    this.tasks = const [],
    this.notes = const [],
    this.exams = const [],
    this.labs = const [],
  });

  final List<AgendaTask> tasks;
  final List<CourseNoteData> notes;
  final List<ExamEntry> exams;
  final List<LabDeadline> labs;

  Iterable<CourseTodoEntry> get _todos sync* {
    for (final note in notes) {
      for (final todo in note.todos) {
        yield CourseTodoEntry(
          course: note.courseKey,
          todoId: todo.id,
          title: todo.title,
          due: todo.dueDate,
          isDone: todo.completed,
        );
      }
    }
  }

  /// The course to-dos and what the lab system wants.
  Iterable<AgendaEntry> get deadlines => [
        ..._todos,
        for (final lab in labs) LabEntry(lab),
      ];

  /// All but the tasks.
  Iterable<AgendaEntry> get _fixed => [
        ...deadlines,
        for (final exam in exams) ExamAgendaEntry(exam),
      ];

  /// What is due on [day]: open entries first, each part by time.
  List<AgendaEntry> on(DateTime day) => _sorted([
        for (final task in tasks)
          if (task.occursOn(day)) TaskEntry(task, agendaDay(day)),
        for (final entry in _fixed)
          if (entry.due case final due? when agendaDaysBetween(due, day) == 0)
            entry,
      ]);

  /// What was due before today and is still open. A repeated task is left
  /// out: its next occurrence replaces the one missed.
  List<AgendaEntry> overdue(DateTime now, {int? withinDays}) => _sorted([
        for (final entry in [
          for (final task in tasks)
            if (task.repeat == AgendaRepeat.none)
              TaskEntry(task, agendaDay(task.due)),
          ..._fixed,
        ])
          if (entry.due case final due?
              when agendaDaysBetween(due, now) > 0 &&
                  (withinDays == null ||
                      agendaDaysBetween(due, now) <= withinDays) &&
                  entry.isOverdueAt(now))
            entry,
      ]);

  /// Open course to-dos nobody set a date for.
  List<AgendaEntry> get undated => [
        for (final todo in _todos)
          if (todo.due == null && !todo.isDone) todo,
      ];

  static List<AgendaEntry> _sorted(List<AgendaEntry> entries) {
    int compare(AgendaEntry a, AgendaEntry b) {
      if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
      final byDay = agendaDay(a.due!).compareTo(agendaDay(b.due!));
      if (byDay != 0) return byDay;
      if (a.hasTime != b.hasTime) return a.hasTime ? 1 : -1;
      final byTime = a.hasTime ? a.due!.compareTo(b.due!) : 0;
      return byTime != 0 ? byTime : a.title.compareTo(b.title);
    }

    return [...entries]..sort(compare);
  }
}
