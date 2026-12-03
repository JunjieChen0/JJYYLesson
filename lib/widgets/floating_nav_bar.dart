import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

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
            final itemKey = (itemKeys != null && i < itemKeys!.length)
                ? itemKeys![i]
                : null;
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
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.w400,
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
            child: _NavScrubArea(
              count: destinations.length,
              selectedIndex: selectedIndex,
              onSelect: onSelect,
              horizontalInset: 8,
              child: itemsRow,
            ),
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
    final inactiveColor = scheme.onSurface.withValues(
      alpha: isDark ? 0.72 : 0.66,
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: LiquidGlassSurface(
          borderRadius: 34,
          blurSigma: 30,
          accentColor: scheme.primary,
          tintColor: isDark
              ? const Color(0xFF1C1C1E).withValues(alpha: 0.40)
              : Colors.white.withValues(alpha: 0.20),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          child: Material(
            type: MaterialType.transparency,
            child: SizedBox(
              height: 54,
              child: _NavScrubArea(
                count: destinations.length,
                selectedIndex: safeIndex,
                onSelect: onSelect,
                horizontalInset: 0,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final count = destinations.isEmpty
                        ? 1
                        : destinations.length;
                    final slotWidth = constraints.maxWidth / count;

                    return Stack(
                      children: [
                        if (destinations.isNotEmpty)
                          _SlidingGlassLens(
                            index: safeIndex,
                            slotWidth: slotWidth,
                            totalWidth: constraints.maxWidth,
                            accentColor: scheme.primary,
                            isDark: isDark,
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
                                  child: _PressScale(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AnimatedScale(
                                          scale: selected ? 1.07 : 1.0,
                                          duration: const Duration(
                                            milliseconds: 220,
                                          ),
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
      ),
    );
  }
}

/// 在导航栏上左右滑动时，选中项跟随手指所在的条目切换。
class _NavScrubArea extends StatelessWidget {
  const _NavScrubArea({
    required this.count,
    required this.selectedIndex,
    required this.onSelect,
    required this.horizontalInset,
    required this.child,
  });

  final int count;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final double horizontalInset;
  final Widget child;

  void _selectAt(BuildContext context, double dx) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || count == 0) return;
    final usable = box.size.width - horizontalInset * 2;
    if (usable <= 0) return;
    final idx = ((dx - horizontalInset) / usable * count).floor().clamp(
      0,
      count - 1,
    );
    if (idx == selectedIndex) return;
    HapticFeedback.selectionClick();
    onSelect(idx);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (d) => _selectAt(context, d.localPosition.dx),
      onHorizontalDragUpdate: (d) => _selectAt(context, d.localPosition.dx),
      child: child,
    );
  }
}

/// Selection lens that slides like a liquid droplet: it stretches along the
/// travel direction mid-flight and settles back to its slot (iOS 26 tab bar).
class _SlidingGlassLens extends StatefulWidget {
  const _SlidingGlassLens({
    required this.index,
    required this.slotWidth,
    required this.totalWidth,
    required this.accentColor,
    required this.isDark,
  });

  final int index;
  final double slotWidth;
  final double totalWidth;
  final Color accentColor;
  final bool isDark;

  @override
  State<_SlidingGlassLens> createState() => _SlidingGlassLensState();
}

class _SlidingGlassLensState extends State<_SlidingGlassLens>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 380);
  static const _maxStretch = 0.36;
  static const _maxSquash = 3.0;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _duration,
    value: 1,
  );
  late double _from = widget.index.toDouble();
  late double _to = widget.index.toDouble();

  double get _position =>
      lerpDouble(_from, _to, Curves.easeOutCubic.transform(_controller.value))!;

  @override
  void didUpdateWidget(covariant _SlidingGlassLens oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _from = _position;
      _to = widget.index.toDouble();
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final travel = (_to - _from).abs().clamp(0.0, 1.0);
        final stretch = math.sin(math.pi * _controller.value) * travel;
        final width = widget.slotWidth * (1 + _maxStretch * stretch);
        final centre = (_position + 0.5) * widget.slotWidth;
        final maxLeft = math.max(0.0, widget.totalWidth - width);
        final left = (centre - width / 2).clamp(0.0, maxLeft).toDouble();
        final inset = _maxSquash * stretch;
        return Positioned(
          left: left,
          top: inset,
          bottom: inset,
          width: width,
          child: child!,
        );
      },
      child: _LiquidGlassActiveLens(
        accentColor: widget.accentColor,
        isDark: widget.isDark,
      ),
    );
  }
}

/// Springy press feedback: the item sinks slightly under the finger.
/// Uses a raw [Listener] so it never competes with the InkWell's tap.
class _PressScale extends StatefulWidget {
  const _PressScale({required this.child});

  final Widget child;

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  static const _pressedScale = 0.92;
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? _pressedScale : 1.0,
        duration: Duration(milliseconds: _pressed ? 90 : 260),
        curve: _pressed ? Curves.easeOut : Curves.easeOutBack,
        child: Center(child: widget.child),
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
