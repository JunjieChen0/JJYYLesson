import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import '../l10n/l10n.dart';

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
  final GlobalKey scoresSemesterChipsKey = GlobalKey(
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
  /// One card only: the whole grid would leave no room for the tour card.
  final GlobalKey featuresFirstToolKey = GlobalKey(
    debugLabel: 'tour_features_first_tool',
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
        title: appL10n.interactiveFeatureTour0,
        instruction: appL10n.interactiveFeatureTour1,
        actionHint: appL10n.interactiveFeatureTour2,
        advanceMode: TourAdvanceMode.inPlaceInteractive,
      ),
      TourStepSpec(
        requiredTabIndex: 0,
        targetKey: a.scheduleMoreMenuKey,
        title: appL10n.interactiveFeatureTour3,
        instruction: appL10n.interactiveFeatureTour4,
        actionHint: appL10n.interactiveFeatureTour5,
        advanceMode: TourAdvanceMode.waitForRoutePop,
      ),
      TourStepSpec(
        requiredTabIndex: 0,
        targetKey: a.navScoresTabKey,
        title: appL10n.interactiveFeatureTour6,
        instruction: appL10n.interactiveFeatureTour7,
        actionHint: appL10n.interactiveFeatureTour8,
        advanceMode: TourAdvanceMode.immediateTabSwitch,
      ),
      TourStepSpec(
        requiredTabIndex: 1,
        targetKey: a.scoresSemesterChipsKey,
        title: appL10n.interactiveFeatureTour9,
        instruction: appL10n.interactiveFeatureTour10,
        actionHint: appL10n.interactiveFeatureTour11,
        advanceMode: TourAdvanceMode.inPlaceInteractive,
      ),
      TourStepSpec(
        requiredTabIndex: 1,
        targetKey: a.navExamsTabKey,
        title: appL10n.interactiveFeatureTour12,
        instruction: appL10n.interactiveFeatureTour13,
        actionHint: appL10n.interactiveFeatureTour14,
        advanceMode: TourAdvanceMode.immediateTabSwitch,
      ),
      TourStepSpec(
        requiredTabIndex: 2,
        targetKey: a.examsAddFabKey,
        title: appL10n.interactiveFeatureTour15,
        instruction: appL10n.interactiveFeatureTour16,
        actionHint: appL10n.interactiveFeatureTour17,
        advanceMode: TourAdvanceMode.waitForRoutePop,
      ),
      TourStepSpec(
        requiredTabIndex: 2,
        targetKey: a.navFeaturesTabKey,
        title: appL10n.interactiveFeatureTour18,
        instruction: appL10n.interactiveFeatureTour19,
        actionHint: appL10n.interactiveFeatureTour20,
        advanceMode: TourAdvanceMode.immediateTabSwitch,
      ),
      TourStepSpec(
        requiredTabIndex: 3,
        targetKey: a.featuresFirstToolKey,
        title: appL10n.interactiveFeatureTour21,
        instruction: appL10n.interactiveFeatureTour22,
        actionHint: appL10n.interactiveFeatureTour23,
        advanceMode: TourAdvanceMode.waitForRoutePop,
      ),
      TourStepSpec(
        requiredTabIndex: 3,
        targetKey: a.navSettingsTabKey,
        title: appL10n.interactiveFeatureTour24,
        instruction: appL10n.interactiveFeatureTour25,
        actionHint: appL10n.interactiveFeatureTour26,
        advanceMode: TourAdvanceMode.immediateTabSwitch,
      ),
      TourStepSpec(
        requiredTabIndex: 4,
        targetKey: a.settingsWidgetsTileKey,
        title: appL10n.interactiveFeatureTour27,
        instruction: appL10n.interactiveFeatureTour28,
        actionHint: appL10n.interactiveFeatureTour29,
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
        // Not done yet: the step only counts once something opened and closed.
        _awaitingChildReturn = true;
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

    // Back closes the tour, not the app.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onFinish();
      },
      child: _buildSpotlight(context),
    );
  }

  Widget _buildSpotlight(BuildContext context) {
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
                ? context.l10n.interactiveFeatureTour30
                : step.actionHint;

            final nextButtonLabel = isLast
                ? context.l10n.interactiveFeatureTour31
                : (triggered ? context.l10n.interactiveFeatureTour32 : context.l10n.interactiveFeatureTour33);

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
                                      context.l10n.interactiveFeatureTour34(_stepIndex + 1, _steps.length),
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
                                    child: Text(context.l10n.interactiveFeatureTour35),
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
                                            ? (isDark
                                                ? const Color(0xFF4ADE80)
                                                : const Color(0xFF15803D))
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
