import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../data/schedule_time_format.dart';
import '../l10n/l10n.dart';
import '../models/agenda_models.dart';
import '../services/agenda_phrase_parser.dart';
import '../services/agenda_reminders.dart';
import '../viewmodels/agenda_view_model.dart';
import 'agenda_entry_tile.dart';

const int _dayMinutes = 24 * 60;

String agendaReminderLabel(
  AppLocalizations l10n,
  int? minutes, {
  required bool hasTime,
}) {
  if (minutes == null) return l10n.agendaRemindNone;
  final text = switch (minutes) {
    0 => hasTime ? l10n.agendaRemindOnTime : l10n.agendaRemindSameDay,
    _ when minutes % _dayMinutes == 0 =>
      l10n.agendaRemindDays(minutes ~/ _dayMinutes),
    _ when minutes % 60 == 0 => l10n.agendaRemindHours(minutes ~/ 60),
    _ => l10n.agendaRemindMinutes(minutes),
  };
  return hasTime ? text : '$text ${AgendaTask.allDayHour}:00';
}

/// A reminder that suits a task with or without a time.
int? fittingReminder(int? minutes, {required bool hasTime}) =>
    minutes == null || hasTime ? minutes : minutes - minutes % _dayMinutes;

/// The task the line describes. Without a wish of its own it reminds half an
/// hour before, or right on time when that has passed.
AgendaTask taskFromPhrase(
  AgendaPhrase phrase, {
  required DateTime now,
  required bool canRemind,
}) {
  const usual = 30;
  final hasTime = phrase.time != null;
  final minutesLeft =
      ScheduleTimeFormat.beijingDifference(phrase.due, now).inMinutes;
  final reminder = phrase.remindMinutes ??
      (hasTime && (phrase.repeat != AgendaRepeat.none || minutesLeft > usual)
          ? usual
          : 0);
  return AgendaTask(
    id: 'task_${DateTime.now().microsecondsSinceEpoch}',
    title: phrase.title,
    due: phrase.due,
    hasTime: hasTime,
    repeat: phrase.repeat,
    remindMinutes:
        canRemind ? fittingReminder(reminder, hasTime: hasTime) : null,
  );
}

/// Asks for what reminders need and is missing.
Future<void> ensureAgendaReminders(BuildContext context) async {
  final service = AppScope.of(context).systemIntegrationService;
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  final status = await service.getPermissionStatus();
  if (!status.notificationsGranted) {
    await service.requestNotificationPermission();
  }
  if (status.exactAlarmGranted) return;
  messenger.showSnackBar(
    SnackBar(
      content: Text(l10n.agendaExactAlarmHint),
      persist: false,
      action: SnackBarAction(
        label: l10n.remind41,
        onPressed: service.openExactAlarmSettings,
      ),
    ),
  );
}

/// Edits a task, or a new one that starts as [task].
class AgendaTaskSheet extends StatefulWidget {
  const AgendaTaskSheet({super.key, required this.task, this.isNew = false});

  final AgendaTask task;
  final bool isNew;

  /// The saved task; null when nothing was saved.
  static Future<AgendaTask?> show(
    BuildContext context, {
    required AgendaTask task,
    bool isNew = false,
  }) async {
    final saved = await showModalBottomSheet<AgendaTask>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => AgendaTaskSheet(task: task, isNew: isNew),
    );
    if (saved?.remindMinutes != null && context.mounted) {
      await ensureAgendaReminders(context);
    }
    return saved;
  }

  @override
  State<AgendaTaskSheet> createState() => _AgendaTaskSheetState();
}

