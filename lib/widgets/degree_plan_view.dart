import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/degree_plan.dart';
import '../repositories/degree_plan_repository.dart';
import '../services/degree_plan_service.dart';
import '../services/demo_mode_service.dart';
import '../services/network_error.dart';
import '../services/njust_session.dart';
import 'degree_plan_courses.dart';
import 'stat_widgets.dart';
import 'student_affairs_widgets.dart';

String _describeError(BuildContext context, Object error) {
  final l10n = context.l10n;
  return switch (error) {
    IdsLoginException(:final message) => message,
    JwcServerErrorException(:final message) => message,
    TimeoutException() => l10n.planNetworkError,
    _ when isNetworkUnreachableError(error) => l10n.planNetworkError,
    _ => l10n.planFailed,
  };
}

/// The “degree plan” tab of the scores page.
class DegreePlanView extends StatelessWidget {
  const DegreePlanView({super.key});

  @override
  Widget build(BuildContext context) {
    final loginVm = AppScope.of(context).loginViewModel;
    return ListenableBuilder(
      listenable: loginVm,
      builder: (context, _) => _PlanLoader(
        // Another account must not see the plan that was shown before.
        key: ValueKey((loginVm.isDemoMode, loginVm.lastStudentId)),
        isDemo: loginVm.isDemoMode,
        studentId: loginVm.lastStudentId,
      ),
    );
  }
}

/// Shows the plan kept on this device, and reads it from JWC when there is
/// none or the semester has changed.
class _PlanLoader extends StatefulWidget {
  const _PlanLoader({super.key, required this.isDemo, required this.studentId});

  final bool isDemo;
  final String studentId;

  @override
  State<_PlanLoader> createState() => _PlanLoaderState();
}

class _PlanLoaderState extends State<_PlanLoader> {
  static const _repository = DegreePlanRepository();

  bool _isReady = false;
  bool _isReading = false;
  DegreePlan? _plan;
  PlanGoals _goals = const PlanGoals();

  @override
  void initState() {
    super.initState();
    unawaited(_loadKept());
  }

  Future<void> _loadKept() async {
    final plan = widget.isDemo
        ? DemoModeService.demoPlan
        : await _repository.loadPlan(widget.studentId);
    final goals = widget.isDemo
        ? DemoModeService.demoPlanGoals
        : await _repository.loadGoals(widget.studentId);
    if (!mounted) return;
    setState(() {
      _plan = plan;
      _goals = goals;
      _isReady = true;
    });
    if (widget.isDemo || plan == null) return;
    final controller = AppScope.of(context);
    final semester = controller.scheduleViewModel.schedule.semester;
    if (semester.isNotEmpty &&
        semester != plan.semester &&
        controller.loginViewModel.hasSessionCookies) {
      await _reload(isSilent: true);
    }
  }

  Future<DegreePlan> _fetch() async {
    final controller = AppScope.of(context);
    final plan = await DegreePlanService(controller.session).fetch();
    return plan
        .withSemester(controller.scheduleViewModel.schedule.semester);
  }

  void _show(DegreePlan plan) {
    setState(() => _plan = plan);
    unawaited(_repository.savePlan(widget.studentId, plan));
  }

  Future<void> _reload({bool isSilent = false}) async {
    if (widget.isDemo || _isReading) return;
    setState(() => _isReading = true);
    try {
      final plan = await AppScope.of(context)
          .loginViewModel
          .runWithAutoRelogin(_fetch);
      if (mounted) _show(plan);
    } catch (e) {
      if (mounted && !isSilent) showXgMessage(context, _describeError(context, e));
    } finally {
      if (mounted) setState(() => _isReading = false);
    }
  }

  Future<void> _editGoals() async {
    final goals = await showDialog<PlanGoals>(
      context: context,
      builder: (_) => _GoalsDialog(goals: _goals),
    );
    if (goals == null || !mounted) return;
    setState(() => _goals = goals);
    if (!widget.isDemo) await _repository.saveGoals(widget.studentId, goals);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (!_isReady) return const Center(child: CircularProgressIndicator());
    final plan = _plan;
    if (plan == null) {
      return XgLoader<DegreePlan>(
        load: _fetch,
        onLoaded: _show,
        loginHint: l10n.planNeedsLogin,
        loadingHint: l10n.planLoading,
        describeError: _describeError,
        builder: (_, _) => const SizedBox.shrink(),
      );
    }
    final controller = AppScope.of(context);
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListenableBuilder(
        listenable: Listenable.merge([
          controller.scoresViewModel,
          controller.scheduleViewModel,
        ]),
        builder: (context, _) => _PlanContent(
          plan: plan,
          goals: _goals,
          progress: DegreeProgress.of(
            plan,
            scores: controller.scoresViewModel.baseScores,
            timetable: controller.scheduleViewModel.schedule.courses,
          ),
          onEditGoals: _editGoals,
          onReload: widget.isDemo || _isReading ? null : _reload,
        ),
      ),
    );
  }
}

