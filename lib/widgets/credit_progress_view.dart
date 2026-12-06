import 'package:material_ui/material_ui.dart';

import '../models/curriculum_progress.dart';
import '../widgets/liquid_glass.dart';
import '../l10n/l10n.dart';

/// Displays 7-category graduation credit completion and editable target plan on ScoresPage.
class CreditProgressView extends StatelessWidget {
  const CreditProgressView({
    super.key,
    required this.summary,
    required this.liquidGlass,
    required this.isDark,
    required this.syncingPlan,
    required this.onImportFromJwc,
    required this.onEditTargets,
  });

  final CurriculumProgressSummary summary;
  final bool liquidGlass;
  final bool isDark;
  final bool syncingPlan;
  final VoidCallback onImportFromJwc;
  final VoidCallback onEditTargets;

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  static const Map<String, Color> _categoryColors = {
    '专业课': Color(0xFF4F46E5),
    '数理基础': Color(0xFF0284C7),
    '实验实践': Color(0xFF0D9488),
    '外语': Color(0xFF7C3AED),
    '思政': Color(0xFFDC2626),
    '通识素质': Color(0xFFD97706),
    '体育': Color(0xFF16A34A),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pct = (summary.overallRatio * 100).clamp(0, 100).toStringAsFixed(1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LiquidGlassCard(
          enabled: liquidGlass,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.creditProgressView7,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            summary.config.syncedFromJwc
                                ? context.l10n.creditProgressView8
                                : context.l10n.creditProgressView9,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$pct%',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 12,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Container(color: scheme.surfaceContainerHighest),
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: summary.projectedRatio,
                          child: Container(
                            color: scheme.primary.withValues(alpha: 0.30),
                          ),
                        ),
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: summary.overallRatio,
                          child: Container(color: scheme.primary),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    _MetricChip(
                      label: context.l10n.creditProgressView10,
                      value:
                          '${_fmt(summary.completedTotalCredits)} / ${_fmt(summary.config.totalRequiredCredits)}',
                      color: scheme.primary,
                    ),
                    _MetricChip(
                      label: context.l10n.creditProgressView11,
                      value: '+${_fmt(summary.inProgressTotalCredits)}',
                      color: scheme.tertiary,
                    ),
                    _MetricChip(
                      label: context.l10n.creditProgressView12,
                      value: _fmt(summary.remainingCredits),
                      color: summary.remainingCredits <= 0
                          ? const Color(0xFF16A34A)
                          : scheme.error,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _NatureBar(
                        title: context.l10n.creditProgressView13,
                        done: summary.completedRequiredCredits,
                        target: summary.config.requiredCourseCredits,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _NatureBar(
                        title: context.l10n.creditProgressView14,
                        done: summary.completedElectiveCredits,
                        target: summary.config.electiveCourseCredits,
                        color: scheme.secondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: syncingPlan ? null : onImportFromJwc,
                      icon: syncingPlan
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.cloud_download_outlined, size: 17),
                      label: Text(context.l10n.creditProgressView15),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: onEditTargets,
                      icon: const Icon(Icons.tune_rounded, size: 17),
                      label: Text(context.l10n.creditProgressView16),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            context.l10n.creditProgressView17(summary.uniquePassedCourseCount, summary.inProgressCourseCount),
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        LiquidGlassCard(
          enabled: liquidGlass,
          child: Column(
            children: [
              for (var i = 0; i < summary.categories.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                _CategoryTile(
                  item: summary.categories[i],
                  accent: _categoryColors[summary.categories[i].category] ??
                      scheme.primary,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            context.l10n.creditProgressView18,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
          ),
        ],
      ),
    );
  }
}

class _NatureBar extends StatelessWidget {
  const _NatureBar({
    required this.title,
    required this.done,
    required this.target,
    required this.color,
  });

  final String title;
  final double done;
  final double target;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ratio = target <= 0 ? 0.0 : (done / target).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: Theme.of(context).textTheme.labelSmall),
            Text(
              '${CreditProgressView._fmt(done)}/${CreditProgressView._fmt(target)}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.item,
    required this.accent,
  });

  final CategoryCreditProgress item;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fmt = CreditProgressView._fmt;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.l10n.courseCategory(item.category),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                item.inProgressCredits > 0
                    ? context.l10n.creditProgressView19(fmt(item.completedCredits), fmt(item.inProgressCredits), fmt(item.targetCredits))
                    : context.l10n.creditProgressView20(fmt(item.completedCredits), fmt(item.targetCredits)),
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 8,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(color: scheme.surfaceContainerHighest),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: item.projectedRatio,
                    child: Container(color: accent.withValues(alpha: 0.30)),
                  ),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: item.completedRatio,
                    child: Container(color: accent),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 5),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                item.inProgressCount > 0
                    ? context.l10n.creditCoursesPassedInProgress(item.completedCount, item.inProgressCount)
                    : context.l10n.creditCoursesPassed(item.completedCount),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              Text(
                item.remainingCredits <= 0
                    ? context.l10n.creditProgressView22
                    : context.l10n.creditProgressView23(fmt(item.remainingCredits)),
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: item.remainingCredits <= 0
                      ? const Color(0xFF16A34A)
                      : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
