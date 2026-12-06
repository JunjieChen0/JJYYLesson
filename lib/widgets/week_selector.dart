import 'package:material_ui/material_ui.dart';

import 'liquid_glass.dart';
import '../l10n/l10n.dart';

class WeekSelector extends StatefulWidget {
  const WeekSelector({
    super.key,
    required this.selectedWeek,
    required this.currentWeek,
    required this.totalWeeks,
    required this.onSelectWeek,
    this.liquidGlass = false,
  });

  final int selectedWeek;
  final int currentWeek;
  final int totalWeeks;
  final ValueChanged<int> onSelectWeek;
  final bool liquidGlass;

  @override
  State<WeekSelector> createState() => _WeekSelectorState();
}

class _WeekSelectorState extends State<WeekSelector> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scrollToSelected(animate: false),
    );
  }

  @override
  void didUpdateWidget(covariant WeekSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedWeek != widget.selectedWeek ||
        oldWidget.totalWeeks != widget.totalWeeks) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _scrollToSelected(animate: true),
      );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToSelected({required bool animate}) {
    if (!mounted || !_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (!pos.hasContentDimensions || pos.maxScrollExtent <= 0) return;

    const itemExtent = 78.0;
    final viewportCenter = pos.viewportDimension / 2;
    final rawOffset =
        (widget.selectedWeek - 1) * itemExtent - viewportCenter + itemExtent / 2;
    final target = rawOffset.clamp(0.0, pos.maxScrollExtent);

    if (animate) {
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    } else {
      _scrollController.jumpTo(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: 44,
      child: ListView.separated(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        itemCount: widget.totalWeeks,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final week = index + 1;
          final isSelected = week == widget.selectedWeek;
          final isCurrent = week == widget.currentWeek;
          final labelText = isCurrent ? context.l10n.weekSelector0(week) : context.l10n.weekSelector1(week);
          final textColor = isSelected
              ? scheme.onPrimaryContainer
              : (isCurrent ? scheme.primary : scheme.onSurfaceVariant);

          if (widget.liquidGlass) {
            return LiquidGlassSurface(
              borderRadius: 18,
              blurSigma: 14,
              enableShadow: isSelected,
              accentColor: isSelected ? scheme.primary : null,
              tintColor: isSelected
                  ? scheme.primaryContainer.withValues(
                      alpha: isDark ? 0.56 : 0.52,
                    )
                  : null, // default thin glass tint
              // 20 chips scroll through here; skip the sheen layers.
              quality: LiquidGlassQuality.reduced,
              child: Semantics(
                button: true,
                selected: isSelected,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => widget.onSelectWeek(week),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Center(
                        child: Text(
                          labelText,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.normal,
                            color: textColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }

          return ChoiceChip(
            label: Text(labelText),
            selected: isSelected,
            showCheckmark: false,
            visualDensity: VisualDensity.compact,
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              color: textColor,
            ),
            onSelected: (_) => widget.onSelectWeek(week),
          );
        },
      ),
    );
  }
}
