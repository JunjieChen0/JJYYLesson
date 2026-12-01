import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../widgets/course_detail_sheet.dart';
import '../widgets/exam_detail_sheet.dart';
import '../widgets/schedule_grid.dart';

class ScheduleFullscreenPage extends StatelessWidget {
  const ScheduleFullscreenPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final scheduleVm = controller.scheduleViewModel;
    final settingsVm = controller.settingsViewModel;
    final examsVm = controller.examsViewModel;

    return ListenableBuilder(
      listenable: Listenable.merge([scheduleVm, settingsVm, examsVm]),
      builder: (context, _) {
        final settings = settingsVm.settings;
        final week = scheduleVm.selectedWeek;
        final courses = scheduleVm.coursesForWeek(
          week,
          includeInactive: settings.showNonCurrentWeek,
        );
        return Scaffold(
          appBar: AppBar(
            title: Text('第 $week 周全屏课表'),
            actions: [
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
          ),
          body: ScheduleGrid(
            courses: courses,
            exams: examsVm.allExams,
            selectedWeek: week,
            semesterStartDate: scheduleVm.schedule.effectiveSemesterStart(
              overrideStart: settings.semesterStartDate,
            ),
            slotHeight: settings.rowHeightMode.slotHeight,
            showWeekend: settings.showWeekend,
            showNonCurrentWeek: settings.showNonCurrentWeek,
            showEndTime: settings.showSectionEndTime,
            colorSetId: settings.colorSetId,
            colorOverrides: settings.courseColorOverrides,
            onTapExam: (exam) => ExamDetailSheet.show(context, exam: exam),
            onTapCourses: (group) {
              CourseDetailSheet.show(
                context,
                coursesAtSlot: group,
                selectedWeek: week,
              );
            },
          ),
        );
      },
    );
  }
}
