import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Holds [GlobalKey] targets owned by one [AppController] instance so the
/// interactive spotlight tour can locate live controls across all tabs.
class TourAnchors {
  final GlobalKey scheduleViewSwitchKey = GlobalKey(
    debugLabel: 'tour_schedule_view_switch',
  );
  final GlobalKey scheduleMoreMenuKey = GlobalKey(
    debugLabel: 'tour_schedule_more_menu',
  );
  final GlobalKey navScoresTabKey = GlobalKey(
    debugLabel: 'tour_nav_scores_tab',
  );
  final GlobalKey scoresSimSwitchKey = GlobalKey(
    debugLabel: 'tour_scores_sim_switch',
  );
  final GlobalKey navExamsTabKey = GlobalKey(
    debugLabel: 'tour_nav_exams_tab',
  );
  final GlobalKey examsAddFabKey = GlobalKey(
    debugLabel: 'tour_exams_add_fab',
  );
  final GlobalKey navFeaturesTabKey = GlobalKey(
    debugLabel: 'tour_nav_features_tab',
  );
  final GlobalKey featuresToolsGridKey = GlobalKey(
    debugLabel: 'tour_features_tools_grid',
  );
  final GlobalKey navSettingsTabKey = GlobalKey(
    debugLabel: 'tour_nav_settings_tab',
  );
  final GlobalKey settingsWidgetsTileKey = GlobalKey(
    debugLabel: 'tour_settings_widgets_tile',
  );
}

enum TourAdvanceMode {
  /// Tapping the spotlighted bottom-navigation item switches tabs and moves on.
  immediateTabSwitch,

  /// Tapping an in-place toggle/switcher triggers a live visual change inside
  /// the current page while letting the user keep experimenting until ready.
  inPlaceInteractive,

  /// Tapping opens a menu, dialog, or subpage; the scrim hides while covered
  /// and advances once the user returns to [RootPage].
  waitForRoutePop,
}

class TourStepSpec {
  const TourStepSpec({
    required this.requiredTabIndex,
    required this.targetKey,
    required this.title,
    required this.instruction,
    required this.actionHint,
    required this.advanceMode,
  });

  final int requiredTabIndex;
  final GlobalKey targetKey;
  final String title;
  final String instruction;
  final String actionHint;
  final TourAdvanceMode advanceMode;
}

/// Spotlight coach-mark overlay whose highlighted hole passes real pointer
/// events straight through to the underlying UI controls.
class InteractiveFeatureTourOverlay extends StatefulWidget {
  const InteractiveFeatureTourOverlay({
    super.key,
    required this.anchors,
    required this.currentTabIndex,
    required this.isCoveredByChildRoute,
    required this.childRouteReturnTick,
    required this.onSelectTab,
    required this.onFinish,
  });

  final TourAnchors anchors;
  final int currentTabIndex;
  final bool isCoveredByChildRoute;
  final int childRouteReturnTick;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onFinish;

  @override
  State<InteractiveFeatureTourOverlay> createState() =>
      _InteractiveFeatureTourOverlayState();
}

