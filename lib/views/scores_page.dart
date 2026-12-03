import 'package:flutter/material.dart';

import '../app/app_scope.dart';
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

  Future<void> _importCurriculumPlan(BuildContext context) async {
    final controller = AppScope.of(context);
    if (controller.loginViewModel.isDemoMode) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('演示模式下不可从教务导入培养方案')),
      );
      return;
    }
    setState(() => _syncingPlan = true);
    try {
      final jwc = NjustJwcService(controller.session);
      final parsed = await jwc.fetchCurriculumPlanTargets();
      if (parsed != null) {
        await CurriculumProgressService.saveTargets(parsed);
        if (mounted) {
          setState(() => _targetConfig = parsed);
        }
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '已导入教务培养方案学分要求（毕业总目标 ${parsed.totalRequiredCredits.toStringAsFixed(0)} 学分）',
              ),
            ),
          );
        }
      } else if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('教务页面暂未解析到学分汇总表，已保留当前目标设置')),
        );
      }
    } on IdsLoginException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('会话未授权或需登录：${e.message}')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('拉取培养方案失败：$e')),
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
            vm.selectedSemester == '全部' &&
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
            title: const FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text('成绩与绩点模拟'),
            ),
            actions: [
              if (_tabIndex == 0) ...[
                IconButton(
                  tooltip: '生成学期总结海报',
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
                  tooltip: '南理工成绩换算规则',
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
                    tooltip: '重置模拟',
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
                          child: const Text('模拟', style: TextStyle(fontSize: 13)),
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
                  label: const Text('模拟加课'),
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
                  const ButtonSegment<int>(
                    value: 0,
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('课程成绩'),
                    ),
                  ),
                  ButtonSegment<int>(
                    value: 1,
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        cetScores.isNotEmpty
                            ? '四六级 / 考级 (${cetScores.length})'
                            : '四六级 / 考级',
                      ),
                    ),
                  ),
                  const ButtonSegment<int>(
                    value: 2,
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('学分进度'),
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
                            '模拟模式：点击课程修改分数，取消勾选可暂不计入统计，右下角可新增课程',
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
                      '共 ${scores.length} 门课程 · ${vm.sortMode.label}',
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
                      showSemesterTag: vm.selectedSemester == '全部',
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
                          '暂无四六级 / 等级考试成绩',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '登录或刷新教务数据后将自动拉取',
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
                        vm.selectedSemester == '全部'
                            ? '总学业表现'
                            : '${vm.selectedSemester} 学期',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: fg,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      if (vm.simulationMode)
                        _heroTag(
                          context,
                          label: '模拟中',
                          bg: scheme.tertiary.withValues(alpha: 0.18),
                          fg: fg,
                        ),
                      if (vm.hasActiveSubFilter)
                        _heroTag(
                          context,
                          label: '已筛选',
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
                          '换算表',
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
                        '绩点 (满4.00)',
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
                        label: '加权均分',
                        value: hasAvg
                            ? summary.weightedAverage.toStringAsFixed(1)
                            : '--',
                        fg: fg,
                      ),
                      _heroSubStat(
                        label: '已获学分',
                        value: _formatCredit(summary.passedCredits),
                        sub: summary.totalCredits > summary.passedCredits
                            ? '共${_formatCredit(summary.totalCredits)}'
                            : null,
                        fg: fg,
                      ),
                      _heroSubStat(
                        label: '通过门数',
                        value: '${summary.passedCount}/${summary.courseCount}',
                        sub: summary.failedCount > 0
                            ? '${summary.failedCount}门未过'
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
                        '等级折算：${vm.levelStandard.shortLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: fg.withValues(alpha: 0.78),
                        ),
                      ),
                    ),
                    Text(
                      '切换',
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
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final sem = vm.semesters[idx];
          return ChoiceChip(
            label: Text(sem),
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
                hintText: '搜索课程名、代码或成绩',
                hintStyle: TextStyle(
                  fontSize: 13,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
                ),
                prefixIcon: const Icon(Icons.search_rounded, size: 18),
                suffixIcon: vm.searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: '清空搜索',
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
          tooltip: '排序方式',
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
              label: const Text('重置筛选'),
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
            isTotallyEmpty ? '暂无成绩记录' : '没有符合当前筛选条件的课程',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            isTotallyEmpty
                ? '可在「设置 -> 教务同步与本地备份」中登录教务导入成绩'
                : '可以尝试调整关键词、学期或课程属性筛选',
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
              label: const Text('清除筛选条件'),
            ),
          ],
        ],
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
    final collapsed = vm.isSemesterCollapsed(semester);

    final statsText = [
      if (semSummary.gpaCredits > 0)
        'GPA ${semSummary.gpa4Scale.toStringAsFixed(2)}',
      if (semSummary.scoreCredits > 0)
        '均分 ${semSummary.weightedAverage.toStringAsFixed(1)}',
      '${_formatCredit(semSummary.passedCredits)}学分',
    ].join(' · ');

    return Padding(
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
                  semester,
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
                    '${entries.length}门',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ),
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
        ? '绩点 ${gpa.toStringAsFixed(2)}'
        : isTwoLevel
            ? '不计绩点'
            : entry.isDeferred
                ? '缓考'
                : '绩点 -';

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
                              '${_formatCredit(entry.credit)}学分',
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
                                entry.semester,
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
                                '模拟',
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
                    tooltip: '删除模拟课程',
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
              '四六级与等级考试',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _heroSubStat(
                  label: '四级最高',
                  value: cetSummary.bestCet4?.scoreText ?? '--',
                  fg: fg,
                ),
                _heroSubStat(
                  label: '六级最高',
                  value: cetSummary.bestCet6?.scoreText ?? '--',
                  fg: fg,
                ),
                _heroSubStat(
                  label: '考级记录',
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
        '笔试 ${entry.writtenScore}',
      if (entry.machineScore.isNotEmpty && entry.machineScore != '0')
        '机试 ${entry.machineScore}',
      if (entry.ticketNumber.isNotEmpty) '准考证 ${entry.ticketNumber}',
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
                            if (entry.semester.isNotEmpty) entry.semester,
                            if (entry.courseCode.isNotEmpty)
                              '课程号 ${entry.courseCode}',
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
                                  ? '二级制通过'
                                  : entry.isDeferred
                                      ? '缓考'
                                      : '无绩点',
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
              _detailRow(ctx, '学分', '${_formatCredit(entry.credit)} 学分'),
              if (equivScore != null)
                _detailRow(
                  ctx,
                  '等级折合百分制',
                  '${equivScore.toStringAsFixed(0)} 分（${vm.levelStandard.label}）',
                ),
              _detailRow(
                ctx,
                '课程绩点 (4.00)',
                gpa != null
                    ? '${gpa.toStringAsFixed(2)}${entry.gpa != null ? '（教务原始绩点）' : '（按南理工标准折算）'}'
                    : GpaCalculator.isTwoLevelPass(entry.scoreText)
                        ? '不计入绩点（计入已获学分）'
                        : '-',
              ),
              if (creditPoints != null)
                _detailRow(ctx, '课程学分绩点', '$creditPoints（学分 × 绩点）'),
              if (entry.courseAttribute.isNotEmpty)
                _detailRow(ctx, '课程属性', entry.courseAttribute),
              if (entry.courseNature.isNotEmpty)
                _detailRow(ctx, '课程性质', entry.courseNature),
              if (entry.examType.isNotEmpty)
                _detailRow(ctx, '考试性质', entry.examType),
              _detailRow(
                ctx,
                '当前统计状态',
                entry.included ? '已计入统计' : '已在模拟中排除',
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
                  label: const Text('查看南理工换算标准'),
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
                    '南理工成绩等级与绩点换算',
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '依据《南京理工大学本科学生管理规定（修订）》4.00 满绩点标准与各学院加权折算规范',
                    style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<LevelScoreStandard>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment<LevelScoreStandard>(
                        value: LevelScoreStandard.njustTenLevel,
                        label: Text('十级制 (优90/良80)'),
                      ),
                      ButtonSegment<LevelScoreStandard>(
                        value: LevelScoreStandard.fiveLevelMidpoint,
                        label: Text('五级中位 (优95/良85)'),
                      ),
                    ],
                    selected: {activeStd},
                    onSelectionChanged: (s) => vm.setLevelStandard(s.first),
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
                              _tableHeaderCell(ctx, '等级', flex: 26),
                              _tableHeaderCell(ctx, '百分制区间', flex: 26),
                              _tableHeaderCell(ctx, '4.0 绩点', flex: 22),
                              _tableHeaderCell(ctx, '折合均分', flex: 24),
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
                          '计算说明',
                          style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '• 十级制/五级制折算仅影响「加权均分」，4.00 绩点严格按南理工阶梯对照表计算（若教务系统成绩行自带绩点，则优先使用教务原始绩点）。\n'
                          '• 十级制口径（优90、优-87、良+83、良80、良-76、中+73、中70、中-66、及格60）为电光/计算机等学院综测常用折算分；五级制（优95、良85、中75、及格65）为部分学院及奖学金评测中位分口径，可在上方随时切换。\n'
                          '• 二级制成绩（通过 / 合格 / 免修）：正常计入「已获学分」与「通过门数」，不参与加权均分与绩点分母计算。\n'
                          '• 「缓考」暂不计入挂科与统计；「不及格 / 未通过 / 缺考」按 0 绩点、0 分计入统计。',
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
              '$converted 分',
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
      title: const Text('设置毕业要求学分'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _totalCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: '总学分要求',
                border: OutlineInputBorder(),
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
                    decoration: const InputDecoration(
                      labelText: '必修要求',
                      border: OutlineInputBorder(),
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
                    decoration: const InputDecoration(
                      labelText: '选修要求',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '7 大课程类别目标学分',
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
          child: const Text('取消'),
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
          child: const Text('保存'),
        ),
      ],
    );
  }
}
