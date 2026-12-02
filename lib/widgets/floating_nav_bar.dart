import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'liquid_glass.dart';

class NavDestinationItem {
  const NavDestinationItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.selectedIndex,
    required this.destinations,
    required this.onSelect,
    this.itemKeys,
    this.floating = true,
    this.liquidGlass = false,
  });

  final int selectedIndex;
  final List<NavDestinationItem> destinations;
  final ValueChanged<int> onSelect;
  final List<Key?>? itemKeys;
  final bool floating;
  final bool liquidGlass;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (!floating) {
      return NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onSelect,
        destinations: [
          for (final d in destinations)
            NavigationDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selectedIcon),
              label: d.label,
            ),
        ],
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (!liquidGlass) {
      final itemsRow = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(destinations.length, (i) {
            final item = destinations[i];
            final selected = i == selectedIndex;
            final itemKey =
                (itemKeys != null && i < itemKeys!.length) ? itemKeys![i] : null;
            return Expanded(
              child: KeyedSubtree(
                key: itemKey,
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => onSelect(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: selected
                          ? scheme.secondaryContainer
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          selected ? item.selectedIcon : item.icon,
                          size: 20,
                          color: selected
                              ? scheme.onSecondaryContainer
                              : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight:
                                selected ? FontWeight.w600 : FontWeight.w400,
                            color: selected
                                ? scheme.onSecondaryContainer
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      );

      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Material(
            elevation: 4,
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(28),
            child: itemsRow,
          ),
        ),
      );
    }

    final safeIndex = destinations.isEmpty
        ? 0
        : selectedIndex.clamp(0, destinations.length - 1);
    final activeColor = isDark
        ? Color.lerp(scheme.primary, Colors.white, 0.36)!
        : scheme.primary;
    final inactiveColor =
        scheme.onSurface.withValues(alpha: isDark ? 0.72 : 0.66);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: LiquidGlassSurface(
          borderRadius: 34,
          blurSigma: 30,
          accentColor: scheme.primary,
          tintColor: isDark
              ? const Color(0xFF141B28).withValues(alpha: 0.34)
              : Colors.white.withValues(alpha: 0.26),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          child: Material(
            type: MaterialType.transparency,
            child: SizedBox(
              height: 54,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final count =
                      destinations.isEmpty ? 1 : destinations.length;
                  final slotWidth = constraints.maxWidth / count;

                  return Stack(
                    children: [
                      if (destinations.isNotEmpty)
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          left: safeIndex * slotWidth,
                          top: 0,
                          bottom: 0,
                          width: slotWidth,
                          child: _LiquidGlassActiveLens(
                            accentColor: scheme.primary,
                            isDark: isDark,
                          ),
                        ),
                      Row(
                        children: List.generate(destinations.length, (i) {
                          final item = destinations[i];
                          final selected = i == safeIndex;
                          final itemKey =
                              (itemKeys != null && i < itemKeys!.length)
                                  ? itemKeys![i]
                                  : null;
                          return Expanded(
                            child: KeyedSubtree(
                              key: itemKey,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(28),
                                splashColor: Colors.transparent,
                                highlightColor: Colors.transparent,
                                onTap: () {
                                  if (!selected) {
                                    HapticFeedback.selectionClick();
                                  }
                                  onSelect(i);
                                },
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AnimatedScale(
                                        scale: selected ? 1.07 : 1.0,
                                        duration:
                                            const Duration(milliseconds: 220),
                                        curve: Curves.easeOutCubic,
                                        child: Icon(
                                          selected
                                              ? item.selectedIcon
                                              : item.icon,
                                          size: 21,
                                          color: selected
                                              ? activeColor
                                              : inactiveColor,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: selected
                                              ? activeColor
                                              : inactiveColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LiquidGlassActiveLens extends StatelessWidget {
  const _LiquidGlassActiveLens({
    required this.accentColor,
    required this.isDark,
  });

  final Color accentColor;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final gradientColors = isDark
        ? [
            Colors.white.withValues(alpha: 0.24),
            Color.alphaBlend(
              accentColor.withValues(alpha: 0.26),
              Colors.white.withValues(alpha: 0.08),
            ),
          ]
        : [
            Colors.white.withValues(alpha: 0.84),
            Color.alphaBlend(
              accentColor.withValues(alpha: 0.16),
              Colors.white.withValues(alpha: 0.52),
            ),
          ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: gradientColors,
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: isDark ? 0.36 : 0.94),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: accentColor.withValues(alpha: isDark ? 0.24 : 0.15),
              blurRadius: 12,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Align(
          alignment: Alignment.topCenter,
          child: Container(
            margin: const EdgeInsets.fromLTRB(14, 1.5, 14, 0),
            height: 2,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              gradient: LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: 0),
                  Colors.white.withValues(alpha: isDark ? 0.36 : 0.90),
                  Colors.white.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
