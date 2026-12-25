import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../widgets/liquid_glass.dart';
import '../l10n/l10n.dart';

/// [accent] made dark or light enough for small text on a card tinted with it.
Color _accentTextColor(Color accent, {required bool isDark}) =>
    Color.lerp(accent, isDark ? Colors.white : Colors.black, 0.45)!;

class FeatureOnboardingPage extends StatefulWidget {
  const FeatureOnboardingPage({
    super.key,
    this.isReplay = false,
    this.onFinish,
  });

  final bool isReplay;
  final FutureOr<void> Function()? onFinish;

  @override
  State<FeatureOnboardingPage> createState() => _FeatureOnboardingPageState();
}

class _FeatureOnboardingPageState extends State<FeatureOnboardingPage> {
  final PageController _pageController = PageController();
  final Map<int, GlobalKey> _chipKeys = {};
  int _currentPage = 0;
  bool _markedPresented = false;
  bool _finishing = false;

  List<_OnboardingModuleSpec> get _modules => [
    _OnboardingModuleSpec(
      chipLabel: context.l10n.onboard0,
      badge: context.l10n.onboard1,
      title: context.l10n.onboard2,
      subtitle: context.l10n.onboard3,
      accentColor: Color(0xFF2563EB),
      icon: Icons.school_rounded,
      previewKind: _OnboardingPreviewKind.sync,
      highlights: [
        _OnboardingHighlight(
          icon: Icons.verified_user_outlined,
          title: context.l10n.onboard4,
          detail: context.l10n.onboard5,
        ),
        _OnboardingHighlight(
          icon: Icons.vpn_lock_outlined,
          title: context.l10n.onboard6,
          detail: context.l10n.onboard7,
        ),
        _OnboardingHighlight(
          icon: Icons.backup_outlined,
          title: context.l10n.onboard8,
          detail: context.l10n.onboard9,
        ),
      ],
    ),
    _OnboardingModuleSpec(
      chipLabel: context.l10n.onboard10,
      badge: context.l10n.onboard11,
      title: context.l10n.onboard12,
      subtitle: context.l10n.onboard13,
      accentColor: Color(0xFF0EA5E9),
      icon: Icons.calendar_view_week_rounded,
      previewKind: _OnboardingPreviewKind.schedule,
      highlights: [
        _OnboardingHighlight(
          icon: Icons.touch_app_outlined,
          title: context.l10n.onboard14,
          detail: context.l10n.onboard15,
        ),
        _OnboardingHighlight(
          icon: Icons.calendar_month_outlined,
          title: context.l10n.onboard16,
          detail: context.l10n.onboard17,
        ),
        _OnboardingHighlight(
          icon: Icons.edit_calendar_outlined,
          title: context.l10n.onboard18,
          detail: context.l10n.onboard19,
        ),
        _OnboardingHighlight(
          icon: Icons.assignment_turned_in_outlined,
          title: context.l10n.onboard20,
          detail: context.l10n.onboard21,
        ),
      ],
    ),
    _OnboardingModuleSpec(
      chipLabel: context.l10n.onboard22,
      badge: context.l10n.onboard23,
      title: context.l10n.onboard24,
      subtitle: context.l10n.onboard25,
      accentColor: Color(0xFF7C3AED),
      icon: Icons.analytics_rounded,
      previewKind: _OnboardingPreviewKind.gpa,
      highlights: [
        _OnboardingHighlight(
          icon: Icons.calculate_outlined,
          title: context.l10n.onboard26,
          detail: context.l10n.onboard27,
        ),
        _OnboardingHighlight(
          icon: Icons.tune_rounded,
          title: context.l10n.onboard28,
          detail: context.l10n.onboard29,
        ),
        _OnboardingHighlight(
          icon: Icons.manage_search_rounded,
          title: context.l10n.onboard30,
          detail: context.l10n.onboard31,
        ),
      ],
    ),
    _OnboardingModuleSpec(
      chipLabel: context.l10n.onboard32,
      badge: context.l10n.onboard33,
      title: context.l10n.onboard34,
      subtitle: context.l10n.onboard35,
      accentColor: Color(0xFF16A34A),
      icon: Icons.widgets_rounded,
      previewKind: _OnboardingPreviewKind.widgets,
      highlights: [
        _OnboardingHighlight(
          icon: Icons.view_quilt_outlined,
          title: context.l10n.onboard36,
          detail: context.l10n.onboard37,
        ),
        _OnboardingHighlight(
          icon: Icons.admin_panel_settings_outlined,
          title: context.l10n.onboard38,
          detail: context.l10n.onboard39,
        ),
        _OnboardingHighlight(
          icon: Icons.notifications_active_outlined,
          title: context.l10n.onboard40,
          detail: context.l10n.onboard41,
        ),
      ],
    ),
    _OnboardingModuleSpec(
      chipLabel: context.l10n.onboard42,
      badge: context.l10n.onboard43,
      title: context.l10n.onboard44,
      subtitle: context.l10n.onboard45,
      accentColor: Color(0xFFD97706),
      icon: Icons.explore_rounded,
      previewKind: _OnboardingPreviewKind.campus,
      highlights: [
        _OnboardingHighlight(
          icon: Icons.map_outlined,
          title: context.l10n.onboard46,
          detail: context.l10n.onboard47,
        ),
        _OnboardingHighlight(
          icon: Icons.groups_outlined,
          title: context.l10n.onboard48,
          detail: context.l10n.onboard49,
        ),
        _OnboardingHighlight(
          icon: Icons.travel_explore_outlined,
          title: context.l10n.onboard50,
          detail: context.l10n.onboard51,
        ),
      ],
    ),
    _OnboardingModuleSpec(
      chipLabel: context.l10n.onboard52,
      badge: context.l10n.onboard53,
      title: context.l10n.onboard54,
      subtitle: context.l10n.onboard55,
      accentColor: Color(0xFFDB2777),
      icon: Icons.auto_awesome_rounded,
      previewKind: _OnboardingPreviewKind.appearance,
      highlights: [
        _OnboardingHighlight(
          icon: Icons.blur_on_rounded,
          title: context.l10n.onboard56,
          detail: context.l10n.onboard57,
        ),
        _OnboardingHighlight(
          icon: Icons.rocket_launch_outlined,
          title: context.l10n.onboard58,
          detail: context.l10n.onboard59,
        ),
        _OnboardingHighlight(
          icon: Icons.replay_circle_filled_outlined,
          title: context.l10n.onboard60,
          detail: context.l10n.onboard61,
        ),
      ],
    ),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_markedPresented && !widget.isReplay) {
      _markedPresented = true;
      unawaited(AppScope.of(context).onboardingService.markTourCompleted());
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    if (_finishing) return;
    _finishing = true;
    try {
      if (widget.onFinish != null) {
        await widget.onFinish!.call();
      } else if (mounted) {
        Navigator.of(context).maybePop();
      }
    } finally {
      _finishing = false;
    }
  }

