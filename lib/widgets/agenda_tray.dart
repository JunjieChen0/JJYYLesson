import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../models/agenda.dart';
import '../models/agenda_models.dart';
import '../services/agenda_reminders.dart';
import '../views/agenda_page.dart';
import 'agenda_entry_tile.dart';
import 'liquid_glass.dart';

/// What is left to do today, above the timetable; nothing when nothing is.
class AgendaTray extends StatefulWidget {
  const AgendaTray({
    super.key,
    required this.agenda,
    required this.now,
    required this.liquidGlass,
  });

  final Agenda agenda;
  final DateTime now;
  final bool liquidGlass;

  @override
  State<AgendaTray> createState() => _AgendaTrayState();
}

class _AgendaTrayState extends State<AgendaTray> {
  /// Older ones are found on the agenda page.
  static const _overdueDays = 7;
  static const _maxListHeight = 220.0;

  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final now = widget.now;
    final overdue = widget.agenda.overdue(now, withinDays: _overdueDays);
    final today = [
      for (final entry in widget.agenda.on(now))
        if (!entry.isDone &&
            !(entry is ExamAgendaEntry && entry.exam.isFinishedAt(now)))
          entry,
    ];
    final entries = [...overdue, ...today];
    if (entries.isEmpty) return const SizedBox(width: double.infinity);

    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final next = today.firstOrNull ?? entries.first;
    final summary = [
      if (today.isNotEmpty) l10n.agendaTrayToday(today.length),
      if (overdue.isNotEmpty) l10n.agendaTrayOverdue(overdue.length),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      child: LiquidGlassCard(
        key: const ValueKey('agenda_tray'),
        enabled: widget.liquidGlass,
        borderRadius: 14,
        cardColor: scheme.surfaceContainerLow,
        cardShape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: EdgeInsets.zero,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              key: const ValueKey('agenda_tray_header'),
              borderRadius: BorderRadius.circular(14),
              onTap: () => setState(() => _isOpen = !_isOpen),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                child: Row(
                  children: [
                    Icon(
                      Icons.checklist_rounded,
                      size: 18,
                      color: overdue.isEmpty ? scheme.primary : scheme.error,
                    ),
                    const SizedBox(width: 8),
                    Text(summary, style: theme.textTheme.labelLarge),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        next.hasTime
                            ? '${clockText(next.due!)} ${next.title}'
                            : next.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                    Icon(
                      _isOpen
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      size: 20,
                      semanticLabel:
                          _isOpen ? l10n.agendaTrayClose : l10n.agendaTrayOpen,
                    ),
                  ],
                ),
              ),
            ),
            if (_isOpen) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: _maxListHeight),
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  children: [
                    for (final entry in entries)
                      AgendaEntryTile(
                        entry: entry,
                        now: now,
                        showDay: overdue.contains(entry),
                      ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  key: const ValueKey('agenda_tray_all'),
                  onPressed: () => AgendaPage.open(context),
                  child: Text(l10n.agendaTrayAll),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
