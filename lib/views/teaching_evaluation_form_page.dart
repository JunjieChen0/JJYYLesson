import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/teaching_evaluation.dart';
import '../services/teaching_evaluation_service.dart';
import '../widgets/donate_action_button.dart';
import '../widgets/liquid_glass.dart';

/// Returned to the list when JWC may have changed.
enum EvaluationSent { saved, submitted, uncertain }

String describeEvaluationFailure(
  AppLocalizations l10n,
  EvaluationSendResult result,
) {
  if (result.state == EvaluationSendState.uncertain) return l10n.evalUncertain;
  if (result.isLocal) return result.message;
  return result.message.isEmpty
      ? l10n.evalRejectedNoReason
      : l10n.evalRejected(result.message);
}

/// Fills in one evaluation sheet. Nothing is sent until the student taps
/// save or confirms submission.
class TeachingEvaluationFormPage extends StatefulWidget {
  const TeachingEvaluationFormPage({
    super.key,
    required this.service,
    required this.task,
  });

  final TeachingEvaluationService service;
  final EvaluationTask task;

  @override
  State<TeachingEvaluationFormPage> createState() =>
      _TeachingEvaluationFormPageState();
}

class _TeachingEvaluationFormPageState
    extends State<TeachingEvaluationFormPage> {
  EvaluationForm? _form;
  bool _dirty = false;
  bool _sending = false;
  String? _error;
  late EvaluationTask _task = widget.task;

  /// The last send has no known outcome; check JWC before sending again.
  bool _uncertain = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_error != null) setState(() => _error = null);
    try {
      final form = await widget.service.fetchForm(widget.task);
      if (mounted) setState(() => _form = form);
    } catch (e) {
      if (!mounted) return;
      final reason = e is FormatException ? e.message : '$e';
      setState(() => _error = context.l10n.evalLoadFailed(reason));
    }
  }

  void _update(EvaluationForm form) => setState(() {
        _form = form;
        _dirty = true;
      });

  Future<bool> _confirm({
    required String title,
    required String body,
    required String action,
  }) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: body.isEmpty ? null : Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.evalCancel),
            ),
            FilledButton(
              key: const ValueKey('eval_confirm_btn'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  /// Settles an earlier uncertain send. Returns whether sending may go on.
  Future<bool> _resolveUncertain() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sending = true);
    EvaluationTask? now;
    try {
      now = await widget.service.refreshTask(_task);
    } catch (_) {
      // Still unknown: reported below.
    }
    if (!mounted) return false;
    setState(() => _sending = false);
    if (now == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.evalUncertain)));
      return false;
    }
    if (now.status == EvaluationStatus.submitted) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.evalSubmitted)));
      Navigator.pop(context, EvaluationSent.submitted);
      return false;
    }
    _task = now;
    return true;
  }

  Future<void> _send(EvaluationForm form, {required bool submit}) async {
    final l10n = context.l10n;
    if (_uncertain && !await _resolveUncertain()) return;
    if (!mounted) return;
    if (submit) {
      final confirmed = await _confirm(
        title: l10n.evalConfirmSubmitTitle,
        body: '${widget.task.courseName} · ${widget.task.teacher}\n'
            '${l10n.evalTotal(form.totalScore.toStringAsFixed(1))}\n\n'
            '${l10n.evalIrreversible}',
        action: l10n.evalSubmit,
      );
      if (!confirmed || !mounted) return;
    }
    setState(() => _sending = true);
    final messenger = ScaffoldMessenger.of(context);
    final result = await widget.service.send(_task, form, submit: submit);
    if (!mounted) return;
    setState(() {
      _sending = false;
      _uncertain = result.state == EvaluationSendState.uncertain;
    });
    final sent = switch (result.state) {
      EvaluationSendState.confirmed =>
        submit ? EvaluationSent.submitted : EvaluationSent.saved,
      _ => null,
    };
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          switch (sent) {
            EvaluationSent.submitted => l10n.evalSubmitted,
            EvaluationSent.saved => l10n.evalSaved,
            _ => describeEvaluationFailure(l10n, result),
          },
        ),
      ),
    );
    // Otherwise stay here so the answers are not lost.
    if (sent != null) Navigator.pop(context, sent);
  }

  Future<void> _onPopBlocked() async {
    if (_sending) return;
    final discard = await _confirm(
      title: context.l10n.evalDiscardTitle,
      body: '',
      action: context.l10n.evalDiscard,
    );
    if (discard && mounted) {
      Navigator.pop(context, _uncertain ? EvaluationSent.uncertain : null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final liquidGlass =
        AppScope.of(context).settingsViewModel.settings.liquidGlass;
    final form = _form;
    return PopScope<EvaluationSent>(
      canPop: !_dirty && !_sending && !_uncertain,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onPopBlocked();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (liquidGlass) const LiquidGlassBackdrop(),
          Scaffold(
            backgroundColor: liquidGlass ? Colors.transparent : null,
            appBar: AppBar(
              flexibleSpace:
                  liquidGlass ? const LiquidGlassAppBarBackground() : null,
              title: Text(widget.task.courseName),
              actions: const [DonateActionButton()],
            ),
            body: form == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: _error == null
                          ? const CircularProgressIndicator()
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_error!, textAlign: TextAlign.center),
                                const SizedBox(height: 12),
                                OutlinedButton(
                                  onPressed: _load,
                                  child: Text(context.l10n.evalRetry),
                                ),
                              ],
                            ),
                    ),
                  )
                : AbsorbPointer(
                    absorbing: _sending,
                    child: _buildQuestions(context, form, liquidGlass),
                  ),
            bottomNavigationBar:
                form == null ? null : _buildBottomBar(context, form),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestions(
    BuildContext context,
    EvaluationForm form,
    bool liquidGlass,
  ) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Text(
          '${widget.task.categoryName} · ${widget.task.teacher}',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        LiquidGlassCard(
          enabled: liquidGlass,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.evalQuickFill,
                style: theme.textTheme.titleSmall,
              ),
              Text(
                context.l10n.evalQuickFillHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  ActionChip(
                    key: const ValueKey('eval_fill_default'),
                    avatar: const Icon(Icons.auto_fix_high_rounded, size: 18),
                    label: Text(context.l10n.evalFillDefault),
                    onPressed: () => _update(form.fillDefault()),
                  ),
                  for (final (i, option) in form.questions.first.options.indexed)
                    ActionChip(
                      key: ValueKey('eval_fill_$i'),
                      label: Text(option.label),
                      onPressed: () => _update(form.fillAll(i)),
                    ),
                ],
              ),
            ],
          ),
        ),
        for (final (n, question) in form.questions.indexed)
          LiquidGlassCard(
            enabled: liquidGlass,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${n + 1}. ${question.title}'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final (i, option) in question.options.indexed)
                      ChoiceChip(
                        key: ValueKey('eval_option_${question.id}_$i'),
                        label: Text(option.label),
                        selected: question.selected == i,
                        onSelected: (_) => _update(form.select(question.id, i)),
                      ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context, EvaluationForm form) {
    final theme = Theme.of(context);
    final problem = form.problem;
    final canSend = problem == null && !_sending;
    return Material(
      color: theme.colorScheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${context.l10n.evalAnswered(form.answeredCount, form.questions.length)}'
                ' · ${context.l10n.evalTotal(form.totalScore.toStringAsFixed(1))}',
                style: theme.textTheme.titleSmall,
              ),
              if (_sending || problem != null)
                Text(
                  _sending
                      ? context.l10n.evalSending
                      : problem == EvaluationProblem.unanswered
                          ? context.l10n.evalProblemUnanswered
                          : context.l10n.evalProblemSameColumn,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: _sending ? null : theme.colorScheme.error,
                  ),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const ValueKey('eval_save_btn'),
                      onPressed:
                          canSend ? () => _send(form, submit: false) : null,
                      child: Text(context.l10n.evalSave),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey('eval_submit_btn'),
                      onPressed:
                          canSend ? () => _send(form, submit: true) : null,
                      child: Text(context.l10n.evalSubmit),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
