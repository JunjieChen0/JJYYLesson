import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/agenda_models.dart';
import '../services/agenda_reminders.dart';
import '../services/pan_download_service.dart';
import '../views/lab_page.dart';
import 'agenda_task_sheet.dart';
import 'course_detail_sheet.dart';
import 'exam_detail_sheet.dart';

Color agendaColor(ColorScheme scheme, AgendaEntry entry) => switch (entry) {
      TaskEntry() => scheme.primary,
      CourseTodoEntry() => scheme.tertiary,
      LabEntry() => scheme.secondary,
      ExamAgendaEntry() => scheme.error,
    };

/// “今天”, “明天” or the date.
String agendaDayLabel(AppLocalizations l10n, DateTime day, DateTime now) {
  final date =
      '${l10n.monthDay(day.month, day.day)} ${l10n.weekdayShort(day.weekday)}';
  return switch (agendaDaysBetween(now, day)) {
    0 => '$date · ${l10n.scheduleToday}',
    1 => '$date · ${l10n.agendaTomorrow}',
    _ => date,
  };
}

String agendaRepeatLabel(AppLocalizations l10n, AgendaRepeat repeat) =>
    switch (repeat) {
      AgendaRepeat.none => l10n.agendaRepeatNone,
      AgendaRepeat.daily => l10n.agendaRepeatDaily,
      AgendaRepeat.weekly => l10n.agendaRepeatWeekly,
      AgendaRepeat.biweekly => l10n.agendaRepeatBiweekly,
    };

/// One line of the agenda; exams have nothing to tick off.
class AgendaEntryTile extends StatelessWidget {
  const AgendaEntryTile({
    super.key,
    required this.entry,
    required this.now,
    this.showDay = false,
  });

  final AgendaEntry entry;
  final DateTime now;

  /// For lists of several days.
  final bool showDay;

  Future<void> _toggle(BuildContext context) async {
    final controller = AppScope.of(context);
    switch (entry) {
      case final TaskEntry task:
        await controller.agendaViewModel.toggleTask(task);
      case CourseTodoEntry(:final course, :final todoId):
        await controller.courseNotesViewModel.toggleTodo(course, todoId);
      case LabEntry(:final deadline):
        await controller.agendaViewModel.toggleLab(deadline);
      case ExamAgendaEntry():
        break;
    }
  }

  Future<void> _open(BuildContext context) async {
    final controller = AppScope.of(context);
    switch (entry) {
      case TaskEntry(:final task):
        await AgendaTaskSheet.show(context, task: task);
      case CourseTodoEntry(:final course):
        final scheduleVm = controller.scheduleViewModel;
        final blocks = scheduleVm.allBaseCourses
            .where((block) => block.name.trim() == course)
            .take(1)
            .toList();
        if (blocks.isEmpty) return;
        await CourseDetailSheet.show(
          context,
          coursesAtSlot: blocks,
          selectedWeek: scheduleVm.selectedWeek,
        );
      case LabEntry():
        if (!PanDownloadService.isSupported) return;
        await Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const LabPage()),
        );
      case ExamAgendaEntry(:final exam):
        await ExamDetailSheet.show(context, exam: exam);
    }
  }

  String _details(AppLocalizations l10n) {
    final due = entry.due;
    final current = entry;
    return [
      if (showDay && due != null) l10n.monthDay(due.month, due.day),
      if (due != null && entry.hasTime) clockText(due),
      switch (current) {
        TaskEntry(:final task) => [
            if (task.repeat != AgendaRepeat.none)
              agendaRepeatLabel(l10n, task.repeat),
            if (task.note.isNotEmpty) task.note,
          ].join(' · '),
        CourseTodoEntry(:final course) => course,
        LabEntry(:final deadline) => '${deadline.course} · '
            '${deadline.isReport ? l10n.agendaLabReport : l10n.agendaLabPreview}',
        ExamAgendaEntry(:final exam) =>
          [l10n.navExams, exam.roomAndSeatText].join(' · '),
      },
    ].where((text) => text.isNotEmpty).join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isOverdue = entry.isOverdueAt(now);
    final details = _details(l10n);
    return InkWell(
      key: ValueKey('agenda_entry_${entry.id}'),
      borderRadius: BorderRadius.circular(12),
      onTap: () => _open(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 44,
              child: entry is ExamAgendaEntry
                  ? Icon(Icons.event_note_outlined, size: 20, color: scheme.error)
                  : Checkbox(
                      value: entry.isDone,
                      activeColor: agendaColor(scheme, entry),
                      side: BorderSide(
                        color: agendaColor(scheme, entry),
                        width: 2,
                      ),
                      semanticLabel: entry.title,
                      onChanged: (_) => _toggle(context),
                    ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      decoration:
                          entry.isDone ? TextDecoration.lineThrough : null,
                      color: entry.isDone ? scheme.onSurfaceVariant : null,
                    ),
                  ),
                  if (details.isNotEmpty)
                    Text(
                      details,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color:
                            isOverdue ? scheme.error : scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}
