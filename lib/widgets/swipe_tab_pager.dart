import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// 支持左右滑动切换的底部标签页容器。
///
/// 与 [IndexedStack] 一样让所有页面常驻（状态、引导锚点不受影响），
/// 但用位移动画实现跟手滑动；不引入额外的 Scrollable，
/// 因此不会干扰页面内的 `Scrollable.ensureVisible`。
///
/// [longPressOnlyIndexes] 中的页面（如课表页，横滑已用于切换周/日）
/// 需要先长按再左右拖动才会切换页面。
class SwipeTabPager extends StatefulWidget {
  const SwipeTabPager({
    super.key,
    required this.index,
    required this.onIndexChanged,
    required this.children,
    this.longPressOnlyIndexes = const {},
    this.trackingPosition,
  });

  final int index;
  final ValueChanged<int> onIndexChanged;
  final List<Widget> children;
  final Set<int> longPressOnlyIndexes;

  /// 拖动与松手回弹过程中逐帧写入小数页码（如 1.37），空闲时为 null；
  /// 底部导航栏据此让选中指示器跟手移动。
  final ValueNotifier<double?>? trackingPosition;

  @override
  State<SwipeTabPager> createState() => _SwipeTabPagerState();
}

class _SwipeTabPagerState extends State<SwipeTabPager>
    with SingleTickerProviderStateMixin {
  static const Duration _settleDuration = Duration(milliseconds: 280);
  static const double _flingVelocity = 400;
  static const double _commitFraction = 0.3;

  late final AnimationController _position;
  late int _settledIndex;
  double _dragStartValue = 0;
  double _dragDx = 0;
  double _width = 1;
  bool _dragging = false;

  int get _lastIndex => widget.children.length - 1;

  @override
  void initState() {
    super.initState();
    _settledIndex = widget.index;
    _position = AnimationController(
      vsync: this,
      lowerBound: 0,
      upperBound: _lastIndex.toDouble(),
      value: widget.index.toDouble(),
    )..addListener(_publishPosition);
  }

  bool _tracking = false;

  /// Mirrors `MediaQuery.disableAnimations`; set during build.
  bool _reduceMotion = false;

  void _publishPosition() {
    if (_tracking) widget.trackingPosition?.value = _position.value;
  }

  void _stopTracking() {
    _tracking = false;
    widget.trackingPosition?.value = null;
  }

  @override
  void didUpdateWidget(covariant SwipeTabPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 外部切换（点击导航栏、引导、启动路由）直接跳页，与原先行为一致。
    if (!_dragging && widget.index != _settledIndex) {
      final wasTracking = _tracking;
      _tracking = false;
      _position.stop();
      _position.value = widget.index.toDouble();
      _settledIndex = widget.index;
      if (wasTracking) {
        // 构建阶段不能通知监听者，放到帧末清空跟踪值。
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_tracking) _stopTracking();
        });
      }
    }
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  void _startDrag() {
    _position.stop();
    _dragging = true;
    _tracking = true;
    _publishPosition();
    _dragDx = 0;
    _dragStartValue = _position.value;
  }

  void _updateDrag(double totalDx) {
    if (!_dragging) return;
    _dragDx = totalDx;
    _position.value = (_dragStartValue - _dragDx / _width)
        .clamp(0.0, _lastIndex.toDouble());
    // 拖动中上报的页码与松手判定使用同一阈值，避免底栏指示器来回跳。
    _reportIndex(_targetFor(_position.value, 0));
  }

  /// 根据当前位置与松手速度决定目标页。
  ///
  /// 快速甩动时朝甩动方向取最近的整页（向右甩回不会越过起始页）；
  /// 否则位移超过 [_commitFraction] 才翻页。
  int _targetFor(double value, double velocity) {
    final start = _dragStartValue.round();
    int target;
    if (velocity < -_flingVelocity) {
      target = value.ceil();
    } else if (velocity > _flingVelocity) {
      target = value.floor();
    } else {
      final delta = value - start;
      target = delta > _commitFraction
          ? start + 1
          : (delta < -_commitFraction ? start - 1 : start);
    }
    return target.clamp(0, _lastIndex);
  }

  void _endDrag(double velocity) {
    if (!_dragging) return;
    _dragging = false;
    final target = _targetFor(_position.value, velocity);
    _reportIndex(target);
    setState(() => _settledIndex = target);
    // The OS "remove animations" setting is a promise that sliding motion
    // stops; honour it by jumping straight to the target page.
    if (_reduceMotion) {
      _position.value = target.toDouble();
      _stopTracking();
      return;
    }
    _position
        .animateTo(
          target.toDouble(),
          duration: _settleDuration,
          curve: Curves.easeOutCubic,
        )
        .whenCompleteOrCancel(() {
          // 回弹途中又开始新的拖动时继续跟踪。
          if (mounted && !_dragging && _tracking) _stopTracking();
        });
  }

  void _reportIndex(int idx) {
    if (idx != widget.index) widget.onIndexChanged(idx);
  }

  Map<Type, GestureRecognizerFactory> _gestures() {
    if (widget.longPressOnlyIndexes.contains(_settledIndex)) {
      return {
        LongPressGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
          () => LongPressGestureRecognizer(debugOwner: this),
          (r) => r
            ..onLongPressStart = (_) {
              HapticFeedback.mediumImpact();
              _startDrag();
            }
            ..onLongPressMoveUpdate = (d) {
              _updateDrag(d.offsetFromOrigin.dx);
            }
            ..onLongPressEnd = (d) {
              _endDrag(d.velocity.pixelsPerSecond.dx);
            }
            ..onLongPressCancel = () {
              _endDrag(0);
            },
        ),
      };
    }
    return {
      HorizontalDragGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<HorizontalDragGestureRecognizer>(
        () => HorizontalDragGestureRecognizer(debugOwner: this),
        (r) => r
          ..onStart = (_) {
            _startDrag();
          }
          ..onUpdate = (d) {
            _updateDrag(_dragDx + (d.primaryDelta ?? 0));
          }
          ..onEnd = (d) {
            _endDrag(d.primaryVelocity ?? 0);
          }
          ..onCancel = () {
            _endDrag(0);
          },
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return LayoutBuilder(
      builder: (context, constraints) {
        _width = constraints.maxWidth > 0 ? constraints.maxWidth : 1;
        return RawGestureDetector(
          behavior: HitTestBehavior.translucent,
          gestures: _gestures(),
          child: ClipRect(
            child: AnimatedBuilder(
              animation: _position,
              builder: (context, _) {
                final value = _position.value;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    for (var i = 0; i < widget.children.length; i++)
                      Offstage(
                        offstage: (i - value).abs() >= 1,
                        child: Transform.translate(
                          offset: Offset((i - value) * _width, 0),
                          child: RepaintBoundary(child: widget.children[i]),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}
