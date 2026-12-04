import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;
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
    this.trackingPosition,
  });

  /// 选中指示器（镜片/高亮底板）的 Key，便于测试定位。
  static const Key selectionIndicatorKey = ValueKey('nav_selection_indicator');

  final int selectedIndex;
  final List<NavDestinationItem> destinations;
  final ValueChanged<int> onSelect;
  final List<Key?>? itemKeys;
  final bool floating;
  final bool liquidGlass;

  /// 页面滑动中的小数页码（如 1.37），非 null 时指示器跟随它连续移动。
  final ValueListenable<double?>? trackingPosition;

  /// 第 i 项的选中程度（0–1）：滑动中按与当前进度的距离渐变，空闲时 0 或 1。
  double _emphasis(int i, int settledIndex) {
    final tracked = trackingPosition?.value;
    if (tracked == null) return i == settledIndex ? 1 : 0;
    return (1 - (tracked - i).abs()).clamp(0.0, 1.0);
  }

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
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            children: [
              if (destinations.isNotEmpty)
                _SlidingGlassLens(
                  index: selectedIndex.clamp(0, destinations.length - 1),
                  slotWidth: constraints.maxWidth / destinations.length,
                  totalWidth: constraints.maxWidth,
                  accentColor: scheme.primary,
                  isDark: isDark,
                  trackingPosition: trackingPosition,
                  lens: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(22),
                    ),
                  ),
                ),
              ListenableBuilder(
                listenable: Listenable.merge([?trackingPosition]),
                builder: (context, _) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(destinations.length, (i) {
            final item = destinations[i];
            final t = _emphasis(i, selectedIndex);
            final selected = t >= 0.5;
            final color = Color.lerp(
              scheme.onSurfaceVariant,
              scheme.onSecondaryContainer,
              t,
            );
            final itemKey = (itemKeys != null && i < itemKeys!.length)
                ? itemKeys![i]
                : null;
            return Expanded(
              child: KeyedSubtree(
                key: itemKey,
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => onSelect(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          selected ? item.selectedIcon : item.icon,
                          size: 20,
                          color: color,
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
                            color: color,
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
              ),
            ],
          ),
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
                            trackingPosition: trackingPosition,
                          ),
                        ListenableBuilder(
                          listenable: Listenable.merge([?trackingPosition]),
                          builder: (context, _) => Row(
                          children: List.generate(destinations.length, (i) {
                            final item = destinations[i];
                            final t = _emphasis(i, safeIndex);
                            final selected = t >= 0.5;
                            final color =
                                Color.lerp(inactiveColor, activeColor, t);
                            // 跟手滑动时缩放直接跟随进度，不再额外补间。
                            final isTracking = trackingPosition?.value != null;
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
                                    if (i != safeIndex) {
                                      HapticFeedback.selectionClick();
                                    }
                                    onSelect(i);
                                  },
                                  child: _PressScale(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AnimatedScale(
                                          scale: 1.0 + 0.07 * t,
                                          duration: isTracking
                                              ? Duration.zero
                                              : const Duration(
                                                  milliseconds: 220,
                                                ),
                                          curve: Curves.easeOutCubic,
                                          child: Icon(
                                            selected
                                                ? item.selectedIcon
                                                : item.icon,
                                            size: 21,
                                            color: color,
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
                                            color: color,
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
///
/// 横向位移不足 [_scrubThreshold] 时视为手抖的点击：松手后选中按下处的条目，
/// 避免按在条目边缘、手指轻微滑过分界时误切到相邻页。
class _NavScrubArea extends StatefulWidget {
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

  @override
  State<_NavScrubArea> createState() => _NavScrubAreaState();
}

class _NavScrubAreaState extends State<_NavScrubArea> {
  /// 超过该横向位移才开始“滑动选择”，比系统拖动判定（18px）更宽容。
  static const double _scrubThreshold = 40;

  double _downDx = 0;
  bool _scrubbing = false;

  int? _indexAt(double dx) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || widget.count == 0) return null;
    final usable = box.size.width - widget.horizontalInset * 2;
    if (usable <= 0) return null;
    return ((dx - widget.horizontalInset) / usable * widget.count)
        .floor()
        .clamp(0, widget.count - 1);
  }

  void _selectAt(double dx) {
    final idx = _indexAt(dx);
    if (idx == null || idx == widget.selectedIndex) return;
    HapticFeedback.selectionClick();
    widget.onSelect(idx);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      // 起点取按下位置，判断“点的是哪一项”才准确。
      dragStartBehavior: DragStartBehavior.down,
      onHorizontalDragStart: (d) {
        _downDx = d.localPosition.dx;
        _scrubbing = false;
      },
      onHorizontalDragUpdate: (d) {
        final dx = d.localPosition.dx;
        if (!_scrubbing && (dx - _downDx).abs() < _scrubThreshold) return;
        _scrubbing = true;
        _selectAt(dx);
      },
      onHorizontalDragEnd: (_) {
        // 拖动手势抢走了条目的点击，未达滑动距离时按点击处理。
        if (!_scrubbing) _selectAt(_downDx);
        _scrubbing = false;
      },
      onHorizontalDragCancel: () => _scrubbing = false,
      child: widget.child,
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
    this.trackingPosition,
    this.lens,
  });

  final int index;
  final double slotWidth;
  final double totalWidth;
  final Color accentColor;
  final bool isDark;
  final ValueListenable<double?>? trackingPosition;

  /// 指示器外观，默认是液态玻璃镜片。
  final Widget? lens;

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
      if (widget.trackingPosition?.value != null) {
        // 跟手滑动中：位置由页面进度决定，选中项变化时不再补播动画。
        _from = _to = widget.index.toDouble();
        _controller.value = 1;
      } else {
        _from = _position;
        _to = widget.index.toDouble();
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tracking = widget.trackingPosition;
    return AnimatedBuilder(
      animation: Listenable.merge([_controller, ?tracking]),
      builder: (context, child) {
        final tracked = tracking?.value;
        final double position;
        final double stretch;
        if (tracked != null) {
          // 跟随页面进度：越接近两项中间拉伸越明显，保留水滴感。
          position = tracked;
          stretch = math.sin(math.pi * (tracked - tracked.floorToDouble()));
        } else {
          final travel = (_to - _from).abs().clamp(0.0, 1.0);
          position = _position;
          stretch = math.sin(math.pi * _controller.value) * travel;
        }
        final width = widget.slotWidth * (1 + _maxStretch * stretch);
        final centre = (position + 0.5) * widget.slotWidth;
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
      child: KeyedSubtree(
        key: FloatingNavBar.selectionIndicatorKey,
        child: widget.lens ??
            _LiquidGlassActiveLens(
              accentColor: widget.accentColor,
              isDark: widget.isDark,
            ),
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
