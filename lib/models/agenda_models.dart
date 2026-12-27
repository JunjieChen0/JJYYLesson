import 'exam_entry.dart';

/// How often a task comes back.
enum AgendaRepeat {
  none(null),
  daily(1),
  weekly(7),
  biweekly(14);

  const AgendaRepeat(this.days);

  /// The days between two occurrences.
  final int? days;
}

DateTime agendaDay(DateTime time) => DateTime(time.year, time.month, time.day);

/// Calendar days from [from] to [to], whatever the phone's clock changes.
int agendaDaysBetween(DateTime from, DateTime to) =>
    DateTime.utc(to.year, to.month, to.day)
        .difference(DateTime.utc(from.year, from.month, from.day))
        .inDays;

String agendaDayKey(DateTime day) => '${day.year}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// Something the user wants to do, once or again and again.
class AgendaTask {
  const AgendaTask({
    required this.id,
    required this.title,
    this.note = '',
    required this.due,
    this.hasTime = false,
    this.repeat = AgendaRepeat.none,
    this.remindMinutes,
    this.doneDays = const {},
  });

  /// When a task without a time counts from for its reminder.
  static const int allDayHour = 9;

  final String id;
  final String title;
  final String note;

  /// Beijing time; of the first occurrence if it comes back.
  final DateTime due;

  /// Whether the clock time of [due] means something.
  final bool hasTime;
  final AgendaRepeat repeat;

  /// How long before to remind; null for never.
  final int? remindMinutes;

  /// The days, as [agendaDayKey], whose occurrence is done.
  final Set<String> doneDays;

  bool occursOn(DateTime day) {
    final days = agendaDaysBetween(due, day);
    final interval = repeat.days;
    if (interval == null) return days == 0;
    return days >= 0 && days % interval == 0;
  }

  bool isDoneOn(DateTime day) => doneDays.contains(agendaDayKey(day));

  /// When the occurrence on [day] is due.
  DateTime dueOn(DateTime day) => DateTime(
        day.year,
        day.month,
        day.day,
        hasTime ? due.hour : 0,
        hasTime ? due.minute : 0,
      );

  /// When to remind of the occurrence on [day]; null for never.
  DateTime? remindAt(DateTime day) {
    final minutes = remindMinutes;
    if (minutes == null) return null;
    return DateTime(
      day.year,
      day.month,
      day.day,
      hasTime ? due.hour : allDayHour,
      (hasTime ? due.minute : 0) - minutes,
    );
  }

  AgendaTask withDone(DateTime day, {required bool isDone}) {
    final key = agendaDayKey(day);
    return AgendaTask(
      id: id,
      title: title,
      note: note,
      due: due,
      hasTime: hasTime,
      repeat: repeat,
      remindMinutes: remindMinutes,
      doneDays: isDone ? {...doneDays, key} : ({...doneDays}..remove(key)),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'note': note,
        'due': due.toIso8601String(),
        'hasTime': hasTime,
        'repeat': repeat.name,
        'remindMinutes': remindMinutes,
        'doneDays': doneDays.toList()..sort(),
      };

  factory AgendaTask.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final title = (json['title'] as String).trim();
    if (id.isEmpty || title.isEmpty) throw const FormatException();
    return AgendaTask(
      id: id,
      title: title,
      note: json['note'] as String? ?? '',
      due: DateTime.parse(json['due'] as String),
      hasTime: json['hasTime'] as bool? ?? false,
      repeat: AgendaRepeat.values.asNameMap()[json['repeat']] ??
          AgendaRepeat.none,
      remindMinutes: (json['remindMinutes'] as num?)?.toInt(),
      doneDays: {
        for (final day in json['doneDays'] as List<dynamic>? ?? const [])
          day.toString(),
      },
    );
  }
}

/// A date the lab system sets, kept so that it shows without signing in.
class LabDeadline {
  const LabDeadline({
    required this.courseId,
    required this.course,
    required this.name,
    required this.due,
    required this.isReport,
    this.isDone = false,
  });

  /// How the lab system calls the course.
  final String courseId;
  final String course;

  /// The experiment.
  final String name;
  final DateTime due;

  /// For the report after the experiment, not the preview before it.
  final bool isReport;

  /// Ticked off by the user.
  final bool isDone;

  String get id => '$courseId|$name|${isReport ? 'report' : 'preview'}';

  LabDeadline withDone({required bool isDone}) => LabDeadline(
        courseId: courseId,
        course: course,
        name: name,
        due: due,
        isReport: isReport,
        isDone: isDone,
      );

  Map<String, dynamic> toJson() => {
        'courseId': courseId,
        'course': course,
        'name': name,
        'due': agendaDayKey(due),
        'isReport': isReport,
        'isDone': isDone,
      };

  factory LabDeadline.fromJson(Map<String, dynamic> json) => LabDeadline(
        courseId: json['courseId'] as String,
        course: json['course'] as String,
        name: json['name'] as String,
        due: DateTime.parse(json['due'] as String),
        isReport: json['isReport'] as bool,
        isDone: json['isDone'] as bool? ?? false,
      );
}

/// One line of the agenda.
sealed class AgendaEntry {
  const AgendaEntry();

  String get id;
  String get title;

  /// Null for a course to-do without a date.
  DateTime? get due;
  bool get hasTime;
  bool get isDone;

  bool isOverdueAt(DateTime now) {
    final due = this.due;
    if (due == null || isDone) return false;
    return hasTime ? due.isBefore(now) : agendaDaysBetween(due, now) > 0;
  }
}

class TaskEntry extends AgendaEntry {
  const TaskEntry(this.task, this.day);

  final AgendaTask task;

  /// Which occurrence.
  final DateTime day;

  @override
  String get id => '${task.id}_${agendaDayKey(day)}';
  @override
  String get title => task.title;
  @override
  DateTime get due => task.dueOn(day);
  @override
  bool get hasTime => task.hasTime;
  @override
  bool get isDone => task.isDoneOn(day);
}

class CourseTodoEntry extends AgendaEntry {
  const CourseTodoEntry({
    required this.course,
    required this.todoId,
    required this.title,
    required this.due,
    required this.isDone,
  });

  final String course;
  final String todoId;
  @override
  String get id => '${course}_$todoId';
  @override
  final String title;
  @override
  final DateTime? due;
  @override
  bool get hasTime => false;
  @override
  final bool isDone;
}

class ExamAgendaEntry extends AgendaEntry {
  const ExamAgendaEntry(this.exam);

  final ExamEntry exam;

  @override
  String get id => exam.id;
  @override
  String get title => exam.courseName;
  @override
  DateTime? get due => exam.startDateTime;
  @override
  bool get hasTime => true;
  @override
  bool get isDone => false;

  /// An exam is not a duty to catch up on.
  @override
  bool isOverdueAt(DateTime now) => false;
}

class LabEntry extends AgendaEntry {
  const LabEntry(this.deadline);

  final LabDeadline deadline;

  @override
  String get id => deadline.id;
  @override
  String get title => deadline.name;
  @override
  DateTime get due => deadline.due;
  @override
  bool get hasTime => false;
  @override
  bool get isDone => deadline.isDone;

  /// Nobody can hand in a preview once the experiment is over.
  @override
  bool isOverdueAt(DateTime now) =>
      deadline.isReport && super.isOverdueAt(now);
}
