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
    this.floating = true,
    this.liquidGlass = false,
  });

  final int selectedIndex;
  final List<NavDestinationItem> destinations;
  final ValueChanged<int> onSelect;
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
            return Expanded(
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
          borderRadius: 32,
          blurSigma: 28,
          accentColor: scheme.primary,
          elevationScale: 1.0,
          tintColor: isDark
              ? const Color(0xFF151C28).withValues(alpha: 0.36)
              : Colors.white.withValues(alpha: 0.40),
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
                          return Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(26),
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
                                      scale: selected ? 1.06 : 1.0,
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
            Colors.white.withValues(alpha: 0.17),
            Color.alphaBlend(
              accentColor.withValues(alpha: 0.16),
              Colors.white.withValues(alpha: 0.06),
            ),
          ]
        : [
            Colors.white.withValues(alpha: 0.72),
            Color.alphaBlend(
              accentColor.withValues(alpha: 0.10),
              Colors.white.withValues(alpha: 0.44),
            ),
          ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(
            begin: const Alignment(-0.4, -1.0),
            end: const Alignment(0.4, 1.0),
            colors: gradientColors,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.055),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
            BoxShadow(
              color: accentColor.withValues(alpha: isDark ? 0.14 : 0.08),
              blurRadius: 12,
            ),
          ],
        ),
        child: CustomPaint(
          foregroundPainter: _ActiveLensRimPainter(
            isDark: isDark,
            accentColor: accentColor,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _ActiveLensRimPainter extends CustomPainter {
  const _ActiveLensRimPainter({
    required this.isDark,
    required this.accentColor,
  });

  final bool isDark;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.45),
      const Radius.circular(25.55),
    );
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0.0, 0.38, 0.68, 1.0],
        colors: isDark
            ? [
                Colors.white.withValues(alpha: 0.30),
                accentColor.withValues(alpha: 0.10),
                Colors.white.withValues(alpha: 0.06),
                Colors.white.withValues(alpha: 0.15),
              ]
            : [
                Colors.white.withValues(alpha: 0.82),
                accentColor.withValues(alpha: 0.14),
                Colors.white.withValues(alpha: 0.14),
                Colors.white.withValues(alpha: 0.42),
              ],
      ).createShader(rect);
    canvas.drawRRect(rrect, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _ActiveLensRimPainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.accentColor != accentColor;
}
