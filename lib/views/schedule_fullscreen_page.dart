import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../utils/live_clock.dart';
import '../widgets/course_detail_sheet.dart';
import '../widgets/exam_detail_sheet.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/schedule_grid.dart';
import '../l10n/l10n.dart';
import '../models/app_settings.dart';
import '../widgets/donate_action_button.dart';

class ScheduleFullscreenPage extends StatelessWidget {
  const ScheduleFullscreenPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final scheduleVm = controller.scheduleViewModel;
    final settingsVm = controller.settingsViewModel;
    final examsVm = controller.examsViewModel;

    return ListenableBuilder(
      listenable:
          Listenable.merge([scheduleVm, settingsVm, examsVm, liveClock]),
      builder: (context, _) {
        final settings = settingsVm.settings;
        final week = scheduleVm.selectedWeek;
        final courses = scheduleVm.coursesForWeek(
          week,
          includeInactive: settings.showNonCurrentWeek,
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            if (settings.liquidGlass) const LiquidGlassBackdrop(),
            Scaffold(
              backgroundColor:
                  settings.liquidGlass ? Colors.transparent : null,
              appBar: AppBar(
                flexibleSpace: settings.liquidGlass
                    ? const LiquidGlassAppBarBackground()
                    : null,
                title: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    scheduleVm.isSemesterView ? context.l10n.fullscr0 : context.l10n.fullscr1(week),
                  ),
                ),
                actions: [
                  if (!scheduleVm.isSemesterView) ...[
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: week > 1
                          ? () => scheduleVm.selectWeek(
                                week - 1,
                                totalWeeks: settings.totalWeeks,
                              )
                          : null,
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: week < settings.totalWeeks
                          ? () => scheduleVm.selectWeek(
                                week + 1,
                                totalWeeks: settings.totalWeeks,
                              )
                          : null,
                    ),
                  ],
                  const DonateActionButton(),
                ],
              ),
              body: ScheduleGrid(
                courses: scheduleVm.isSemesterView
                    ? scheduleVm.allBaseCourses
                    : courses,
                exams:
                    scheduleVm.isSemesterView ? const [] : examsVm.allExams,
                selectedWeek: week,
                semesterStartDate:
                    scheduleVm.schedule.effectiveSemesterStart(
                  overrideStart: settings.semesterStartDate,
                ),
                isSemesterOverview: scheduleVm.isSemesterView,
                slotHeight: settings.rowHeightMode.slotHeight,
                fitsScreen:
                    settings.rowHeightMode == ScheduleRowHeightMode.fit,
                pinnedCourses: settings.pinnedCourses,
                showWeekend: settings.showWeekend,
                showNonCurrentWeek: settings.showNonCurrentWeek,
                showEndTime: settings.showSectionEndTime,
                colorSetId: settings.colorSetId,
                colorOverrides: settings.courseColorOverrides,
                liquidGlass: settings.liquidGlass,
                onTapExam: (exam) => ExamDetailSheet.show(context, exam: exam),
                onTapCourses: (group) {
                  CourseDetailSheet.show(
                    context,
                    coursesAtSlot: group,
                    selectedWeek: week,
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
