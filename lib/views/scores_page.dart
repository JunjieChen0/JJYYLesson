import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../models/cet_score_entry.dart';
import '../models/score_entry.dart';
import '../viewmodels/scores_view_model.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/score_edit_dialog.dart';

class ScoresPage extends StatefulWidget {
  const ScoresPage({super.key});

  @override
  State<ScoresPage> createState() => _ScoresPageState();
}

class _ScoresPageState extends State<ScoresPage> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final vm = controller.scoresViewModel;
    final settingsVm = controller.settingsViewModel;
    final scheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: Listenable.merge([vm, settingsVm]),
      builder: (context, _) {
        final liquidGlass = settingsVm.settings.liquidGlass;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final summary = vm.filteredSummary;
        final scores = vm.filteredScores;
        final cetScores = vm.cetScores;
        final cetSummary = vm.cetSummary;

        return Scaffold(
          backgroundColor: liquidGlass ? Colors.transparent : null,
          appBar: AppBar(
            flexibleSpace:
                liquidGlass ? const LiquidGlassAppBarBackground() : null,
            title: const Text('成绩与绩点模拟'),
            actions: [
              if (_tabIndex == 0) ...[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('模拟', style: TextStyle(fontSize: 13)),
                    Switch(
                      value: vm.simulationMode,
                      onChanged: (v) => vm.toggleSimulationMode(v),
                    ),
                  ],
                ),
                if (vm.simulationMode)
                  IconButton(
                    tooltip: '重置模拟',
                    icon: const Icon(Icons.restart_alt_rounded),
                    onPressed: () => vm.resetSimulations(),
                  ),
              ],
            ],
          ),
          floatingActionButton: _tabIndex == 0 && vm.simulationMode
              ? FloatingActionButton.extended(
                  onPressed: () async {
                    final created = await ScoreEditDialog.addSimulated(context);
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
                segments: [
                  const ButtonSegment<int>(
                    value: 0,
                    label: Text('课程成绩'),
                  ),
                  ButtonSegment<int>(
                    value: 1,
                    label: Text(
                      cetScores.isNotEmpty
                          ? '四六级 / 考级 (${cetScores.length})'
                          : '四六级 / 考级',
                    ),
                  ),
                ],
                selected: {_tabIndex},
                onSelectionChanged: (s) => setState(() => _tabIndex = s.first),
              ),
              const SizedBox(height: 12),
              if (_tabIndex == 0) ...[
                LiquidGlassCard(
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
                          vm.selectedSemester == '全部'
                              ? '总学业表现'
                              : '${vm.selectedSemester} 学期',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: scheme.onPrimaryContainer,
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _statCol(
                              context,
                              '绩点 (满4.00)',
                              summary.gpa4Scale.toStringAsFixed(2),
                            ),
                            _statCol(
                              context,
                              '加权均分',
                              summary.weightedAverage.toStringAsFixed(1),
                            ),
                            _statCol(
                              context,
                              '已修学分',
                              summary.passedCredits.toStringAsFixed(1),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: vm.semesters.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, idx) {
                      final sem = vm.semesters[idx];
                      return ChoiceChip(
                        label: Text(sem),
                        selected: sem == vm.selectedSemester,
                        onSelected: (_) => vm.selectSemester(sem),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                if (scores.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: Text('暂无成绩记录')),
                  )
                else
                  for (final entry in scores)
                    _buildCourseScoreCard(
                      context,
                      vm,
                      entry,
                      liquidGlass: liquidGlass,
                    ),
              ] else ...[
                LiquidGlassCard(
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
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: scheme.onPrimaryContainer,
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _statCol(
                              context,
                              '四级最高',
                              cetSummary.bestCet4?.scoreText ?? '--',
                            ),
                            _statCol(
                              context,
                              '六级最高',
                              cetSummary.bestCet6?.scoreText ?? '--',
                            ),
                            _statCol(
                              context,
                              '考级记录',
                              '${cetScores.length}',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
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
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildCourseScoreCard(
    BuildContext context,
    ScoresViewModel vm,
    ScoreEntry entry, {
    required bool liquidGlass,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return LiquidGlassCard(
      enabled: liquidGlass,
      child: ListTile(
        leading: vm.simulationMode
            ? Checkbox(
                value: entry.included,
                onChanged: (_) => vm.toggleIncluded(entry.id),
              )
            : CircleAvatar(
                backgroundColor: entry.isPassed
                    ? scheme.secondaryContainer
                    : scheme.errorContainer,
                child: Text(
                  entry.scoreText,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: entry.isPassed
                        ? scheme.onSecondaryContainer
                        : scheme.onErrorContainer,
                  ),
                ),
              ),
        title: Text(
          entry.courseName,
          style: TextStyle(
            decoration: entry.included ? null : TextDecoration.lineThrough,
          ),
        ),
        subtitle: Text(
          '${entry.semester} · ${entry.credit}学分'
          '${entry.courseAttribute.isNotEmpty ? ' · ${entry.courseAttribute}' : ''}'
          '${entry.isSimulated ? ' · [模拟]' : ''}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  entry.scoreText,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                Text(
                  '绩点 ${entry.effectiveGpa?.toStringAsFixed(2) ?? '-'}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            if (vm.simulationMode && entry.isSimulated)
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                onPressed: () => vm.deleteSimulatedScore(entry.id),
              ),
          ],
        ),
        onTap: vm.simulationMode
            ? () async {
                final next = await ScoreEditDialog.editScore(
                  context,
                  entry: entry,
                );
                if (next != null) {
                  await vm.updateEntryScore(entry.id, next);
                }
              }
            : null,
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
      child: ListTile(
        leading: Container(
          width: 56,
          height: 38,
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
        title: Text(
          entry.examName,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: subtitleParts.isNotEmpty
            ? Text(
                subtitleParts.join(' · '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              )
            : null,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              entry.scoreText,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
                color: passed ? scheme.primary : scheme.error,
              ),
            ),
            Text(
              entry.statusLabel,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCol(BuildContext context, String label, String value) {
    final fg = Theme.of(context).colorScheme.onPrimaryContainer;
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: fg,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: fg.withValues(alpha: 0.8)),
          ),
        ],
      ),
    );
  }
}
