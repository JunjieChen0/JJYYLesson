import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/teaching_evaluation.dart';
import '../services/njust_session.dart';
import '../services/teaching_evaluation_service.dart';
import '../widgets/donate_action_button.dart';
import '../widgets/liquid_glass.dart';
import 'login_page.dart';
import 'teaching_evaluation_form_page.dart';

/// Lists the evaluation sheets of the current term and submits saved drafts.
class TeachingEvaluationPage extends StatefulWidget {
  const TeachingEvaluationPage({
    super.key,
    this.courseCode = '',
    this.courseName = '',
  });

  /// When set, only this course is listed until the filter is removed.
  final String courseCode;
  final String courseName;

  @override
  State<TeachingEvaluationPage> createState() => _TeachingEvaluationPageState();
}

class _TeachingEvaluationPageState extends State<TeachingEvaluationPage> {
  late final TeachingEvaluationService _service;
  EvaluationOverview? _overview;
  bool _initialized = false;
  bool _loading = false;
  bool _needsLogin = false;
  String? _error;
  late bool _filtered = widget.courseName.isNotEmpty;

  /// 1-based position and size of the running batch.
  (int, int)? _batch;

  /// The running batch fills in drafts instead of submitting them.
  bool _filling = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final controller = AppScope.of(context);
    final loginVm = controller.loginViewModel;
    _service = loginVm.isDemoMode
        ? DemoTeachingEvaluationService(controller.session)
        : TeachingEvaluationService(
            controller.session,
            read: loginVm.runWithAutoRelogin,
          );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  /// Loads everything, or just the lists holding [changed] sheets.
  Future<void> _load({List<EvaluationTask> changed = const []}) async {
    final previous = _overview;
    setState(() {
      _loading = true;
      _needsLogin = false;
      _error = null;
    });
    try {
      final overview = previous == null || changed.isEmpty
          ? await _service.fetchOverview()
          : await _service.refreshLists(previous, changed);
      if (mounted) setState(() => _overview = overview);
    } on IdsLoginException catch (e) {
      if (!mounted) return;
      setState(() {
        _needsLogin = true;
        _error = e.message;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = context.l10n.evalLoadFailed(_describe(e)));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  static String _describe(Object error) =>
      error is FormatException ? error.message : '$error';

  bool _matches(EvaluationTask task) => widget.courseCode.isNotEmpty
      ? task.courseCode == widget.courseCode
      : task.courseName == widget.courseName;

  Future<void> _openLogin() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const LoginPage(isGate: false)),
    );
    if (!mounted) return;
    // The account may have changed: never act on the previous list.
    setState(() => _overview = null);
    await _load();
  }

  Future<void> _openTask(EvaluationTask task) async {
    final sent = await Navigator.push<EvaluationSent>(
      context,
      MaterialPageRoute(
        builder: (_) => TeachingEvaluationFormPage(service: _service, task: task),
      ),
    );
    if (!mounted || sent == null) return;
    await _load(changed: [task]);
    if (sent == EvaluationSent.submitted) await _refreshScores();
  }

  /// Submitting unlocks grades, so pull them right away.
  Future<void> _refreshScores() async {
    if (!mounted) return;
    final loginVm = AppScope.of(context).loginViewModel;
    if (loginVm.isDemoMode || loginVm.isBusy) return;
    await loginVm.syncWithExistingSession(syncSchedule: false, syncExams: false);
  }

