import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../data/schedule_time_format.dart';
import '../l10n/l10n.dart';
import '../models/agenda_models.dart';
import '../services/agenda_phrase_parser.dart';
import '../services/agenda_reminders.dart';
import 'agenda_entry_tile.dart';
import 'agenda_task_sheet.dart';

/// Turns a line like “明天下午3点 交实验报告” into a task and shows meanwhile what
/// it understood.
class AgendaQuickAdd extends StatefulWidget {
  const AgendaQuickAdd({super.key, required this.day, required this.onAdded});

  /// For lines without a date.
  final DateTime day;
  final ValueChanged<AgendaTask> onAdded;

  @override
  State<AgendaQuickAdd> createState() => _AgendaQuickAddState();
}

class _AgendaQuickAddState extends State<AgendaQuickAdd> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  AgendaTask _read() {
    final now = ScheduleTimeFormat.nowBeijing();
    return taskFromPhrase(
      parseAgendaPhrase(_text.text, now: now, fallbackDay: widget.day),
      now: now,
      canRemind:
          AppScope.of(context).systemIntegrationService.supportsReminders,
    );
  }

  Future<void> _add() async {
    if (_text.text.trim().isEmpty) return;
    final task = _read();
    // At once, so that a second tap finds nothing to add.
    _text.clear();
    await AppScope.of(context).agendaViewModel.addTask(task);
    if (!mounted) return;
    _finish(task);
    if (task.remindMinutes != null) await ensureAgendaReminders(context);
  }

  Future<void> _edit() async {
    final text = _text.text.trim();
    final task = text.isEmpty
        ? AgendaTask(id: _read().id, title: '', due: agendaDay(widget.day))
        : _read();
    final saved =
        await AgendaTaskSheet.show(context, task: task, isNew: true);
    if (saved != null && mounted) _finish(saved);
  }

  void _finish(AgendaTask task) {
    _text.clear();
    FocusScope.of(context).unfocus();
    widget.onAdded(task);
  }

  String _summary(AppLocalizations l10n, AgendaTask task) => [
        agendaDayLabel(l10n, task.due, ScheduleTimeFormat.nowBeijing()),
        if (task.hasTime) clockText(task.due),
        if (task.repeat != AgendaRepeat.none)
          agendaRepeatLabel(l10n, task.repeat),
        if (task.remindMinutes case final minutes?)
          agendaReminderLabel(l10n, minutes, hasTime: task.hasTime),
      ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainer.withValues(alpha: 0.92),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: ListenableBuilder(
            listenable: _text,
            builder: (context, _) {
              final task = _text.text.trim().isEmpty ? null : _read();
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (task != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6, right: 8),
                      child: Text.rich(
                        key: const ValueKey('agenda_quick_preview'),
                        TextSpan(
                          text: '${_summary(l10n, task)}\n',
                          style: TextStyle(color: scheme.primary),
                          children: [
                            TextSpan(
                              text: task.title,
                              style: TextStyle(color: scheme.onSurface),
                            ),
                          ],
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('agenda_quick_field'),
                          controller: _text,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _add(),
                          decoration: InputDecoration(
                            hintText: l10n.agendaQuickHint,
                            isDense: true,
                          ),
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('agenda_quick_edit'),
                        tooltip: l10n.agendaEditDetails,
                        onPressed: _edit,
                        icon: const Icon(Icons.tune_rounded),
                      ),
                      IconButton.filled(
                        key: const ValueKey('agenda_quick_add'),
                        tooltip: l10n.agendaAdd,
                        onPressed: task == null ? null : _add,
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
