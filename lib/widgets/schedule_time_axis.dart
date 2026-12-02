import 'package:flutter/material.dart';

import '../data/schedule_time_format.dart';

class ScheduleTimeAxis extends StatelessWidget {
  const ScheduleTimeAxis({
    super.key,
    required this.slotHeight,
    required this.breakBandHeight,
    required this.showEndTime,
    this.noonBandHeight,
  });

  final double slotHeight;
  final double breakBandHeight;
  final bool showEndTime;
  final double? noonBandHeight;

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
          child: FittedBox(
            fit: BoxFit.scaleDown,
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
        ),
      );
      for (final band in ScheduleTimeFormat.breakBands) {
        if (band.afterSection == sec.section) {
          final isNoonBand = band.afterSection == 5;
          final bandHeight = isNoonBand
              ? (noonBandHeight ?? breakBandHeight)
              : breakBandHeight;
          final showExpandedNoonAxis =
              isNoonBand && bandHeight > breakBandHeight;
          children.add(
            Container(
              height: bandHeight,
              width: 44,
              alignment: Alignment.center,
              decoration: showExpandedNoonAxis
                  ? BoxDecoration(
                      color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                      border: Border(
                        bottom: BorderSide(
                          color: scheme.outlineVariant.withValues(alpha: 0.55),
                          width: 1.0,
                        ),
                        right: BorderSide(
                          color: scheme.outlineVariant.withValues(alpha: 0.35),
                          width: 0.5,
                        ),
                      ),
                    )
                  : BoxDecoration(
                      color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                    ),
              child: showExpandedNoonAxis
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            band.label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurface,
                            ),
                          ),
                          Text(
                            ScheduleTimeFormat.noonSectionTime.start,
                            style: TextStyle(
                              fontSize: 9,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          if (showEndTime)
                            Text(
                              ScheduleTimeFormat.noonSectionTime.end,
                              style: TextStyle(
                                fontSize: 8.5,
                                color: scheme.onSurfaceVariant
                                    .withValues(alpha: 0.8),
                              ),
                            ),
                        ],
                      ),
                    )
                  : Text(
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
