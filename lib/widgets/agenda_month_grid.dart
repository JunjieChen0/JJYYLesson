import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../models/agenda.dart';
import '../models/agenda_models.dart';
import 'agenda_entry_tile.dart';

/// The weeks of a month with a dot for each open entry.
class AgendaMonthGrid extends StatelessWidget {
  const AgendaMonthGrid({
    super.key,
    required this.agenda,
    required this.selected,
    required this.today,
    required this.onSelected,
  });

  static const _maxDots = 3;
  static const _cellHeight = 48.0;
  static const _maxTextScale = 1.3;

  final Agenda agenda;

  /// Its month is on show.
  final DateTime selected;
  final DateTime today;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final first = DateTime(selected.year, selected.month);
    final leading = first.weekday - 1;
    final days = DateTime(selected.year, selected.month + 1, 0).day;
    final weeks = ((leading + days) / 7).ceil();
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxTextScale,
      child: Column(
        children: [
          Row(
            children: [
              for (var weekday = 1; weekday <= 7; weekday++)
                Expanded(
                  child: Text(
                    l10n.weekdayChip(weekday),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var week = 0; week < weeks; week++)
            Row(
              children: [
                for (var column = 0; column < 7; column++)
                  Expanded(
                    child: _buildCell(
                      context,
                      DateTime(
                        first.year,
                        first.month,
                        week * 7 + column + 1 - leading,
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildCell(BuildContext context, DateTime day) {
    final scheme = Theme.of(context).colorScheme;
    final isSelected = agendaDaysBetween(day, selected) == 0;
    final isToday = agendaDaysBetween(day, today) == 0;
    final open = agenda.on(day).where((entry) => !entry.isDone).toList();
    final l10n = context.l10n;
    return Semantics(
      button: true,
      selected: isSelected,
      label: '${l10n.monthDay(day.month, day.day)} '
          '${l10n.agendaTrayToday(open.length)}',
      excludeSemantics: true,
      onTap: () => onSelected(day),
      child: InkWell(
        key: ValueKey('agenda_day_${agendaDayKey(day)}'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => onSelected(day),
        child: Opacity(
          opacity: day.month == selected.month ? 1 : 0.4,
          child: Container(
            height: _cellHeight,
            margin: const EdgeInsets.all(1),
            decoration: BoxDecoration(
              color: isSelected
                  ? scheme.primary
                  : isToday
                      ? scheme.primaryContainer
                      : null,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${day.day}',
                    style: TextStyle(
                      fontWeight: isToday ? FontWeight.bold : null,
                      color: isSelected ? scheme.onPrimary : scheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final entry in open.take(_maxDots))
                      Container(
                        width: 5,
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? scheme.onPrimary
                              : agendaColor(scheme, entry),
                        ),
                      ),
                    if (open.isEmpty) const SizedBox(height: 5),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
