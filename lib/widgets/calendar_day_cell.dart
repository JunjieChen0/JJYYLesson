import 'package:material_ui/material_ui.dart';

import '../data/app_type_scale.dart';
import '../services/chinese_calendar_service.dart';
import '../l10n/l10n.dart';

/// 万年历月视图中的单个日期格：公历日 + 农历/节气/节日 + 休/班角标 + 考试与课程标记。
class CalendarDayCell extends StatelessWidget {
  const CalendarDayCell({
    super.key,
    required this.date,
    required this.info,
    required this.inMonth,
    required this.isToday,
    required this.isSelected,
    required this.hasExam,
    required this.hasClass,
    required this.onTap,
  });

  static const double height = 52;
  static const Color restColor = Color(0xFF2E9E5B);
  static const Color workColor = Color(0xFFE08A1E);
  static const double _badgeBand = 6;
  static const double _maxTextScale = 1.2;

  final DateTime date;
  final ChineseDayInfo info;
  final bool inMonth;
  final bool isToday;
  final bool isSelected;
  final bool hasExam;
  final bool hasClass;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isSpecialLabel = info.hasSpecialCellLabel;

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxTextScale,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Opacity(
          opacity: inMonth ? 1 : 0.4,
          child: Container(
            height: height,
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            decoration: BoxDecoration(
              color: isSelected
                  ? scheme.primary
                  : (isToday
                        ? scheme.primaryContainer.withValues(alpha: 0.7)
                        : null),
              borderRadius: BorderRadius.circular(10),
              border: hasExam
                  ? Border.all(
                      color: isSelected ? scheme.errorContainer : scheme.error,
                      width: 1.6,
                    )
                  : null,
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  // 顶部留出角标位置；内容整体按需缩小，避免窄屏/大字体溢出
                  child: Padding(
                    padding: const EdgeInsets.only(top: _badgeBand),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${date.day}',
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.1,
                                fontWeight: isToday || isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: _dayColor(scheme),
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              info.cellLabel,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: AppTypeScale.micro,
                                height: 1.1,
                                fontWeight: isSpecialLabel
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: _labelColor(scheme, isSpecialLabel),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Container(
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                color: hasClass
                                    ? (isSelected
                                          ? scheme.onPrimary
                                          : scheme.primary)
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (info.dayStatus != HolidayDayStatus.none)
                  Positioned(
                    top: 1,
                    right: 2,
                    child: _CornerBadge(
                      text: info.dayStatus == HolidayDayStatus.rest ? context.l10n.dayCell0 : context.l10n.dayCell1,
                      color: info.dayStatus == HolidayDayStatus.rest
                          ? restColor
                          : workColor,
                    ),
                  ),
                if (hasExam)
                  Positioned(
                    top: 1,
                    left: 2,
                    child: _CornerBadge(text: context.l10n.dayCell2, color: scheme.error),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _dayColor(ColorScheme scheme) {
    if (isSelected) return scheme.onPrimary;
    if (info.dayStatus == HolidayDayStatus.rest) return restColor;
    final isWeekend = date.weekday >= DateTime.saturday;
    if (isWeekend && info.dayStatus != HolidayDayStatus.work) {
      return scheme.error.withValues(alpha: 0.85);
    }
    return scheme.onSurface;
  }

  Color _labelColor(ColorScheme scheme, bool isSpecialLabel) {
    if (isSelected) return scheme.onPrimary.withValues(alpha: 0.9);
    if (info.dayStatus == HolidayDayStatus.rest) return restColor;
    if (isSpecialLabel) return scheme.primary;
    return scheme.onSurfaceVariant;
  }
}

class _CornerBadge extends StatelessWidget {
  const _CornerBadge({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: AppTypeScale.micro,
          height: 1.25,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}