  Future<void> _goToPage(int index) async {
    final target = index.clamp(0, _modules.length - 1);
    await _pageController.animateToPage(
      target,
      duration: Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  void _onPageChanged(int index) {
    setState(() => _currentPage = index);
    // The tab row is wider than the screen: keep the selected tab in view.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chipContext = _chipKeys[index]?.currentContext;
      if (chipContext == null) return;
      unawaited(
        Scrollable.ensureVisible(
          chipContext,
          alignment: 0.5,
          duration: const Duration(milliseconds: 220),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final settingsVm = controller.settingsViewModel;

    return ListenableBuilder(
      listenable: settingsVm,
      builder: (context, _) {
        final liquidGlass = settingsVm.settings.liquidGlass;
        final scheme = Theme.of(context).colorScheme;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final currentModule = _modules[_currentPage];
        final badgeColor = _accentTextColor(
          currentModule.accentColor,
          isDark: isDark,
        );

        return Stack(
          fit: StackFit.expand,
          children: [
            if (liquidGlass) const LiquidGlassBackdrop(),
            Scaffold(
              backgroundColor: liquidGlass ? Colors.transparent : null,
              body: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 12, 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: currentModule.accentColor.withValues(
                                    alpha: isDark ? 0.24 : 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.auto_awesome_rounded,
                                      size: 15,
                                      color: badgeColor,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        context.l10n.onboard62(_currentPage + 1, _modules.length),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: badgeColor,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            key: const ValueKey('onboarding_skip_btn'),
                            onPressed: _completeOnboarding,
                            child: Text(widget.isReplay ? context.l10n.onboard63 : context.l10n.onboard64),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 44,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          spacing: 6,
                          children: [
                            for (final (idx, mod) in _modules.indexed)
                              ChoiceChip(
                                key: _chipKeys.putIfAbsent(idx, GlobalKey.new),
                                label: Text(mod.chipLabel),
                                selected: idx == _currentPage,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) => _goToPage(idx),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: _modules.length,
                        onPageChanged: _onPageChanged,
                        itemBuilder: (context, idx) {
                          final mod = _modules[idx];
                          return _OnboardingSlide(
                            module: mod,
                            liquidGlass: liquidGlass,
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: Row(
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var i = 0; i < _modules.length; i++)
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  margin: const EdgeInsets.only(right: 5),
                                  height: 7,
                                  width: i == _currentPage ? 20 : 7,
                                  decoration: BoxDecoration(
                                    color: i == _currentPage
                                        ? currentModule.accentColor
                                        : scheme.outlineVariant,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                            ],
                          ),
                          const Spacer(),
                          if (_currentPage > 0) ...[
                            OutlinedButton(
                              key: const ValueKey('onboarding_prev_btn'),
                              onPressed: () => _goToPage(_currentPage - 1),
                              child: Text(context.l10n.onboard65),
                            ),
                            const SizedBox(width: 8),
                          ],
                          FilledButton.icon(
                            key: const ValueKey('onboarding_next_btn'),
                            onPressed: _currentPage == _modules.length - 1
                                ? _completeOnboarding
                                : () => _goToPage(_currentPage + 1),
                            icon: Icon(
                              _currentPage == _modules.length - 1
                                  ? Icons.check_rounded
                                  : Icons.arrow_forward_rounded,
                              size: 18,
                            ),
                            label: Text(
                              _currentPage == _modules.length - 1
                                  ? (widget.isReplay ? context.l10n.onboard66 : context.l10n.onboard67)
                                  : context.l10n.onboard68,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

enum _OnboardingPreviewKind {
  sync,
  schedule,
  gpa,
  widgets,
  campus,
  appearance,
}

class _OnboardingHighlight {
  const _OnboardingHighlight({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;
}

class _OnboardingModuleSpec {
  const _OnboardingModuleSpec({
    required this.chipLabel,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.icon,
    required this.previewKind,
    required this.highlights,
  });

  final String chipLabel;
  final String badge;
  final String title;
  final String subtitle;
  final Color accentColor;
  final IconData icon;
  final _OnboardingPreviewKind previewKind;
  final List<_OnboardingHighlight> highlights;
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({
    required this.module,
    required this.liquidGlass,
  });

  final _OnboardingModuleSpec module;
  final bool liquidGlass;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 6, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LiquidGlassCard(
            enabled: liquidGlass,
            borderRadius: 22,
            tintColor: module.accentColor.withValues(
              alpha: isDark ? 0.24 : 0.14,
            ),
            accentColor: module.accentColor,
            cardColor: module.accentColor.withValues(
              alpha: isDark ? 0.16 : 0.08,
            ),
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: module.accentColor,
                        foregroundColor: Colors.white,
                        child: Icon(module.icon, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              module.badge,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: _accentTextColor(
                                      module.accentColor,
                                      isDark: isDark,
                                    ),
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              module.title,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    module.subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                  ),
                  const SizedBox(height: 12),
                  _buildPreviewStrip(context, module),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (final item in module.highlights)
            LiquidGlassCard(
              enabled: liquidGlass,
              borderRadius: 16,
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: module.accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        item.icon,
                        size: 20,
                        color: module.accentColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.detail,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  height: 1.45,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPreviewStrip(
    BuildContext context,
    _OnboardingModuleSpec mod,
  ) {
    final labels = switch (mod.previewKind) {
      _OnboardingPreviewKind.sync => [
          context.l10n.onboard69,
          context.l10n.onboard70,
          'JSON / .xls / .ics',
        ],
      _OnboardingPreviewKind.schedule => [
          context.l10n.onboard71,
          context.l10n.onboard72,
          context.l10n.onboard73,
        ],
      _OnboardingPreviewKind.gpa => [
          context.l10n.onboard74,
          context.l10n.onboard75,
          context.l10n.onboard76,
        ],
      _OnboardingPreviewKind.widgets => [
          context.l10n.onboard77,
          context.l10n.onboard78,
          context.l10n.onboard79,
        ],
      _OnboardingPreviewKind.campus => [
          context.l10n.onboard80,
          context.l10n.onboard81,
          context.l10n.onboard82,
        ],
      _OnboardingPreviewKind.appearance => [
          context.l10n.onboard83,
          context.l10n.onboard84,
          context.l10n.onboard85,
        ],
    };
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final label in labels)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface.withValues(
                    alpha: 0.78,
                  ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: mod.accentColor.withValues(alpha: 0.28),
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: _accentTextColor(
                  mod.accentColor,
                  isDark: Theme.of(context).brightness == Brightness.dark,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