class _AgendaTaskSheetState extends State<AgendaTaskSheet> {
  late final _title = TextEditingController(text: widget.task.title);
  late final _note = TextEditingController(text: widget.task.note);
  late DateTime _due = widget.task.due;
  late bool _hasTime = widget.task.hasTime;
  late AgendaRepeat _repeat = widget.task.repeat;
  late int? _remindMinutes = widget.task.remindMinutes;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDay() async {
    final day = await showDatePicker(
      context: context,
      initialDate: _due,
      firstDate: DateTime(_due.year - 1),
      lastDate: DateTime(_due.year + 5, 12, 31),
    );
    if (day == null || !mounted) return;
    setState(
      () => _due =
          DateTime(day.year, day.month, day.day, _due.hour, _due.minute),
    );
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _hasTime
          ? TimeOfDay.fromDateTime(_due)
          : const TimeOfDay(hour: 12, minute: 0),
    );
    if (time == null || !mounted) return;
    setState(() {
      _due =
          DateTime(_due.year, _due.month, _due.day, time.hour, time.minute);
      _hasTime = true;
    });
  }

  void _clearTime() => setState(() {
        _hasTime = false;
        _remindMinutes = fittingReminder(_remindMinutes, hasTime: false);
      });

  /// Set once the sheet is on its way out, so that a second tap does nothing.
  bool _isDone = false;

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty || _isDone) return;
    _isDone = true;
    final agendaVm = AppScope.of(context).agendaViewModel;
    final navigator = Navigator.of(context);
    final task = AgendaTask(
      id: widget.task.id,
      title: title,
      note: _note.text.trim(),
      due: _due,
      hasTime: _hasTime,
      repeat: _repeat,
      remindMinutes: _remindMinutes,
      doneDays: widget.task.doneDays,
    );
    await (widget.isNew ? agendaVm.addTask(task) : agendaVm.updateTask(task));
    navigator.pop(task);
  }

  Future<void> _delete() async {
    if (_isDone) return;
    _isDone = true;
    final AgendaViewModel agendaVm = AppScope.of(context).agendaViewModel;
    final loginVm = AppScope.of(context).loginViewModel;
    (bool, String) owner() => (loginVm.isDemoMode, loginVm.lastStudentId);
    final deletedFrom = owner();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final l10n = context.l10n;
    await agendaVm.deleteTask(widget.task.id);
    navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.agendaDeleted(widget.task.title)),
          persist: false,
          action: SnackBarAction(
            label: l10n.agendaUndo,
            onPressed: () {
              // Outlives the page, and so the demo mode or the account.
              if (owner() == deletedFrom) agendaVm.addTask(widget.task);
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canRemind =
        AppScope.of(context).systemIntegrationService.supportsReminders;
    final reminders = <int?>{
      null,
      0,
      if (_hasTime) ...[10, 30, 60],
      _dayMinutes,
      _remindMinutes,
    };
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const ValueKey('agenda_title_field'),
              controller: _title,
              autofocus: widget.isNew && _title.text.isEmpty,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(labelText: l10n.agendaTitleLabel),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _note,
              minLines: 1,
              maxLines: 3,
              decoration: InputDecoration(labelText: l10n.agendaNoteLabel),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                ActionChip(
                  key: const ValueKey('agenda_pick_day'),
                  avatar: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text(
                    agendaDayLabel(
                      l10n,
                      _due,
                      ScheduleTimeFormat.nowBeijing(),
                    ),
                  ),
                  onPressed: _pickDay,
                ),
                InputChip(
                  key: const ValueKey('agenda_pick_time'),
                  avatar: const Icon(Icons.schedule_rounded, size: 18),
                  label: Text(_hasTime ? clockText(_due) : l10n.agendaAllDay),
                  onPressed: _pickTime,
                  onDeleted: _hasTime ? _clearTime : null,
                  deleteButtonTooltipMessage: l10n.agendaAllDay,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              l10n.agendaRepeatLabel,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final repeat in AgendaRepeat.values)
                  ChoiceChip(
                    label: Text(agendaRepeatLabel(l10n, repeat)),
                    selected: repeat == _repeat,
                    onSelected: (_) => setState(() => _repeat = repeat),
                  ),
              ],
            ),
            if (canRemind) ...[
              const SizedBox(height: 12),
              Text(
                l10n.agendaRemindLabel,
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final minutes in reminders)
                    ChoiceChip(
                      label: Text(
                        agendaReminderLabel(l10n, minutes, hasTime: _hasTime),
                      ),
                      selected: minutes == _remindMinutes,
                      onSelected: (_) =>
                          setState(() => _remindMinutes = minutes),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                if (!widget.isNew)
                  TextButton.icon(
                    key: const ValueKey('agenda_delete_btn'),
                    onPressed: _delete,
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: Text(l10n.agendaDelete),
                  ),
                const Spacer(),
                ListenableBuilder(
                  listenable: _title,
                  builder: (context, _) => FilledButton(
                    key: const ValueKey('agenda_save_btn'),
                    onPressed: _title.text.trim().isEmpty ? null : _save,
                    child: Text(l10n.agendaSave),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