class _PlanContent extends StatelessWidget {
  const _PlanContent({
    required this.plan,
    required this.goals,
    required this.progress,
    required this.onEditGoals,
    required this.onReload,
  });

  final DegreePlan plan;
  final PlanGoals goals;
  final DegreeProgress progress;
  final VoidCallback onEditGoals;
  final VoidCallback? onReload;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final muted = _mutedStyle(context);
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.list(
            children: plan.courses.isEmpty
                ? [XgCard(child: Text(l10n.planEmpty))]
                : [
                    _OverviewCard(plan: plan, progress: progress),
                    _ElectivesCard(
                      progress: progress,
                      goals: goals,
                      onEdit: onEditGoals,
                    ),
                    _NaturesCard(progress: progress),
                  ],
          ),
        ),
        if (plan.courses.isNotEmpty)
          DegreePlanCourses(entries: progress.entries),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
          sliver: SliverList.list(
            children: [
              Text(l10n.planNote, style: muted),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const ValueKey('plan_reload'),
                  onPressed: onReload,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(l10n.planReload),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

TextStyle? _mutedStyle(BuildContext context) {
  final theme = Theme.of(context);
  return theme.textTheme.bodySmall
      ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
}

String _tallyText(AppLocalizations l10n, PlanTally done, PlanTally all) =>
    l10n.planTally(
      done.count,
      all.count,
      formatCredits(done.credits),
      formatCredits(all.credits),
    );

/// How far the required courses are.
class _OverviewCard extends StatelessWidget {
  const _OverviewCard({required this.plan, required this.progress});

  final DegreePlan plan;
  final DegreeProgress progress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final muted = _mutedStyle(context);
    PlanTally required([PlanStatus? status]) =>
        progress.ofKind(PlanKind.required, status);
    final all = required();
    final passed = required(PlanStatus.passed);
    final current = required(PlanStatus.current);
    final failed = required(PlanStatus.failed);
    final open = required(PlanStatus.open);
    final inProgress =
        progress.tally((e) => e.status == PlanStatus.current).credits;
    double share(double credits) => all.credits == 0 ? 0 : credits / all.credits;
    final earned = progress.earnedCredits;
    final official = plan.earnedCredits;

    return XgCard(
      title: l10n.planOverview,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatNumbers([
            (label: l10n.planEarned, value: formatCredits(earned)),
            (
              label: l10n.planRequiredDone,
              value: '${(share(passed.credits) * 100).toStringAsFixed(1)}%',
            ),
            (label: l10n.planInProgress, value: formatCredits(inProgress)),
          ]),
          const SizedBox(height: 8),
          _LabelledValue(
            label: l10n.planRequired,
            value: _tallyText(l10n, passed, all),
          ),
          // The lighter part is what this semester will add.
          ExcludeSemantics(
            child: Stack(
              children: [
                LinearProgressIndicator(
                  value: share(passed.credits + current.credits),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                  color: scheme.primary.withValues(alpha: 0.35),
                  backgroundColor: scheme.primary.withValues(alpha: 0.1),
                ),
                LinearProgressIndicator(
                  value: share(passed.credits),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                  backgroundColor: Colors.transparent,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.planRemaining(
              current.count,
              formatCredits(current.credits),
              open.count,
              formatCredits(open.credits),
            ),
            style: muted,
          ),
          if (failed.count > 0)
            Text(
              l10n.planNotPassed(failed.count, formatCredits(failed.credits)),
              style: muted?.copyWith(color: scheme.error),
            ),
          if (plan.degreeGpa.isNotEmpty)
            Text(l10n.planGpa(plan.degreeGpa), style: muted),
          if (official != null && (official - earned).abs() > 0.05)
            Text(
              l10n.planMismatch(formatCredits(official)),
              style: muted?.copyWith(color: scheme.error),
            ),
        ],
      ),
    );
  }
}

/// A label and its value, on two lines if they do not fit on one.
class _LabelledValue extends StatelessWidget {
  const _LabelledValue({required this.label, required this.value, this.share});

  final String label;
  final String value;

  /// Draws a bar of this length below.
  final double? share;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(label),
                Text(value, style: _mutedStyle(context)),
              ],
            ),
            if (share case final share?)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: share.clamp(0, 1).toDouble(),
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.1),
                  ),
                ),
              ),
          ],
        ),
      );
}

