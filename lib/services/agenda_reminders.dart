import '../data/schedule_time_format.dart';
import '../l10n/l10n.dart';
import '../models/agenda.dart';
import '../models/agenda_models.dart';
import 'widget_schedule_evaluator.dart';

/// The alarms for the user's tasks and, if wanted, for other deadlines.
class AgendaReminders {
  const AgendaReminders._();

  static const String launchRoute = 'agenda';

  /// On the evening before a course to-do or a lab report is due.
  static const int _deadlineHour = 20;

  /// How far to look for the next time of a repeated task.
  static const int _farthestDay = 366;

  static List<ScheduledReminderItem> build(
    Agenda agenda, {
    required DateTime now,
    required int horizonDays,
    required bool includesDeadlines,
  }) =>
      [
        for (final task in agenda.tasks) ..._forTask(task, now, horizonDays),
        if (includesDeadlines) ..._forDeadlines(agenda, now),
      ];

  static Iterable<ScheduledReminderItem> _forTask(
    AgendaTask task,
    DateTime now,
    int horizonDays,
  ) sync* {
    final lead = task.remindMinutes;
    if (lead == null) return;
    final first = agendaDay(task.due);
    final isRepeated = task.repeat != AgendaRepeat.none;
    final last = horizonDays + (lead / Duration.minutesPerDay).ceil();
    final start =
        isRepeated && agendaDaysBetween(first, now) > 0 ? now : first;
    var hasNext = false;
    for (var d = 0; d <= (isRepeated ? _farthestDay : 0); d++) {
      final day = DateTime(start.year, start.month, start.day + d);
      // The next time may be far off, and the app might not be opened until
      // then; those after it can wait.
      if (hasNext && agendaDaysBetween(now, day) > last) return;
      if (!task.occursOn(day) || task.isDoneOn(day)) continue;
      final trigger = task.remindAt(day)!;
      if (!trigger.isAfter(now)) continue;
      yield _item(
        id: '${task.id}_${agendaDayKey(day)}',
        trigger: trigger,
        title: task.title,
        body: [
          '${appL10n.monthDay(day.month, day.day)} '
              '${appL10n.weekdayShort(day.weekday)}'
              '${task.hasTime ? ' ${clockText(task.due)}' : ''}',
          if (task.note.isNotEmpty) task.note,
        ].join(' · '),
      );
      hasNext = true;
    }
  }

  static Iterable<ScheduledReminderItem> _forDeadlines(
    Agenda agenda,
    DateTime now,
  ) sync* {
    for (final entry in agenda.deadlines) {
      final due = entry.due;
      if (due == null || entry.isDone) continue;
      final trigger = DateTime(due.year, due.month, due.day - 1, _deadlineHour);
      if (!trigger.isAfter(now)) continue;
      yield _item(
        id: entry.id,
        trigger: trigger,
        title: appL10n.remindDeadlineTitle(entry.title),
        body: switch (entry) {
          CourseTodoEntry(:final course) => course,
          LabEntry(:final deadline) => deadline.course,
          _ => '',
        },
      );
    }
  }

  /// The time is part of the ID: a reminder already shown comes again when its
  /// task is moved.
  static ScheduledReminderItem _item({
    required String id,
    required DateTime trigger,
    required String title,
    required String body,
  }) {
    final epochMs =
        ScheduleTimeFormat.beijingToUtc(trigger).millisecondsSinceEpoch;
    return ScheduledReminderItem(
      id: 'agenda_${id}_$epochMs',
      kind: 'agenda',
      triggerAtEpochMs: epochMs,
      title: title,
      body: body,
      launchRoute: launchRoute,
    );
  }
}

String clockText(DateTime time) => '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';
