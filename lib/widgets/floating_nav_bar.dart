import 'package:flutter/material.dart';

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
                  color: !liquidGlass
                      ? (selected
                          ? scheme.secondaryContainer
                          : Colors.transparent)
                      : null,
                  gradient: liquidGlass && selected
                      ? LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            scheme.primary.withValues(
                              alpha: isDark ? 0.36 : 0.24,
                            ),
                            scheme.secondaryContainer.withValues(
                              alpha: isDark ? 0.42 : 0.62,
                            ),
                          ],
                        )
                      : null,
                  border: liquidGlass && selected
                      ? Border.all(
                          color: Colors.white.withValues(
                            alpha: isDark ? 0.24 : 0.80,
                          ),
                          width: 0.9,
                        )
                      : null,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      selected ? item.selectedIcon : item.icon,
                      size: 20,
                      color: selected
                          ? (liquidGlass
                              ? scheme.primary
                              : scheme.onSecondaryContainer)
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
                            ? (liquidGlass
                                ? scheme.primary
                                : scheme.onSecondaryContainer)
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
        child: liquidGlass
            ? LiquidGlassSurface(
                borderRadius: 30,
                blurSigma: 22,
                tintColor: scheme.surface.withValues(alpha: isDark ? 0.42 : 0.56),
                child: Material(
                  type: MaterialType.transparency,
                  child: itemsRow,
                ),
              )
            : Material(
                elevation: 4,
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(28),
                child: itemsRow,
              ),
      ),
    );
  }
}