class _ElectivesCard extends StatelessWidget {
  const _ElectivesCard({
    required this.progress,
    required this.goals,
    required this.onEdit,
  });

  final DegreeProgress progress;
  final PlanGoals goals;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final limited = progress.ofKind(PlanKind.limited);
    final taken = progress.ofKind(PlanKind.limited, PlanStatus.passed);
    return XgCard(
      title: l10n.planElectives,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (label, credits, goal) in [
            (l10n.planGeneral, progress.generalElectives, goals.general),
            (l10n.planMajor, progress.majorElectives, goals.major),
          ])
            if (goal == null || goal == 0)
              _LabelledValue(
                label: label,
                value: l10n.planCredits(formatCredits(credits)),
              )
            else
              _LabelledValue(
                label: label,
                value: credits >= goal
                    ? l10n.planGoalMet(formatCredits(credits), formatCredits(goal))
                    : l10n.planOfGoal(
                        formatCredits(credits),
                        formatCredits(goal),
                        formatCredits(goal - credits),
                      ),
                share: credits / goal,
              ),
          if (limited.count > 0)
            _LabelledValue(
              label: l10n.planLimited,
              value: l10n.planLimitedInfo(
                taken.count,
                formatCredits(taken.credits),
                limited.count,
              ),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const ValueKey('plan_goals'),
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text(l10n.planSetGoals),
            ),
          ),
        ],
      ),
    );
  }
}

class _NaturesCard extends StatelessWidget {
  const _NaturesCard({required this.progress});

  final DegreeProgress progress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final natures = {for (final e in progress.entries) e.course.nature};
    final rows = [
      for (final nature in natures)
        (
          nature: nature,
          all: progress.tally((e) => e.course.nature == nature),
          passed: progress.tally(
            (e) => e.course.nature == nature && e.status == PlanStatus.passed,
          ),
        ),
    ]..sort((a, b) => b.all.credits.compareTo(a.all.credits));
    return XgCard(
      title: l10n.planByNature,
      child: Column(
        children: [
          for (final (:nature, :all, :passed) in rows)
            _LabelledValue(
              label: nature.isEmpty ? l10n.planUnclassified : nature,
              value: _tallyText(l10n, passed, all),
              share: all.credits == 0 ? 0 : passed.credits / all.credits,
            ),
        ],
      ),
    );
  }
}

class _GoalsDialog extends StatefulWidget {
  const _GoalsDialog({required this.goals});

  final PlanGoals goals;

  @override
  State<_GoalsDialog> createState() => _GoalsDialogState();
}

class _GoalsDialogState extends State<_GoalsDialog> {
  static const double _maxGoal = 200;

  final _form = GlobalKey<FormState>();
  late final _general = TextEditingController(text: _initial(widget.goals.general));
  late final _major = TextEditingController(text: _initial(widget.goals.major));

  static String _initial(double? goal) => goal == null ? '' : formatCredits(goal);

  @override
  void dispose() {
    _general.dispose();
    _major.dispose();
    super.dispose();
  }

  String? _validate(String? text) {
    if (text == null || text.trim().isEmpty) return null;
    final value = double.tryParse(text.trim());
    return value == null || value < 0 || value > _maxGoal
        ? context.l10n.planGoalInvalid
        : null;
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      PlanGoals(
        general: double.tryParse(_general.text.trim()),
        major: double.tryParse(_major.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.planSetGoals),
      content: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.planGoalsHint),
              for (final (key, label, controller) in [
                ('plan_goal_general', l10n.planGeneral, _general),
                ('plan_goal_major', l10n.planMajor, _major),
              ])
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: TextFormField(
                    key: ValueKey(key),
                    controller: controller,
                    decoration: InputDecoration(labelText: label),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    validator: _validate,
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.commonSave)),
      ],
    );
  }
}
