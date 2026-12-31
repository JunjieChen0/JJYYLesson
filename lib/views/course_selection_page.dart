import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/course_selection.dart';
import '../services/course_selection_service.dart';
import '../services/njust_session.dart';
import '../utils/live_clock.dart';
import '../widgets/donate_action_button.dart';
import '../widgets/liquid_glass.dart';
import 'course_selection_courses_page.dart';
import 'login_page.dart';

/// Shows when course selection opens and leads to the classes of a round.
class CourseSelectionPage extends StatefulWidget {
  const CourseSelectionPage({super.key});

  @override
  State<CourseSelectionPage> createState() => _CourseSelectionPageState();
}

class _CourseSelectionPageState extends State<CourseSelectionPage> {
  SelectionOverview? _overview;
  CourseSelectionService? _service;
  bool _loading = false;
  bool _needsLogin = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    final controller = AppScope.of(context);
    final loginVm = controller.loginViewModel;
    setState(() {
      _loading = true;
      _needsLogin = false;
      _error = null;
    });
    // Signing in from here may have switched demo mode.
    final previous = _service;
    final service = _service = !loginVm.isDemoMode
        ? CourseSelectionService(controller.session)
        : previous is DemoCourseSelectionService
            ? previous
            : DemoCourseSelectionService(controller.session);
    try {
      final overview = loginVm.isDemoMode
          ? await service.fetchRounds()
          : await loginVm.runWithAutoRelogin(service.fetchRounds);
      if (mounted) setState(() => _overview = overview);
    } on IdsLoginException catch (e) {
      _fail(e.message, needsLogin: true);
    } on FormatException catch (e) {
      _fail(e.message);
    } on TimeoutException {
      if (mounted) _fail(context.l10n.selectionBusy);
    } catch (e) {
      if (mounted) _fail(context.l10n.evalLoadFailed('$e'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Drops the old list: a stale round could be taken for the current state.
  void _fail(String message, {bool needsLogin = false}) {
    if (!mounted) return;
    setState(() {
      _overview = null;
      _needsLogin = needsLogin;
      _error = message;
    });
  }

  Future<void> _openLogin() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const LoginPage(isGate: false)),
    );
    if (mounted) await _load();
  }

  void _openRound(SelectionRound round, SelectionEntry entry) {
    final service = _service;
    if (service == null) return;
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => CourseSelectionCoursesPage(
          service: service,
          round: round,
          entry: entry,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final liquidGlass =
        AppScope.of(context).settingsViewModel.settings.liquidGlass;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (liquidGlass) const LiquidGlassBackdrop(),
        Scaffold(
          backgroundColor: liquidGlass ? Colors.transparent : null,
          appBar: AppBar(
            flexibleSpace:
                liquidGlass ? const LiquidGlassAppBarBackground() : null,
            title: Text(context.l10n.selectionTitle),
            actions: [
              IconButton(
                tooltip: context.l10n.evalRefresh,
                icon: const Icon(Icons.refresh_rounded),
                onPressed: _loading ? null : _load,
              ),
              const DonateActionButton(),
            ],
          ),
          body: Column(
            children: [
              if (_loading) const LinearProgressIndicator(),
              if (_loading && _overview == null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Text(
                    context.l10n.selectionSlow,
                    textAlign: TextAlign.center,
                  ),
                ),
              Expanded(
                child: ListenableBuilder(
                  listenable: liveClock,
                  builder: (context, _) => _buildBody(context, liquidGlass),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBody(BuildContext context, bool liquidGlass) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final overview = _overview;
    final error = _error;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
      children: [
        if (error != null) _buildError(context, error),
        if (overview != null) ...[
          if (overview.notice.isNotEmpty)
            LiquidGlassCard(
              enabled: liquidGlass,
              padding: const EdgeInsets.all(14),
              child: Text(overview.notice),
            ),
          if (overview.rounds.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Text(l10n.selectionEmpty, textAlign: TextAlign.center),
            ),
          for (final round in overview.rounds)
            _buildRound(context, round, liquidGlass),
        ],
        const SizedBox(height: 12),
        OutlinedButton.icon(
          key: const ValueKey('selection_open_jwc_btn'),
          onPressed: () => launchUrl(
            NjustSession.jwcSsoService,
            mode: LaunchMode.externalApplication,
          ),
          icon: const Icon(Icons.open_in_browser_rounded),
          label: Text(l10n.selectionOpenJwc),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.selectionHint,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildError(BuildContext context, String error) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.errorContainer.withValues(alpha: 0.65),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(error, style: TextStyle(color: scheme.onErrorContainer)),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _loading ? null : (_needsLogin ? _openLogin : _load),
                child: Text(
                  _needsLogin ? context.l10n.evalGoLogin : context.l10n.evalRetry,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRound(
    BuildContext context,
    SelectionRound round,
    bool liquidGlass,
  ) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (label, color) = switch (round.statusAt(DateTime.now())) {
      SelectionRoundStatus.upcoming => (l10n.selectionUpcoming, scheme.tertiary),
      SelectionRoundStatus.open => (l10n.selectionOpen, scheme.primary),
      SelectionRoundStatus.ended => (l10n.selectionEnded, scheme.outline),
      SelectionRoundStatus.unknown => ('', scheme.outline),
    };
    final entry = round.entry;
    final details = [round.semester, round.category]
        .where((text) => text.isNotEmpty)
        .join(' · ');
    return LiquidGlassCard(
      enabled: liquidGlass,
      borderRadius: 16,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: entry == null ? null : () => _openRound(round, entry),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      [round.stageType, round.stage]
                          .where((text) => text.isNotEmpty)
                          .join(' · '),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    label,
                    style: TextStyle(color: color, fontWeight: FontWeight.w600),
                  ),
                  if (entry != null) const Icon(Icons.chevron_right_rounded),
                ],
              ),
              const SizedBox(height: 4),
              Text(details),
              const SizedBox(height: 4),
              Text(
                l10n.selectionPeriod(round.startText, round.endText),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
