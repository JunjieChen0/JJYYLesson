import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../data/schedule_time_format.dart';
import '../l10n/l10n.dart';
import '../models/exam_entry.dart';
import '../utils/live_clock.dart';
import 'liquid_glass.dart';

/// The way to the exams on the tools page: the next exam with its countdown,
/// or a single line while there is none.
class ExamOverviewCard extends StatelessWidget {
  const ExamOverviewCard({
    super.key,
    required this.liquidGlass,
    required this.onTap,
  });

  final bool liquidGlass;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final vm = AppScope.of(context).examsViewModel;
    return ListenableBuilder(
      listenable: Listenable.merge([vm, liveClock]),
      builder: (context, _) {
        final exams = vm.allExams;
        final scheme = Theme.of(context).colorScheme;
        final isDark = scheme.brightness == Brightness.dark;
        return LiquidGlassCard(
          enabled: liquidGlass,
          margin: EdgeInsets.zero,
          tintColor: exams.isEmpty
              ? null
              : scheme.primaryContainer.withValues(alpha: isDark ? 0.44 : 0.48),
          accentColor: exams.isEmpty ? null : scheme.primary,
          cardColor: exams.isEmpty ? null : scheme.primaryContainer,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: exams.isEmpty
                ? _buildEmpty(context)
                : _buildNext(context, exams.first, exams.length),
          ),
        );
      },
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(Icons.event_note_outlined, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Text(l10n.navExams, style: theme.textTheme.titleSmall),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l10n.examsEmpty,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ),
          Icon(Icons.chevron_right, color: muted),
        ],
      ),
    );
  }

  Widget _buildNext(BuildContext context, ExamEntry exam, int count) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = scheme.onPrimaryContainer;
    final small = theme.textTheme.bodySmall?.copyWith(color: color);
    final start = exam.startDateTime;
    final time = start != null
        ? '${MaterialLocalizations.of(context).formatMediumDate(start)} '
            '${exam.clockRangeText}'
        : exam.timeText.isNotEmpty
            ? exam.timeText
            : l10n.examsTimeTbd;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.examsNext,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(l10n.examsCount(count), style: small),
              Icon(Icons.chevron_right, color: color),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 62, maxWidth: 96),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                decoration: BoxDecoration(
                  color: scheme.surface.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  exam.countdownLabel(ScheduleTimeFormat.nowBeijing()),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exam.courseName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(time, style: small),
                    Text(exam.roomAndSeatText, style: small),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