  Future<void> _fillAll(EvaluationOverview overview) async {
    final pending = overview.pending;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.evalFillAllTitle(pending.length)),
        content: Text(l10n.evalFillAllBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.evalCancel),
          ),
          FilledButton(
            key: const ValueKey('eval_fill_all_confirm_btn'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.evalFillAllConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _filling = true;
      _batch = (1, pending.length);
    });
    final result = await _service.saveDefaultDrafts(
      overview,
      onProgress: (index, total) {
        if (mounted) setState(() => _batch = (index + 1, total));
      },
    );
    if (!mounted) return;
    await _load(changed: pending);
    if (!mounted) return;
    setState(() {
      _filling = false;
      _batch = null;
    });

    // Count what JWC now shows, not what was sent.
    final ids = {for (final t in pending) t.id};
    final left = _overview!.pending.where((t) => ids.contains(t.id)).length;
    final stopped = result.state != EvaluationSendState.confirmed;
    final reason = stopped
        ? describeEvaluationFailure(l10n, result)
        : result.message.isEmpty || result.message.contains('成功')
            ? l10n.evalFillNotStored
            : l10n.evalRejected(result.message);
    // A shared row looks saved as soon as one of its sheets is.
    final isCountReliable = !stopped || !pending.any((t) => t.sharesRow);
    final message = _error != null
        ? l10n.evalUncertain
        : !isCountReliable
            ? reason
            : left == 0 && !stopped
                ? l10n.evalFillAllDone(pending.length)
                : l10n.evalFillAllPartial(
                    pending.length - left,
                    pending.length,
                    reason,
                  );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 6)),
    );
  }

  Future<void> _submitDrafts(List<EvaluationTask> drafts) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.evalConfirmBatchTitle(drafts.length)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.evalIrreversible,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: 8),
              for (final t in drafts)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text(
                    '${t.courseName} · ${t.teacher}\n'
                    '${t.categoryName} · ${context.l10n.evalTotal(t.scoreText)}',
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.evalCancel),
          ),
          FilledButton(
            key: const ValueKey('eval_batch_confirm_btn'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.evalSubmit),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _batch = (1, drafts.length));
    String message;
    try {
      final results = await _service.submitDrafts(
        drafts,
        onProgress: (index) {
          if (mounted) setState(() => _batch = (index + 1, drafts.length));
        },
      );
      if (!mounted) return;
      final done = results
          .where((r) => r.state == EvaluationSendState.confirmed)
          .length;
      message = done == drafts.length
          ? context.l10n.evalBatchDone(done)
          : context.l10n.evalBatchStopped(
              done,
              drafts[results.length - 1].courseName,
              describeEvaluationFailure(context.l10n, results.last),
            );
    } catch (e) {
      if (!mounted) return;
      message = context.l10n.evalLoadFailed(_describe(e));
    }
    setState(() => _batch = null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 6)),
    );
    await _load(changed: drafts);
    await _refreshScores();
  }

  @override
  Widget build(BuildContext context) {
    final liquidGlass =
        AppScope.of(context).settingsViewModel.settings.liquidGlass;
    final batch = _batch;
    return PopScope(
      canPop: batch == null,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (liquidGlass) const LiquidGlassBackdrop(),
          Scaffold(
            backgroundColor: liquidGlass ? Colors.transparent : null,
            appBar: AppBar(
              flexibleSpace:
                  liquidGlass ? const LiquidGlassAppBarBackground() : null,
              title: Text(context.l10n.evalTitle),
              actions: [
                IconButton(
                  tooltip: context.l10n.evalRefresh,
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: _loading || batch != null ? null : _load,
                ),
                const DonateActionButton(),
              ],
            ),
            body: Column(
              children: [
                if (_loading || batch != null) const LinearProgressIndicator(),
                Expanded(child: _buildBody(context, liquidGlass)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, bool liquidGlass) {
    final overview = _overview;
    final error = _error;
    final hasMatch = overview?.tasks.any(_matches) ?? false;
    final tasks = overview == null
        ? const <EvaluationTask>[]
        : _filtered && hasMatch
            ? overview.tasks.where(_matches).toList()
            : overview.tasks;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
      children: [
        if (error != null) _buildError(context, error),
        if (overview != null) ...[
          _buildSummary(context, overview, liquidGlass),
          if (_filtered)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: hasMatch
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: InputChip(
                        label: Text(
                          context.l10n.evalOnlyCourse(widget.courseName),
                        ),
                        onDeleted: () => setState(() => _filtered = false),
                      ),
                    )
                  : Text(context.l10n.evalCourseNotFound),
            ),
          if (tasks.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(child: Text(context.l10n.evalEmpty)),
            ),
          for (final (i, task) in tasks.indexed) ...[
            if (i == 0 || tasks[i - 1].categoryName != task.categoryName)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
                child: Text(
                  task.categoryName,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            _buildTask(context, task, liquidGlass),
          ],
        ],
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
                onPressed: _loading || _batch != null
                    ? null
                    : (_needsLogin ? _openLogin : _load),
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

  Widget _buildSummary(
    BuildContext context,
    EvaluationOverview overview,
    bool liquidGlass,
  ) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final total = overview.tasks.length;
    final drafts = overview.drafts;
    final pending = overview.pending;
    final batch = _batch;
    return LiquidGlassCard(
      enabled: liquidGlass,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.l10n.evalProgress(overview.submittedCount, total),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (total > 0) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(value: overview.submittedCount / total),
          ],
          if (overview.startDate.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              context.l10n.evalPeriod(overview.startDate, overview.endDate),
              style: muted,
            ),
          ],
          const SizedBox(height: 4),
          Text(context.l10n.evalHint, style: muted),
          if (overview.incomplete) ...[
            const SizedBox(height: 4),
            Text(
              context.l10n.evalIncomplete,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
          if (pending.isNotEmpty) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const ValueKey('eval_fill_all_btn'),
              onPressed:
                  _loading || batch != null ? null : () => _fillAll(overview),
              icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
              label: Text(
                batch != null && _filling
                    ? context.l10n.evalFillAllProgress(batch.$1, batch.$2)
                    : context.l10n.evalFillAll(pending.length),
              ),
            ),
          ],
          if (drafts.isNotEmpty) ...[
            const SizedBox(height: 10),
            FilledButton(
              key: const ValueKey('eval_batch_btn'),
              onPressed: _loading || batch != null
                  ? null
                  : () => _submitDrafts(drafts),
              child: Text(
                batch != null && !_filling
                    ? context.l10n.evalBatchProgress(batch.$1, batch.$2)
                    : context.l10n.evalSubmitDrafts(drafts.length),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTask(
    BuildContext context,
    EvaluationTask task,
    bool liquidGlass,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final (label, color) = switch (task.status) {
      EvaluationStatus.pending => (context.l10n.evalStatusPending, scheme.error),
      EvaluationStatus.saved => (context.l10n.evalStatusSaved, scheme.tertiary),
      EvaluationStatus.submitted => (
          context.l10n.evalStatusSubmitted,
          scheme.primary,
        ),
    };
    final isDone = task.status == EvaluationStatus.submitted;
    return LiquidGlassCard(
      enabled: liquidGlass,
      borderRadius: 16,
      child: ListTile(
        title: Text(
          task.courseName,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(task.teacher),
        trailing: Text(
          label,
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
        onTap: isDone || _loading || _batch != null
            ? null
            : () => _openTask(task),
      ),
    );
  }
}
