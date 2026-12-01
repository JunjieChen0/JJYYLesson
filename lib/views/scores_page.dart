import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../widgets/score_edit_dialog.dart';

class ScoresPage extends StatelessWidget {
  const ScoresPage({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = AppScope.of(context).scoresViewModel;
    final scheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final summary = vm.filteredSummary;
        final scores = vm.filteredScores;

        return Scaffold(
          appBar: AppBar(
            title: const Text('成绩与绩点模拟'),
            actions: [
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
          ),
          floatingActionButton: vm.simulationMode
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
              Card(
                color: scheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vm.selectedSemester == '全部'
                            ? '总学业表现'
                            : '${vm.selectedSemester} 学期',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: scheme.onPrimaryContainer,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _statCol(
                            context,
                            'GPA (5.0)',
                            summary.gpa5Scale.toStringAsFixed(2),
                          ),
                          _statCol(
                            context,
                            'GPA (4.0)',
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
                  Card(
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
                          decoration: entry.included
                              ? null
                              : TextDecoration.lineThrough,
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
                  ),
            ],
          ),
        );
      },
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
