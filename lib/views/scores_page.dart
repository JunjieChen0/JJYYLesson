import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/cet_score_entry.dart';
import '../models/curriculum_progress.dart';
import '../models/score_entry.dart';
import '../services/curriculum_progress_service.dart';
import '../services/njust_jwc_service.dart';
import '../services/njust_session.dart';
import '../viewmodels/scores_view_model.dart';
import '../widgets/app_about_dialog.dart';
import '../widgets/credit_progress_view.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/score_edit_dialog.dart';
import '../views/semester_report_page.dart';
import '../views/teaching_evaluation_page.dart';
import '../widgets/donate_action_button.dart';

class ScoresPage extends StatefulWidget {
  const ScoresPage({super.key});

  @override
  State<ScoresPage> createState() => _ScoresPageState();
}

class _ScoresPageState extends State<ScoresPage> {
  int _tabIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  CurriculumTargetConfig _targetConfig = const CurriculumTargetConfig();
  bool _syncingPlan = false;

  @override
  void initState() {
    super.initState();
    CurriculumProgressService.loadTargets().then((cfg) {
      if (mounted) {
        setState(() => _targetConfig = cfg);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _semesterDisplayLabel(BuildContext context, String sem) {
    if (sem == ScoresViewModel.allSemesters) return context.l10n.scoresAllSemesters;
    if (sem == ScoresViewModel.simulatedSemester) return context.l10n.scoresSimulatedSemester;
    if (sem == ScoresViewModel.otherSemester) return context.l10n.scoresOtherSemester;
    return sem;
  }

  Future<void> _importCurriculumPlan(BuildContext context) async {
    final controller = AppScope.of(context);
    if (controller.loginViewModel.isDemoMode) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.scoresDemoNoImport)),
      );
      return;
    }
    setState(() => _syncingPlan = true);
    try {
      final jwc = NjustJwcService(controller.session);
      final parsed = await controller.loginViewModel
          .runWithAutoRelogin(jwc.fetchCurriculumPlanTargets);
      if (parsed != null) {
        await CurriculumProgressService.saveTargets(parsed);
        if (mounted) {
          setState(() => _targetConfig = parsed);
        }
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                context.l10n.scoresPlanImported(parsed.totalRequiredCredits.toStringAsFixed(0)),
              ),
            ),
          );
        }
      } else if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.scoresPlanNotParsed)),
        );
      }
    } on IdsLoginException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.scoresSessionUnauthorized(e.message))),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.scoresPlanFetchFailed('$e'))),
        );
      }
    } finally {
      if (mounted) setState(() => _syncingPlan = false);
    }
  }

  Future<void> _editCurriculumTargets(BuildContext context) async {
    final updated = await showDialog<CurriculumTargetConfig>(
      context: context,
      builder: (_) => _CurriculumTargetEditDialog(initial: _targetConfig),
    );
    if (updated != null) {
      // In demo mode the edit is shown but never overwrites the real targets.
      if (context.mounted &&
          !AppScope.of(context).loginViewModel.isDemoMode) {
        await CurriculumProgressService.saveTargets(updated);
      }
      if (mounted) {
        setState(() => _targetConfig = updated);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final vm = controller.scoresViewModel;
    final settingsVm = controller.settingsViewModel;
    final scheduleVm = controller.scheduleViewModel;
    final scheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: Listenable.merge([vm, settingsVm, scheduleVm]),
      builder: (context, _) {
        final liquidGlass = settingsVm.settings.liquidGlass;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final summary = vm.filteredSummary;
        final scores = vm.filteredScores;
        final cetScores = vm.cetScores;
        final cetSummary = vm.cetSummary;
        final useSemesterGrouping =
            vm.selectedSemester == ScoresViewModel.allSemesters &&
            vm.sortMode == ScoreSortMode.defaultOrder;

        if (_searchController.text != vm.searchQuery &&
            vm.searchQuery.isEmpty) {
          _searchController.clear();
        }

        return Scaffold(
          backgroundColor: liquidGlass ? Colors.transparent : null,
          appBar: AppBar(
            flexibleSpace:
                liquidGlass ? const LiquidGlassAppBarBackground() : null,
            titleSpacing: 14,
            title: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(context.l10n.scoresTitle),
            ),
            actions: [
              if (_tabIndex == 0) ...[
                IconButton(
                  tooltip: context.l10n.scoresPosterTooltip,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  constraints: const BoxConstraints(
                    minWidth: 34,
                    minHeight: 36,
                  ),
                  icon: const Icon(Icons.auto_graph_rounded),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const SemesterReportPage(),
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('scores_scale_info_btn'),
                  tooltip: context.l10n.scoresRulesTooltip,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  constraints: const BoxConstraints(
                    minWidth: 34,
                    minHeight: 36,
                  ),
                  icon: const Icon(Icons.rule_rounded),
                  onPressed: () => _showGradeScaleSheet(context, vm),
                ),
                if (vm.simulationMode)
                  IconButton(
                    tooltip: context.l10n.scoresResetSimulation,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    constraints: const BoxConstraints(
                      minWidth: 34,
                      minHeight: 36,
                    ),
                    icon: const Icon(Icons.restart_alt_rounded),
                    onPressed: () => vm.resetSimulations(),
                  ),
                Padding(
                  padding: const EdgeInsets.only(right: 2),
                  child: KeyedSubtree(
                    key: controller.tourAnchors.scoresSimSwitchKey,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: () =>
                              vm.toggleSimulationMode(!vm.simulationMode),
                          child: Text(context.l10n.scoresSimulate, style: const TextStyle(fontSize: 13)),
                        ),
                        Transform.scale(
                          scale: 0.85,
                          child: Switch(
                            key: const ValueKey('scores_sim_switch'),
                            value: vm.simulationMode,
                            onChanged: (v) => vm.toggleSimulationMode(v),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const DonateActionButton(compact: true),
              const AppAboutActionButton(
                key: ValueKey('about_action_scores'),
                compact: true,
              ),
            ],
          ),
          floatingActionButton: _tabIndex == 0 && vm.simulationMode
              ? FloatingActionButton.extended(
                  onPressed: () async {
                    final created = await ScoreEditDialog.addSimulated(
                      context,
                      levelStandard: vm.levelStandard,
                    );
                    if (created != null) {
                      await vm.addSimulatedScore(created);
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: Text(context.l10n.scoresAddSimulatedCourse),
                )
              : null,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              SegmentedButton<int>(
                showSelectedIcon: false,
                style: ButtonStyle(
                  padding: WidgetStateProperty.all(
                    const EdgeInsets.symmetric(horizontal: 6),
                  ),
                ),
                segments: [
                  ButtonSegment<int>(
                    value: 0,
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(context.l10n.scoresTabCourses),
                    ),
                  ),
                  ButtonSegment<int>(
                    value: 1,
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        cetScores.isNotEmpty
                            ? context.l10n.scoresTabCetCount(cetScores.length)
                            : context.l10n.scoresTabCet,
                      ),
                    ),
                  ),
                  ButtonSegment<int>(
                    value: 2,
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(context.l10n.scoresTabProgress),
                    ),
                  ),
                ],
                selected: {_tabIndex},
                onSelectionChanged: (s) => setState(() => _tabIndex = s.first),
              ),
              const SizedBox(height: 12),
              if (_tabIndex == 0) ...[
                _buildScoresHeroCard(
                  context,
                  vm: vm,
                  summary: summary,
                  liquidGlass: liquidGlass,
                  isDark: isDark,
                ),
                if (vm.simulationMode) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.tertiaryContainer.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.science_outlined,
                          size: 16,
                          color: scheme.onTertiaryContainer,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.l10n.scoresSimulationHint,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: scheme.onTertiaryContainer,
                                    ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                _buildSemesterChips(vm),
                const SizedBox(height: 8),
                _buildSearchAndSortBar(context, vm, scheme),
                const SizedBox(height: 8),
                _buildAttributeFilterRow(context, vm, scheme),
                const SizedBox(height: 10),
                if (scores.isEmpty)
                  _buildScoresEmptyState(context, vm, scheme)
                else if (useSemesterGrouping) ...[
                  for (final group in vm.groupedFilteredScores) ...[
                    _buildSemesterSectionHeader(
                      context,
                      vm: vm,
                      semester: group.key,
                      entries: group.value,
                      liquidGlass: liquidGlass,
                    ),
                    if (!vm.isSemesterCollapsed(group.key))
                      for (final entry in group.value)
                        _buildCourseScoreCard(
                          context,
                          vm,
                          entry,
                          liquidGlass: liquidGlass,
                          showSemesterTag: false,
                        ),
                    const SizedBox(height: 6),
                  ],
                ] else ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6, left: 2),
                    child: Text(
                      context.l10n.scoresListSummary(scores.length, vm.sortMode.label),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                  for (final entry in scores)
                    _buildCourseScoreCard(
                      context,
                      vm,
                      entry,
                      liquidGlass: liquidGlass,
                      showSemesterTag: vm.selectedSemester == ScoresViewModel.allSemesters,
                    ),
                ],
              ] else if (_tabIndex == 1) ...[
                _buildCetHeroCard(
                  context,
                  cetSummary: cetSummary,
                  liquidGlass: liquidGlass,
                  isDark: isDark,
                ),
                const SizedBox(height: 12),
                if (cetScores.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 40,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.translate_rounded,
                          size: 42,
                          color: scheme.outline,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          context.l10n.scoresCetEmpty,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          context.l10n.scoresCetEmptyHint,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                        ),
                      ],
                    ),
                  )
                else
                  for (final entry in cetScores)
                    _buildCetCard(context, entry, liquidGlass: liquidGlass),
              ] else ...[
                CreditProgressView(
                  summary: CurriculumProgressService.compute(
                    scores: vm.baseScores,
                    currentCourses: scheduleVm.schedule.courses,
                    catalog: scheduleVm.catalog,
                    targets: _targetConfig,
                  ),
                  liquidGlass: liquidGlass,
                  isDark: isDark,
                  syncingPlan: _syncingPlan,
                  onImportFromJwc: () => _importCurriculumPlan(context),
                  onEditTargets: () => _editCurriculumTargets(context),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildScoresHeroCard(
    BuildContext context, {
    required ScoresViewModel vm,
    required GpaSummary summary,
    required bool liquidGlass,
    required bool isDark,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final fg = scheme.onPrimaryContainer;
    final hasGpa = summary.gpaCredits > 0;
    final hasAvg = summary.scoreCredits > 0;
    final gpaProgress = hasGpa ? (summary.gpa4Scale / 4.0).clamp(0.0, 1.0) : 0.0;

    return LiquidGlassCard(
      enabled: liquidGlass,
      tintColor: scheme.primaryContainer.withValues(
        alpha: isDark ? 0.44 : 0.48,
      ),
      accentColor: scheme.primary,
      cardColor: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        vm.selectedSemester == ScoresViewModel.allSemesters
                            ? context.l10n.scoresOverall
                            : vm.selectedSemester == ScoresViewModel.simulatedSemester
                                ? context.l10n.scoresSimulatedSemester
                                : vm.selectedSemester == ScoresViewModel.otherSemester
                                    ? context.l10n.scoresOtherSemester
                                    : context.l10n.scoresSemesterLabel(vm.selectedSemester),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: fg,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      if (vm.simulationMode)
                        _heroTag(
                          context,
                          label: context.l10n.scoresTagSimulating,
                          bg: scheme.tertiary.withValues(alpha: 0.18),
                          fg: fg,
                        ),
                      if (vm.hasActiveSubFilter)
                        _heroTag(
                          context,
                          label: context.l10n.scoresTagFiltered,
                          bg: fg.withValues(alpha: 0.12),
                          fg: fg,
                        ),
                    ],
                  ),
                ),
                InkWell(
                  key: const ValueKey('scores_scale_pill'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _showGradeScaleSheet(context, vm),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: fg.withValues(alpha: 0.11),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          context.l10n.scoresConversionTable,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: fg,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 14,
                          color: fg,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.scoresGpaOutOf4,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: fg.withValues(alpha: 0.78),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          hasGpa ? summary.gpa4Scale.toStringAsFixed(2) : '--',
                          style: TextStyle(
                            fontSize: 28,
                            height: 1.05,
                            fontWeight: FontWeight.w800,
                            color: fg,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: gpaProgress,
                          minHeight: 4,
                          backgroundColor: fg.withValues(alpha: 0.14),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            fg.withValues(alpha: 0.88),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 48,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  color: fg.withValues(alpha: 0.16),
                ),
                Expanded(
                  flex: 9,
                  child: Row(
                    children: [
                      _heroSubStat(
                        label: context.l10n.scoresWeightedAverage,
                        value: hasAvg
                            ? summary.weightedAverage.toStringAsFixed(1)
                            : '--',
                        fg: fg,
                      ),
                      _heroSubStat(
                        label: context.l10n.scoresEarnedCredits,
                        value: _formatCredit(summary.passedCredits),
                        sub: summary.totalCredits > summary.passedCredits
                            ? context.l10n.scoresTotalOf(_formatCredit(summary.totalCredits))
                            : null,
                        fg: fg,
                      ),
                      _heroSubStat(
                        label: context.l10n.scoresPassedCount,
                        value: '${summary.passedCount}/${summary.courseCount}',
                        sub: summary.failedCount > 0
                            ? context.l10n.scoresFailedCount(summary.failedCount)
                            : null,
                        subColor: scheme.error,
                        fg: fg,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => _showGradeScaleSheet(context, vm),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Icon(
                      Icons.tune_rounded,
                      size: 13,
                      color: fg.withValues(alpha: 0.72),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        context.l10n.scoresLevelConversion(vm.levelStandard.shortLabel),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: fg.withValues(alpha: 0.78),
                        ),
                      ),
                    ),
                    Text(
                      context.l10n.scoresSwitch,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: fg.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroTag(
    BuildContext context, {
    required String label,
    required Color bg,
    required Color fg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }

  Widget _heroSubStat({
    required String label,
    required String value,
    required Color fg,
    String? sub,
    Color? subColor,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: fg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: fg.withValues(alpha: 0.76),
            ),
          ),
          if (sub != null)
            Text(
              sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: subColor ?? fg.withValues(alpha: 0.68),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSemesterChips(ScoresViewModel vm) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: vm.semesters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final sem = vm.semesters[idx];
          return ChoiceChip(
            label: Text(_semesterDisplayLabel(context, sem)),
            selected: sem == vm.selectedSemester,
            visualDensity: const VisualDensity(horizontal: -1, vertical: -2),
            onSelected: (_) => vm.selectSemester(sem),
          );
        },
      ),
    );
  }

  Widget _buildSearchAndSortBar(
    BuildContext context,
    ScoresViewModel vm,
    ColorScheme scheme,
  ) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 40,
            child: TextField(
              key: const ValueKey('scores_search_field'),
              controller: _searchController,
              onChanged: vm.setSearchQuery,
              textInputAction: TextInputAction.search,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText: context.l10n.scoresSearchHint,
                hintStyle: TextStyle(
                  fontSize: 13,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
                ),
                prefixIcon: const Icon(Icons.search_rounded, size: 18),
                suffixIcon: vm.searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: context.l10n.scoresClearSearch,
                        icon: const Icon(Icons.close_rounded, size: 16),
                        onPressed: () {
                          _searchController.clear();
                          vm.setSearchQuery('');
                        },
                      )
                    : null,
                isDense: true,
                filled: true,
                fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        PopupMenuButton<ScoreSortMode>(
          key: const ValueKey('scores_sort_btn'),
          tooltip: context.l10n.scoresSortTooltip,
          initialValue: vm.sortMode,
          onSelected: vm.setSortMode,
          itemBuilder: (_) => [
            for (final mode in ScoreSortMode.values)
              PopupMenuItem<ScoreSortMode>(
                value: mode,
                child: Row(
                  children: [
                    Icon(
                      mode == vm.sortMode
                          ? Icons.check_rounded
                          : Icons.sort_rounded,
                      size: 16,
                      color: mode == vm.sortMode
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(mode.label),
                  ],
                ),
              ),
          ],
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              color: vm.sortMode == ScoreSortMode.defaultOrder
                  ? scheme.surfaceContainerHighest.withValues(alpha: 0.45)
                  : scheme.secondaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.swap_vert_rounded,
                  size: 17,
                  color: vm.sortMode == ScoreSortMode.defaultOrder
                      ? scheme.onSurfaceVariant
                      : scheme.onSecondaryContainer,
                ),
                const SizedBox(width: 4),
                Text(
                  vm.sortMode.shortLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: vm.sortMode == ScoreSortMode.defaultOrder
                        ? scheme.onSurfaceVariant
                        : scheme.onSecondaryContainer,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAttributeFilterRow(
    BuildContext context,
    ScoresViewModel vm,
    ColorScheme scheme,
  ) {
    final failedCount = vm.failedCountInSelectedSemester;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final filter in ScoreAttributeFilter.values) ...[
            ChoiceChip(
              label: Text(
                filter == ScoreAttributeFilter.failed && failedCount > 0
                    ? '${filter.label} ($failedCount)'
                    : filter.label,
              ),
              selected: vm.attributeFilter == filter,
              visualDensity: const VisualDensity(horizontal: -2, vertical: -3),
              labelStyle: TextStyle(
                fontSize: 12,
                color: filter == ScoreAttributeFilter.failed &&
                        vm.attributeFilter != filter &&
                        failedCount > 0
                    ? scheme.error
                    : null,
              ),
              onSelected: (_) => vm.setAttributeFilter(filter),
            ),
            const SizedBox(width: 6),
          ],
          if (vm.hasActiveSubFilter)
            ActionChip(
              avatar: const Icon(Icons.filter_alt_off_rounded, size: 15),
              label: Text(context.l10n.scoresResetFilters),
              visualDensity: const VisualDensity(horizontal: -2, vertical: -3),
              labelStyle: const TextStyle(fontSize: 12),
              onPressed: () {
                _searchController.clear();
                vm.clearSubFilters();
              },
            ),
        ],
      ),
    );
  }

  Widget _buildScoresEmptyState(
    BuildContext context,
    ScoresViewModel vm,
    ColorScheme scheme,
  ) {
    final isTotallyEmpty = vm.effectiveScores.isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      child: Column(
        children: [
          Icon(
            isTotallyEmpty
                ? Icons.school_outlined
                : Icons.manage_search_rounded,
            size: 42,
            color: scheme.outline,
          ),
          const SizedBox(height: 10),
          Text(
            isTotallyEmpty ? context.l10n.scoresEmptyNoRecords : context.l10n.scoresEmptyNoMatch,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            isTotallyEmpty
                ? context.l10n.scoresEmptyImportHint
                : context.l10n.scoresEmptyAdjustHint,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
          if (!isTotallyEmpty && vm.hasActiveSubFilter) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                _searchController.clear();
                vm.clearSubFilters();
              },
              icon: const Icon(Icons.filter_alt_off_rounded, size: 16),
              label: Text(context.l10n.scoresClearFilters),
            ),
          ],
        ],
      ),
    );
  }

  void _openEvaluation(BuildContext context, {ScoreEntry? entry}) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => TeachingEvaluationPage(
          courseCode: entry?.courseCode ?? '',
          courseName: entry?.courseName ?? '',
        ),
      ),
    );
  }

  Widget _buildSemesterSectionHeader(
    BuildContext context, {
    required ScoresViewModel vm,
    required String semester,
    required List<ScoreEntry> entries,
    required bool liquidGlass,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final semSummary = vm.summaryFor(entries);
    final needsEvaluation = entries.any((e) => e.isAwaitingEvaluation);
    final collapsed = vm.isSemesterCollapsed(semester);

    final statsText = [
      if (semSummary.gpaCredits > 0)
        'GPA ${semSummary.gpa4Scale.toStringAsFixed(2)}',
      if (semSummary.scoreCredits > 0)
        context.l10n.scoresAverageShort(semSummary.weightedAverage.toStringAsFixed(1)),
      context.l10n.scoresCreditsValue(_formatCredit(semSummary.passedCredits)),
    ].join(' · ');

    final header = Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 4),
      child: Material(
        color: liquidGlass
            ? scheme.surface.withValues(alpha: 0.42)
            : scheme.surfaceContainerHighest.withValues(alpha: 0.48),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => vm.toggleSemesterCollapsed(semester),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(
              children: [
                Icon(
                  collapsed
                      ? Icons.keyboard_arrow_right_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: scheme.primary,
                ),
                const SizedBox(width: 4),
                Text(
                  _semesterDisplayLabel(context, semester),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    context.l10n.scoresCourseCountShort(entries.length),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ),
                if (needsEvaluation) ...[
                  const SizedBox(width: 6),
                  _buildEvaluateButton(context, semester),
                ],
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    statsText,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    // One line has to hold the button too, so huge fonts are capped here.
    return needsEvaluation
        ? MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: header)
        : header;
  }

  Widget _buildEvaluateButton(BuildContext context, String semester) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.primary,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        key: ValueKey('scores_evaluate_$semester'),
        borderRadius: BorderRadius.circular(10),
        onTap: () => _openEvaluation(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: Text(
            context.l10n.scoresGoEvaluate,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: scheme.onPrimary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCourseScoreCard(
    BuildContext context,
    ScoresViewModel vm,
    ScoreEntry entry, {
    required bool liquidGlass,
    required bool showSemesterTag,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final tierColor = _scoreTierColor(context, entry, vm.levelStandard);
    final gpa = entry.effectiveGpa;
    final equivHint = GpaCalculator.equivalentScoreHint(
      entry.scoreText,
      standard: vm.levelStandard,
    );
    final isTwoLevel = GpaCalculator.isTwoLevelPass(entry.scoreText);
    final gpaSubLabel = gpa != null
        ? context.l10n.scoresGpaValue(gpa.toStringAsFixed(2))
        : isTwoLevel
            ? context.l10n.scoresNoGpa
            : entry.isDeferred
                ? context.l10n.scoresDeferred
                : entry.isAwaitingEvaluation
                    ? context.l10n.scoresGoEvaluate
                    : context.l10n.scoresGpaDash;

    final scoreLen = entry.scoreText.trim().length;
    final scoreFontSize = scoreLen >= 4
        ? 14.0
        : scoreLen == 3
            ? 16.0
            : 20.0;

    return LiquidGlassCard(
      enabled: liquidGlass,
      borderRadius: 16,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: vm.simulationMode
            ? () async {
                final next = await ScoreEditDialog.editScore(
                  context,
                  entry: entry,
                  levelStandard: vm.levelStandard,
                );
                if (next != null) {
                  await vm.updateEntryScore(entry.id, next);
                }
              }
            : entry.isAwaitingEvaluation
                ? () => _openEvaluation(context, entry: entry)
                : () => _showScoreDetailSheet(context, vm, entry),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (vm.simulationMode)
                  Center(
                    child: Checkbox(
                      value: entry.included,
                      visualDensity: VisualDensity.compact,
                      onChanged: (_) => vm.toggleIncluded(entry.id),
                    ),
                  )
                else
                  Container(
                    width: 4,
                    constraints: const BoxConstraints(minHeight: 40),
                    decoration: BoxDecoration(
                      color: entry.included
                          ? tierColor
                          : scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                const SizedBox(width: 10),
                Expanded(
                  child: Opacity(
                    opacity: entry.included ? 1.0 : 0.48,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          entry.courseName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    height: 1.25,
                                    decoration: entry.included
                                        ? null
                                        : TextDecoration.lineThrough,
                                  ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            _metaPill(
                              context,
                              context.l10n.scoresCreditsValue(_formatCredit(entry.credit)),
                              bg: scheme.surfaceContainerHighest
                                  .withValues(alpha: 0.7),
                              fg: scheme.onSurfaceVariant,
                            ),
                            if (entry.courseAttribute.isNotEmpty)
                              _metaPill(
                                context,
                                entry.courseAttribute,
                                bg: entry.courseAttribute.contains('必修')
                                    ? scheme.primaryContainer
                                        .withValues(alpha: 0.72)
                                    : scheme.secondaryContainer
                                        .withValues(alpha: 0.72),
                                fg: entry.courseAttribute.contains('必修')
                                    ? scheme.onPrimaryContainer
                                    : scheme.onSecondaryContainer,
                              ),
                            if (entry.examType.isNotEmpty &&
                                entry.examType != '正常考试')
                              _metaPill(
                                context,
                                entry.examType,
                                bg: scheme.errorContainer
                                    .withValues(alpha: 0.65),
                                fg: scheme.onErrorContainer,
                              ),
                            if (showSemesterTag && entry.semester.isNotEmpty)
                              _metaPill(
                                context,
                                _semesterDisplayLabel(context, entry.semester),
                                bg: scheme.surfaceContainerHighest
                                    .withValues(alpha: 0.55),
                                fg: scheme.onSurfaceVariant,
                              ),
                            if (equivHint != null)
                              _metaPill(
                                context,
                                equivHint,
                                bg: tierColor.withValues(alpha: 0.12),
                                fg: tierColor,
                              ),
                            if (entry.isSimulated)
                              _metaPill(
                                context,
                                context.l10n.scoresSimulate,
                                bg: scheme.tertiaryContainer,
                                fg: scheme.onTertiaryContainer,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Opacity(
                  opacity: entry.included ? 1.0 : 0.48,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        entry.scoreText,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: scoreFontSize,
                          height: 1.1,
                          color: tierColor,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        gpaSubLabel,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                      ),
                    ],
                  ),
                ),
                if (vm.simulationMode && entry.isSimulated) ...[
                  const SizedBox(width: 2),
                  IconButton(
                    tooltip: context.l10n.scoresDeleteSimulated,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.delete_outline_rounded, size: 19),
                    onPressed: () => vm.deleteSimulatedScore(entry.id),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _metaPill(
    BuildContext context,
    String text, {
    required Color bg,
    required Color fg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildCetHeroCard(
    BuildContext context, {
    required CetScoreSummary cetSummary,
    required bool liquidGlass,
    required bool isDark,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final fg = scheme.onPrimaryContainer;
    return LiquidGlassCard(
      enabled: liquidGlass,
      tintColor: scheme.primaryContainer.withValues(
        alpha: isDark ? 0.44 : 0.48,
      ),
      accentColor: scheme.primary,
      cardColor: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.scoresCetTitle,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _heroSubStat(
                  label: context.l10n.scoresCet4Best,
                  value: cetSummary.bestCet4?.scoreText ?? '--',
                  fg: fg,
                ),
                _heroSubStat(
                  label: context.l10n.scoresCet6Best,
                  value: cetSummary.bestCet6?.scoreText ?? '--',
                  fg: fg,
                ),
                _heroSubStat(
                  label: context.l10n.scoresCetRecords,
                  value: '${cetSummary.totalCount}',
                  fg: fg,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCetCard(
    BuildContext context,
    CetScoreEntry entry, {
    required bool liquidGlass,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final passed = entry.isPassed;
    final accent = passed ? const Color(0xFF16A34A) : scheme.error;
    final badgeBg =
        passed ? scheme.secondaryContainer : scheme.errorContainer;
    final badgeFg =
        passed ? scheme.onSecondaryContainer : scheme.onErrorContainer;
    final subtitleParts = <String>[
      if (entry.examDate.isNotEmpty) entry.examDate,
      if (entry.writtenScore.isNotEmpty && entry.writtenScore != entry.scoreText)
        context.l10n.scoresWritten(entry.writtenScore),
      if (entry.machineScore.isNotEmpty && entry.machineScore != '0')
        context.l10n.scoresMachine(entry.machineScore),
      if (entry.ticketNumber.isNotEmpty) context.l10n.scoresTicket(entry.ticketNumber),
    ];

    return LiquidGlassCard(
      enabled: liquidGlass,
      borderRadius: 16,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 11, 14, 11),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 4,
                constraints: const BoxConstraints(minHeight: 40),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              Center(
                child: Container(
                  width: 56,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    entry.badgeLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: badgeFg,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      entry.examName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    if (subtitleParts.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitleParts.join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    entry.scoreText,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: accent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    entry.statusLabel,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant,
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

  void _showScoreDetailSheet(
    BuildContext context,
    ScoresViewModel vm,
    ScoreEntry entry,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final tierColor = _scoreTierColor(context, entry, vm.levelStandard);
    final gpa = entry.effectiveGpa;
    final equivScore = GpaCalculator.isRawNumeric(entry.scoreText)
        ? null
        : entry.numericScoreWith(vm.levelStandard);
    final creditPoints = (gpa != null && entry.credit > 0)
        ? (gpa * entry.credit).toStringAsFixed(2)
        : null;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.courseName,
                          style:
                              Theme.of(ctx).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (entry.semester.isNotEmpty)
                              _semesterDisplayLabel(ctx, entry.semester),
                            if (entry.courseCode.isNotEmpty)
                              context.l10n.scoresCourseCode(entry.courseCode),
                          ].join(' · '),
                          style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: tierColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          entry.scoreText,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: tierColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          gpa != null
                              ? 'GPA ${gpa.toStringAsFixed(2)}'
                              : GpaCalculator.isTwoLevelPass(entry.scoreText)
                                  ? context.l10n.scoresTwoLevelPass
                                  : entry.isDeferred
                                      ? context.l10n.scoresDeferred
                                      : context.l10n.scoresGpaNone,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: tierColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 10),
              _detailRow(ctx, context.l10n.scoresDetailCredits, context.l10n.scoresCreditsWithUnit(_formatCredit(entry.credit))),
              if (equivScore != null)
                _detailRow(
                  ctx,
                  context.l10n.scoresDetailEquivScore,
                  context.l10n.scoresEquivScoreValue(equivScore.toStringAsFixed(0), vm.levelStandard.label),
                ),
              _detailRow(
                ctx,
                context.l10n.scoresDetailGpa,
                gpa != null
                    ? '${gpa.toStringAsFixed(2)}${entry.gpa != null ? context.l10n.scoresGpaFromJwc : context.l10n.scoresGpaConverted}'
                    : GpaCalculator.isTwoLevelPass(entry.scoreText)
                        ? context.l10n.scoresGpaNotCounted
                        : '-',
              ),
              if (creditPoints != null)
                _detailRow(ctx, context.l10n.scoresDetailCreditPoints, context.l10n.scoresCreditPointsValue(creditPoints)),
              if (entry.courseAttribute.isNotEmpty)
                _detailRow(ctx, context.l10n.scoresDetailAttribute, entry.courseAttribute),
              if (entry.courseNature.isNotEmpty)
                _detailRow(ctx, context.l10n.scoresDetailNature, entry.courseNature),
              if (entry.examType.isNotEmpty)
                _detailRow(ctx, context.l10n.scoresDetailExamType, entry.examType),
              _detailRow(
                ctx,
                context.l10n.scoresDetailStatus,
                entry.included ? context.l10n.scoresIncluded : context.l10n.scoresExcluded,
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _showGradeScaleSheet(context, vm);
                  },
                  icon: const Icon(Icons.rule_rounded, size: 16),
                  label: Text(context.l10n.scoresViewRules),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(BuildContext context, String label, String value) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  void _showGradeScaleSheet(BuildContext context, ScoresViewModel vm) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => ListenableBuilder(
        listenable: vm,
        builder: (ctx, _) {
          final scheme = Theme.of(ctx).colorScheme;
          final activeStd = vm.levelStandard;
          return SafeArea(
            child: DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.78,
              minChildSize: 0.45,
              maxChildSize: 0.92,
              builder: (ctx, scrollCtrl) => ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  Text(
                    context.l10n.scoresRulesTitle,
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.l10n.scoresRulesSource,
                    style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<LevelScoreStandard>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment<LevelScoreStandard>(
                        value: LevelScoreStandard.njustTenLevel,
                        label: Text(context.l10n.scoresTenLevel),
                      ),
                      ButtonSegment<LevelScoreStandard>(
                        value: LevelScoreStandard.fiveLevelMidpoint,
                        label: Text(context.l10n.scoresFiveLevel),
                      ),
                    ],
                    selected: {activeStd},
                    onSelectionChanged: (s) => vm.setLevelStandard(s.first),
                  ),
                  SwitchListTile(
                    key: const ValueKey('scores_best_attempt_switch'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(context.l10n.scoresBestAttemptOnly),
                    subtitle: Text(context.l10n.scoresBestAttemptOnlyHint),
                    value: vm.bestAttemptOnly,
                    onChanged: vm.setBestAttemptOnly,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: scheme.outlineVariant.withValues(alpha: 0.6),
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        Container(
                          color: scheme.primaryContainer.withValues(alpha: 0.55),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          child: Row(
                            children: [
                              _tableHeaderCell(ctx, context.l10n.scoresTableGrade, flex: 26),
                              _tableHeaderCell(ctx, context.l10n.scoresTableRange, flex: 26),
                              _tableHeaderCell(ctx, context.l10n.scoresTableGpa, flex: 22),
                              _tableHeaderCell(ctx, context.l10n.scoresTableEquiv, flex: 24),
                            ],
                          ),
                        ),
                        for (var i = 0;
                            i < GpaCalculator.gradeScaleRows.length;
                            i++)
                          _buildScaleTableRow(
                            ctx,
                            GpaCalculator.gradeScaleRows[i],
                            activeStd,
                            striped: i.isOdd,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest.withValues(
                        alpha: 0.48,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.scoresCalcNotes,
                          style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          context.l10n.scoresCalcNotesBody,
                          style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                                height: 1.5,
                                color: scheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _tableHeaderCell(
    BuildContext context,
    String text, {
    required int flex,
  }) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
      ),
    );
  }

  Widget _buildScaleTableRow(
    BuildContext context,
    NjustGradeScaleRow row,
    LevelScoreStandard standard, {
    required bool striped,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final converted = row.scoreFor(standard).toStringAsFixed(0);
    return Container(
      color: striped
          ? scheme.surfaceContainerHighest.withValues(alpha: 0.25)
          : null,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Expanded(
            flex: 26,
            child: Text(
              '${row.gradeLabel} (${row.letterLabel})',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 26,
            child: Text(
              row.scoreRange,
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Expanded(
            flex: 22,
            child: Text(
              row.gpa4.toStringAsFixed(1),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: row.gpa4 > 0 ? scheme.primary : scheme.error,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Expanded(
            flex: 24,
            child: Text(
              context.l10n.scoresPoints(converted),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _scoreTierColor(
    BuildContext context,
    ScoreEntry entry,
    LevelScoreStandard standard,
  ) {
    final scheme = Theme.of(context).colorScheme;
    if (entry.isDeferred) return scheme.outline;
    if (entry.isFailed || !entry.isPassed) return scheme.error;
    if (GpaCalculator.isTwoLevelPass(entry.scoreText)) return scheme.tertiary;

    final gpa = entry.effectiveGpa;
    if (gpa != null) {
      if (gpa >= 3.7) return const Color(0xFF16A34A);
      if (gpa >= 3.0) return scheme.primary;
      if (gpa >= 2.0) return scheme.secondary;
      if (gpa >= 1.0) return const Color(0xFFD97706);
      return scheme.error;
    }

    final numeric = entry.numericScoreWith(standard);
    if (numeric != null) {
      if (numeric >= 85) return const Color(0xFF16A34A);
      if (numeric >= 78) return scheme.primary;
      if (numeric >= 68) return scheme.secondary;
      if (numeric >= 60) return const Color(0xFFD97706);
      return scheme.error;
    }
    return scheme.primary;
  }

  String _formatCredit(double credit) {
    if (credit == credit.roundToDouble()) {
      return credit.toStringAsFixed(0);
    }
    return credit.toStringAsFixed(1);
  }
}

class _CurriculumTargetEditDialog extends StatefulWidget {
  const _CurriculumTargetEditDialog({required this.initial});

  final CurriculumTargetConfig initial;

  @override
  State<_CurriculumTargetEditDialog> createState() =>
      _CurriculumTargetEditDialogState();
}

class _CurriculumTargetEditDialogState
    extends State<_CurriculumTargetEditDialog> {
  late final TextEditingController _totalCtrl;
  late final TextEditingController _reqCtrl;
  late final TextEditingController _elecCtrl;
  late final Map<String, TextEditingController> _catCtrls;

  @override
  void initState() {
    super.initState();
    final cfg = widget.initial;
    _totalCtrl = TextEditingController(
      text: cfg.totalRequiredCredits.toStringAsFixed(1),
    );
    _reqCtrl = TextEditingController(
      text: cfg.requiredCourseCredits.toStringAsFixed(1),
    );
    _elecCtrl = TextEditingController(
      text: cfg.electiveCourseCredits.toStringAsFixed(1),
    );
    _catCtrls = {
      for (final cat in CurriculumProgressService.orderedCategories)
        cat: TextEditingController(
          text: (cfg.categoryTargets[cat] ?? 0).toStringAsFixed(1),
        ),
    };
  }

  @override
  void dispose() {
    _totalCtrl.dispose();
    _reqCtrl.dispose();
    _elecCtrl.dispose();
    for (final ctrl in _catCtrls.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.scoresTargetsTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _totalCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: context.l10n.scoresTargetTotal,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _reqCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: context.l10n.scoresTargetRequired,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _elecCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: context.l10n.scoresTargetElective,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                context.l10n.scoresTargetCategories,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 8),
            ..._catCtrls.entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextField(
                  controller: entry.value,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: entry.key,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () {
            final cfg = widget.initial;
            final nextCats = <String, double>{
              for (final entry in _catCtrls.entries)
                entry.key:
                    double.tryParse(entry.value.text.trim()) ??
                        (cfg.categoryTargets[entry.key] ?? 0),
            };
            Navigator.pop(
              context,
              CurriculumTargetConfig(
                totalRequiredCredits:
                    double.tryParse(_totalCtrl.text.trim()) ??
                        cfg.totalRequiredCredits,
                requiredCourseCredits:
                    double.tryParse(_reqCtrl.text.trim()) ??
                        cfg.requiredCourseCredits,
                electiveCourseCredits:
                    double.tryParse(_elecCtrl.text.trim()) ??
                        cfg.electiveCourseCredits,
                categoryTargets: nextCats,
                syncedFromJwc: cfg.syncedFromJwc,
                updatedAtIso: DateTime.now().toIso8601String(),
              ),
            );
          },
          child: Text(context.l10n.commonSave),
        ),
      ],
    );
  }
}
