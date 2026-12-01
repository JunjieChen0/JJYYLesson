import 'package:flutter/material.dart';

import '../data/schedule_time_format.dart';

class ScheduleTimeAxis extends StatelessWidget {
  const ScheduleTimeAxis({
    super.key,
    required this.slotHeight,
    required this.breakBandHeight,
    required this.showEndTime,
  });

  final double slotHeight;
  final double breakBandHeight;
  final bool showEndTime;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final children = <Widget>[];
    for (final sec in ScheduleTimeFormat.sections) {
      children.add(
        Container(
          height: slotHeight,
          width: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: scheme.outlineVariant.withValues(
                  alpha: (sec.section == 3 || sec.section == 7) ? 0.55 : 0.35,
                ),
                width: (sec.section == 3 || sec.section == 7) ? 1.0 : 0.5,
              ),
              right: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.35),
                width: 0.5,
              ),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${sec.section}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
              Text(
                sec.start,
                style: TextStyle(
                  fontSize: 9,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (showEndTime)
                Text(
                  sec.end,
                  style: TextStyle(
                    fontSize: 8.5,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
                  ),
                ),
            ],
          ),
        ),
      );
      for (final band in ScheduleTimeFormat.breakBands) {
        if (band.afterSection == sec.section) {
          children.add(
            Container(
              height: breakBandHeight,
              width: 44,
              alignment: Alignment.center,
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
              child: Text(
                band.label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          );
        }
      }
    }
    return Column(children: children);
  }
}
