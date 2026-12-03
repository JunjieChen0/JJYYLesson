import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app/app_scope.dart';
import '../data/schedule_time_format.dart';
import '../models/exam_entry.dart';
import '../widgets/app_about_dialog.dart';
import '../widgets/exam_editor_dialog.dart';
import '../widgets/liquid_glass.dart';

class ExamsPage extends StatelessWidget {
  const ExamsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final vm = controller.examsViewModel;
    final settingsVm = controller.settingsViewModel;
    final scheme = Theme.of(context).colorScheme;
    final fmt = DateFormat('yyyy-MM-dd HH:mm');

    return ListenableBuilder(
      listenable: Listenable.merge([vm, settingsVm]),
      builder: (context, _) {
        final liquidGlass = settingsVm.settings.liquidGlass;
        final exams = vm.allExams;
        final now = ScheduleTimeFormat.nowBeijing();

        return Scaffold(
          backgroundColor: liquidGlass ? Colors.transparent : null,
          appBar: AppBar(
            flexibleSpace:
                liquidGlass ? const LiquidGlassAppBarBackground() : null,
            title: const Text('考试倒计时'),
            actions: const [
              AppAboutActionButton(key: ValueKey('about_action_exams')),
            ],
          ),
          floatingActionButton: KeyedSubtree(
            key: controller.tourAnchors.examsAddFabKey,
            child: FloatingActionButton.extended(
              onPressed: () async {
                final created = await ExamEditorDialog.show(context);
                if (created != null) {
                  await vm.addCustomExam(created);
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('新增考试'),
            ),
          ),
          body: exams.isEmpty
              ? const Center(child: Text('暂无考试安排'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  itemCount: exams.length,
                  itemBuilder: (context, idx) {
                    final exam = exams[idx];
                    final finished = exam.isFinishedAt(now);
                    final label = exam.countdownLabel(now);
                    final timeStr = exam.startDateTime != null
                        ? '${fmt.format(exam.startDateTime!)}${exam.endDateTime != null ? ' - ${DateFormat('HH:mm').format(exam.endDateTime!)}' : ''}'
                        : (exam.timeText.isNotEmpty ? exam.timeText : '时间待定');

                    return LiquidGlassCard(
                      enabled: liquidGlass,
                      child: ListTile(
                        leading: Container(
                          width: 58,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: finished
                                ? scheme.surfaceContainerHighest
                                : scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: finished
                                  ? scheme.onSurfaceVariant
                                  : scheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                        title: Text(
                          exam.courseName,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: finished ? scheme.onSurfaceVariant : null,
                          ),
                        ),
                        subtitle: Text(
                          '$timeStr\n'
                          '${exam.room.isNotEmpty ? exam.room : '考场待定'}'
                          '${exam.seat.isNotEmpty ? ' · 座位 ${exam.seat}' : ''}'
                          '${exam.isCustom ? ' · [自定义]' : ''}',
                        ),
                        isThreeLine: true,
                        onTap: exam.isCustom
                            ? () async {
                                final updated = await ExamEditorDialog.show(
                                  context,
                                  existing: exam,
                                );
                                if (updated != null) {
                                  await vm.updateCustomExam(updated);
                                }
                              }
                            : null,
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, size: 20),
                          onPressed: () => _confirmDelete(context, vm, exam),
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    dynamic vm,
    ExamEntry exam,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除考试记录'),
        content: Text('确定删除「${exam.courseName}」吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await vm.deleteExam(exam.id);
    }
  }
}
