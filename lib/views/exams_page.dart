import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../data/schedule_time_format.dart';
import '../models/exam_entry.dart';
import '../utils/live_clock.dart';
import '../viewmodels/exams_view_model.dart';
import '../widgets/app_about_dialog.dart';
import '../widgets/donate_action_button.dart';
import '../widgets/exam_detail_sheet.dart';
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
      listenable: Listenable.merge([vm, settingsVm, liveClock]),
      builder: (context, _) {
        final liquidGlass = settingsVm.settings.liquidGlass;
        final now = ScheduleTimeFormat.nowBeijing();
        if (vm.hasFinishedExams(now)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            vm.pruneExpiredExams();
          });
        }
        final exams = vm.allExams;

        return Scaffold(
          backgroundColor: liquidGlass ? Colors.transparent : null,
          appBar: AppBar(
            flexibleSpace:
                liquidGlass ? const LiquidGlassAppBarBackground() : null,
            title: Text(context.l10n.examsTitle),
            actions: const [
              DonateActionButton(),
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
              label: Text(context.l10n.examsAdd),
            ),
          ),
          body: exams.isEmpty
              ? Center(child: Text(context.l10n.examsEmpty))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  itemCount: exams.length,
                  itemBuilder: (context, idx) {
                    final exam = exams[idx];
                    final finished = exam.isFinishedAt(now);
                    final label = exam.countdownLabel(now);
                    final timeStr = exam.startDateTime != null
                        ? '${fmt.format(exam.startDateTime!)}${exam.endDateTime != null ? ' - ${DateFormat('HH:mm').format(exam.endDateTime!)}' : ''}'
                        : (exam.timeText.isNotEmpty ? exam.timeText : context.l10n.examsTimeTbd);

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
                          '${exam.room.isNotEmpty ? exam.room : context.l10n.examsRoomTbd}'
                          '${exam.seat.isNotEmpty ? ' · ${context.l10n.examsSeat(exam.seat)}' : ''}'
                          '${exam.isCustom ? ' · ${context.l10n.examsCustomTag}' : ''}',
                        ),
                        isThreeLine: true,
                        onTap: () => ExamDetailSheet.show(
                          context,
                          exam: exam,
                          onEdit: exam.isCustom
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
                          onDelete: () => _confirmDelete(context, vm, exam),
                        ),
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
    ExamsViewModel vm,
    ExamEntry exam,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.examsDeleteTitle),
        content: Text(context.l10n.examsDeleteConfirm(exam.courseName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.l10n.commonDelete),
          ),
        ],
      ),
    );
    if (ok == true) {
      await vm.deleteExam(exam.id);
    }
  }
}