class _InteractiveFeatureTourOverlayState
    extends State<InteractiveFeatureTourOverlay>
    with SingleTickerProviderStateMixin {
  late final List<TourStepSpec> _steps;
  late final AnimationController _glideController;
  final GlobalKey _overlayKey = GlobalKey(debugLabel: 'tour_overlay_root');

  Animation<Rect?>? _rectAnimation;
  Rect? _currentRect;
  bool _placeCardBelow = true;

  int _stepIndex = 0;
  int _triggerCount = 0;
  bool _awaitingChildReturn = false;
  Timer? _tabAdvanceTimer;

  @override
  void initState() {
    super.initState();
    _glideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    final a = widget.anchors;
    _steps = [
      TourStepSpec(
        requiredTabIndex: 0,
        targetKey: a.scheduleViewSwitchKey,
        title: '切换日 / 周 / 学期课表',
        instruction: '点击高亮按钮在「日 / 周 / 学期」课表间轮换，长按可直接选择；旁边的日历按钮会打开万年历，带农历、节气、节假日和考试标记，点任意一天即可跳到当天课表。',
        actionHint: '多点几次，看看视图变化 →',
        advanceMode: TourAdvanceMode.inPlaceInteractive,
      ),
      TourStepSpec(
        requiredTabIndex: 0,
        targetKey: a.scheduleMoreMenuKey,
        title: '调课、全屏与锁屏壁纸',
        instruction: '右上角「更多」里有自定义添课、单周停课 / 调课 / 加课、全屏课表、教务同步，以及课表图片和锁屏壁纸导出。',
        actionHint: '点开菜单看看 →',
        advanceMode: TourAdvanceMode.waitForRoutePop,
      ),
      TourStepSpec(
        requiredTabIndex: 0,
        targetKey: a.navScoresTabKey,
        title: '进入成绩与绩点模拟',
        instruction: '点击底部「成绩」进入成绩页。以后也可以直接左右滑动切换页面；课表页的横滑用来翻周，要先长按再左右拖动才会切页。',
        actionHint: '点击高亮的「成绩」→',
        advanceMode: TourAdvanceMode.immediateTabSwitch,
      ),
      TourStepSpec(
        requiredTabIndex: 1,
        targetKey: a.scoresSimSwitchKey,
        title: '开启交互式绩点模拟',
        instruction: '打开右上角「模拟」开关后，点任意课程可试改分数，右下角「模拟加课」可加入预计成绩，绩点实时重算，不影响真实数据。',
        actionHint: '打开「模拟」开关 →',
        advanceMode: TourAdvanceMode.inPlaceInteractive,
      ),
      TourStepSpec(
        requiredTabIndex: 1,
        targetKey: a.navExamsTabKey,
        title: '查看考试倒计时',
        instruction: '点击底部「考试」（或在成绩页向左滑），查看考场座位、开考时间和倒计时。',
        actionHint: '点击高亮的「考试」→',
        advanceMode: TourAdvanceMode.immediateTabSwitch,
      ),
      TourStepSpec(
        requiredTabIndex: 2,
        targetKey: a.examsAddFabKey,
        title: '新增自定义考试日程',
        instruction: '右下角「新增考试」可手动添加随堂测验或考级日程，它们同样会收到考前提醒，也会标在万年历上。',
        actionHint: '点击「新增考试」→',
        advanceMode: TourAdvanceMode.waitForRoutePop,
      ),
      TourStepSpec(
        requiredTabIndex: 2,
        targetKey: a.navFeaturesTabKey,
        title: '打开南理工校园工具箱',
        instruction: '点击底部「功能」，这里有空教室、校区地图、校历、失物招领、好友空闲对比和服务导航。',
        actionHint: '点击高亮的「功能」→',
        advanceMode: TourAdvanceMode.immediateTabSwitch,
      ),
      TourStepSpec(
        requiredTabIndex: 3,
        targetKey: a.featuresToolsGridKey,
        title: '体验六项校园工具',
        instruction: '点开任意工具试试，返回后自动进入下一步。校历现在是万年历：农历、节气、法定放假与调休一目了然，可跳转任意年月。',
        actionHint: '点开任一工具（或点右侧跳过）→',
        advanceMode: TourAdvanceMode.waitForRoutePop,
      ),
      TourStepSpec(
        requiredTabIndex: 3,
        targetKey: a.navSettingsTabKey,
        title: '进入设置与外观中心',
        instruction: '点击底部「设置」，在这里配置桌面小组件、上课提醒、液态玻璃、配色、壁纸和版本更新。',
        actionHint: '点击高亮的「设置」→',
        advanceMode: TourAdvanceMode.immediateTabSwitch,
      ),
      TourStepSpec(
        requiredTabIndex: 4,
        targetKey: a.settingsWidgetsTileKey,
        title: '桌面小组件与上课提醒',
        instruction: '进入后可添加 3 款桌面小组件并设置课前 / 考前提醒；设置页下方还能开启液态玻璃，或随时重温本引导。',
        actionHint: '点进去看看，返回即完成引导 →',
        advanceMode: TourAdvanceMode.waitForRoutePop,
      ),
    ];

    WidgetsBinding.instance.addPostFrameCallback((_) => _syncTabAndMeasure());
  }

  @override
  void didUpdateWidget(covariant InteractiveFeatureTourOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.childRouteReturnTick != widget.childRouteReturnTick &&
        _awaitingChildReturn) {
      _awaitingChildReturn = false;
      _advanceToNextStep();
      return;
    }
    if (oldWidget.isCoveredByChildRoute && !widget.isCoveredByChildRoute) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _measureTarget());
    }
    if (oldWidget.currentTabIndex != widget.currentTabIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _measureTarget());
    }
  }

  @override
  void dispose() {
    _tabAdvanceTimer?.cancel();
    _glideController.dispose();
    super.dispose();
  }

  TourStepSpec get _currentStep => _steps[_stepIndex];

  Rect? get _displayedRect => _rectAnimation?.value ?? _currentRect;

  Future<void> _syncTabAndMeasure() async {
    if (!mounted) return;
    final requiredTab = _currentStep.requiredTabIndex;
    if (widget.currentTabIndex != requiredTab) {
      widget.onSelectTab(requiredTab);
      await Future<void>.delayed(const Duration(milliseconds: 60));
    }
    if (!mounted) return;
    await _ensureTargetVisibleAndMeasure();
  }

  Future<void> _ensureTargetVisibleAndMeasure() async {
    final targetCtx = _currentStep.targetKey.currentContext;
    if (targetCtx != null && Scrollable.maybeOf(targetCtx) != null) {
      try {
        await Scrollable.ensureVisible(
          targetCtx,
          alignment: 0.3,
          duration: const Duration(milliseconds: 180),
        );
      } catch (_) {}
    }
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureTarget());
  }

  void _measureTarget() {
    if (!mounted) return;
    final overlayBox =
        _overlayKey.currentContext?.findRenderObject() as RenderBox?;
    final targetBox =
        _currentStep.targetKey.currentContext?.findRenderObject() as RenderBox?;
    if (overlayBox == null ||
        targetBox == null ||
        !overlayBox.attached ||
        !targetBox.attached ||
        !targetBox.hasSize ||
        !overlayBox.hasSize) {
      return;
    }
    final topLeft = targetBox.localToGlobal(
      Offset.zero,
      ancestor: overlayBox,
    );
    final rect = topLeft & targetBox.size;
    final spaceBelow = overlayBox.size.height - rect.bottom;
    final spaceAbove = rect.top;
    final nextPlaceBelow = spaceBelow >= spaceAbove;

    if (_currentRect == null) {
      setState(() {
        _currentRect = rect;
        _placeCardBelow = nextPlaceBelow;
        _rectAnimation = AlwaysStoppedAnimation<Rect?>(rect);
      });
      return;
    }

    if (rect != _currentRect) {
      final beginRect = _displayedRect ?? _currentRect!;
      setState(() {
        _currentRect = rect;
        _placeCardBelow = nextPlaceBelow;
        _rectAnimation = RectTween(begin: beginRect, end: rect).animate(
          CurvedAnimation(
            parent: _glideController,
            curve: Curves.easeOutCubic,
          ),
        );
      });
      _glideController.forward(from: 0);
    }
  }

  void _onSpotlightPointerUp(PointerUpEvent event) {
    final step = _currentStep;
    switch (step.advanceMode) {
      case TourAdvanceMode.immediateTabSwitch:
        if (_triggerCount > 0) return;
        setState(() => _triggerCount = 1);
        _tabAdvanceTimer?.cancel();
        _tabAdvanceTimer = Timer(const Duration(milliseconds: 180), () {
          if (mounted) _advanceToNextStep();
        });
        break;
      case TourAdvanceMode.inPlaceInteractive:
        setState(() => _triggerCount++);
        WidgetsBinding.instance.addPostFrameCallback((_) => _measureTarget());
        break;
      case TourAdvanceMode.waitForRoutePop:
        setState(() {
          _triggerCount++;
          _awaitingChildReturn = true;
        });
        break;
    }
  }

  void _advanceToNextStep() {
    _tabAdvanceTimer?.cancel();
    if (!mounted) return;
    if (_stepIndex >= _steps.length - 1) {
      widget.onFinish();
      return;
    }
    setState(() {
      _stepIndex++;
      _triggerCount = 0;
      _awaitingChildReturn = false;
      // Preserve _currentRect so the spotlight glides smoothly from the previous
      // target to the next one instead of flashing a center fallback box.
    });
    _syncTabAndMeasure();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isCoveredByChildRoute) {
      return const SizedBox.shrink(
        key: ValueKey('tour_overlay_hidden_for_child'),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final step = _currentStep;
    final isLast = _stepIndex == _steps.length - 1;
    final triggered = _triggerCount > 0;

    return LayoutBuilder(
      key: _overlayKey,
      builder: (context, constraints) {
        final size = constraints.biggest;
        final mediaPad = MediaQuery.paddingOf(context);

        return AnimatedBuilder(
          animation: _glideController,
          builder: (context, _) {
            final activeRect = _displayedRect;
            if (activeRect == null) {
              return const SizedBox.shrink(
                key: ValueKey('tour_overlay_measuring'),
              );
            }

            final holeRect = Rect.fromLTRB(
              math.max(0, activeRect.left - 6),
              math.max(0, activeRect.top - 6),
              math.min(size.width, activeRect.right + 6),
              math.min(size.height, activeRect.bottom + 6),
            );

            final cardMaxWidth = math.min(340.0, size.width - 28);
            final horizontalMargin = math.max(
              14.0,
              (size.width - cardMaxWidth) / 2,
            );

            final statusHint = triggered
                ? '✓ 已体验效果，可继续点击试试，或点右侧下一步'
                : step.actionHint;

            final nextButtonLabel = isLast
                ? '完成引导'
                : (triggered ? '下一步' : '跳过此步');

            return Stack(
              key: const ValueKey('interactive_feature_tour_overlay'),
              fit: StackFit.expand,
              children: [
                // Visual spotlight scrim & glowing border (never consumes touches).
                IgnorePointer(
                  child: CustomPaint(
                    size: size,
                    painter: _SpotlightPainter(
                      holeRect: holeRect,
                      accentColor: scheme.primary,
                    ),
                  ),
                ),

                // Block taps outside the spotlight hole so background actions stay safe.
                if (holeRect.top > 0)
                  Positioned(
                    left: 0,
                    top: 0,
                    right: 0,
                    height: holeRect.top,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {},
                    ),
                  ),
                if (holeRect.bottom < size.height)
                  Positioned(
                    left: 0,
                    top: holeRect.bottom,
                    right: 0,
                    bottom: 0,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {},
                    ),
                  ),
                if (holeRect.left > 0 && holeRect.height > 0)
                  Positioned(
                    left: 0,
                    top: holeRect.top,
                    width: holeRect.left,
                    height: holeRect.height,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {},
                    ),
                  ),
                if (holeRect.right < size.width && holeRect.height > 0)
                  Positioned(
                    left: holeRect.right,
                    top: holeRect.top,
                    right: 0,
                    height: holeRect.height,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {},
                    ),
                  ),

                // Spotlight cutout: translucent Listener passes real taps straight through!
                Positioned(
                  left: holeRect.left,
                  top: holeRect.top,
                  width: holeRect.width,
                  height: holeRect.height,
                  child: Listener(
                    key: const ValueKey('tour_spotlight_hole'),
                    behavior: HitTestBehavior.translucent,
                    onPointerUp: _onSpotlightPointerUp,
                  ),
                ),

                // Coach tooltip card placed smoothly opposite the spotlight hole.
                Positioned(
                  left: horizontalMargin,
                  right: horizontalMargin,
                  top: _placeCardBelow ? holeRect.bottom + 14 : null,
                  bottom: _placeCardBelow
                      ? null
                      : (size.height - holeRect.top) + 14,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: math.max(
                        160,
                        _placeCardBelow
                            ? size.height -
                                holeRect.bottom -
                                mediaPad.bottom -
                                24
                            : holeRect.top - mediaPad.top - 24,
                      ),
                    ),
                    child: Material(
                      elevation: 10,
                      borderRadius: BorderRadius.circular(20),
                      color: isDark
                          ? const Color(0xFF172030)
                          : scheme.surface,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: scheme.primary.withValues(alpha: 0.35),
                          ),
                        ),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 14, 14, 12),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: scheme.primaryContainer,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '实操引导 ${_stepIndex + 1}/${_steps.length}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: scheme.onPrimaryContainer,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  TextButton(
                                    key: const ValueKey('tour_skip_all_btn'),
                                    onPressed: widget.onFinish,
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: const Text('跳过引导'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                step.title,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                step.instruction,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                      height: 1.45,
                                    ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      statusHint,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: triggered
                                            ? const Color(0xFF15803D)
                                            : scheme.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (triggered)
                                    FilledButton(
                                      key: const ValueKey('tour_next_step_btn'),
                                      onPressed: _advanceToNextStep,
                                      style: FilledButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 6,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      child: Text(nextButtonLabel),
                                    )
                                  else
                                    FilledButton.tonal(
                                      key: const ValueKey('tour_next_step_btn'),
                                      onPressed: _advanceToNextStep,
                                      style: FilledButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      child: Text(nextButtonLabel),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  const _SpotlightPainter({
    required this.holeRect,
    required this.accentColor,
  });

  final Rect holeRect;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final fullPath = Path()..addRect(Offset.zero & size);
    final holeRRect = RRect.fromRectAndRadius(
      holeRect,
      const Radius.circular(14),
    );
    final holePath = Path()..addRRect(holeRRect);
    final scrimPath = Path.combine(
      PathOperation.difference,
      fullPath,
      holePath,
    );

    canvas.drawPath(
      scrimPath,
      Paint()..color = const Color(0xAD0B1220),
    );
    canvas.drawRRect(
      holeRRect,
      Paint()
        ..color = accentColor.withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) =>
      oldDelegate.holeRect != holeRect ||
      oldDelegate.accentColor != accentColor;
}
