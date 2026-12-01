import 'package:flutter/material.dart';

class WeekSelector extends StatelessWidget {
  const WeekSelector({
    super.key,
    required this.selectedWeek,
    required this.currentWeek,
    required this.totalWeeks,
    required this.onSelectWeek,
  });

  final int selectedWeek;
  final int currentWeek;
  final int totalWeeks;
  final ValueChanged<int> onSelectWeek;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        itemCount: totalWeeks,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final week = index + 1;
          final isSelected = week == selectedWeek;
          final isCurrent = week == currentWeek;
          return ChoiceChip(
            label: Text(isCurrent ? '第$week周·本周' : '第$week周'),
            selected: isSelected,
            showCheckmark: false,
            visualDensity: VisualDensity.compact,
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              color: isSelected
                  ? scheme.onPrimaryContainer
                  : (isCurrent ? scheme.primary : scheme.onSurfaceVariant),
            ),
            onSelected: (_) => onSelectWeek(week),
          );
        },
      ),
    );
  }
}
