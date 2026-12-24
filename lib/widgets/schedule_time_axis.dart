import 'package:material_ui/material_ui.dart';

import '../data/app_type_scale.dart';
import '../data/schedule_time_format.dart';
import 'app_background.dart';

class ScheduleTimeAxis extends StatelessWidget {
  const ScheduleTimeAxis({
    super.key,
    required this.slotHeight,
    required this.breakBandHeight,
    required this.showEndTime,
    this.noonBandHeight,
  });

  /// Axis column width. The time strings ("08:00") need ~51px at the 10px
  /// floor, so a fixed 44px column forced [FittedBox] to shrink them back to
  /// ~8.5px. The column now sizes to its content with 44px as a minimum.
  static const double _minAxisWidth = 44;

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
          constraints: const BoxConstraints(minWidth: _minAxisWidth),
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
                  fontSize: AppTypeScale.body,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                  height: 1.1,
                ),
              ),
              Text(
                sec.start,
                style: TextStyle(
                  fontSize: AppTypeScale.micro,
                  color: scheme.onSurfaceVariant,
                  height: 1.1,
                ),
              ),
              if (showEndTime)
                Text(
                  sec.end,
                  style: TextStyle(
                    fontSize: AppTypeScale.micro,
                    color: scheme.onSurfaceVariant.withValues(alpha: AppBackground.faintTextAlpha(context, 0.8)),
                    height: 1.1,
                  ),
                ),
            ],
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
              constraints: const BoxConstraints(minWidth: _minAxisWidth),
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
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          band.label,
                          style: TextStyle(
                            fontSize: AppTypeScale.caption,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface,
                            height: 1.1,
                          ),
                        ),
                        Text(
                          ScheduleTimeFormat.noonSectionTime.start,
                          style: TextStyle(
                            fontSize: AppTypeScale.micro,
                            color: scheme.onSurfaceVariant,
                            height: 1.1,
                          ),
                        ),
                        if (showEndTime)
                          Text(
                            ScheduleTimeFormat.noonSectionTime.end,
                            style: TextStyle(
                              fontSize: AppTypeScale.micro,
                              color: scheme.onSurfaceVariant
                                  .withValues(alpha: AppBackground.faintTextAlpha(context, 0.8)),
                              height: 1.1,
                            ),
                          ),
                      ],
                    )
                  : Text(
                      band.label,
                      style: TextStyle(
                        fontSize: AppTypeScale.micro,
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
