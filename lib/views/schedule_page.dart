import 'dart:io';

import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../data/course_color_sets.dart';
import '../data/schedule_time_format.dart';
import '../models/course_block_data.dart';
import '../widgets/course_detail_sheet.dart';
import '../widgets/schedule_grid.dart';
import '../widgets/week_selector.dart';
import 'custom_courses_page.dart';
import 'login_page.dart';
import 'schedule_fullscreen_page.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  PageController? _pageController;

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  PageController _ensureController(int initialPage) {
    if (_pageController == null) {
      _pageController = PageController(initialPage: initialPage);
    }
    return _pageController!;
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final scheduleVm = controller.scheduleViewModel;
    final settingsVm = controller.settingsViewModel;

    return ListenableBuilder(
      listenable: Listenable.merge([scheduleVm, settingsVm]),
      builder: (context, _) {
        final settings = settingsVm.settings;
        final totalWeeks = settings.totalWeeks;
        final currentWeek = scheduleVm.schedule
            .currentWeekForDate(
              DateTime.now(),
              overrideStart: settings.semesterStartDate,
            )
            .clamp(1, totalWeeks);
        final selectedWeek = scheduleVm.selectedWeek.clamp(1, totalWeeks);
        final pageCtrl = _ensureController(selectedWeek - 1);

        if (pageCtrl.hasClients &&
            pageCtrl.page?.round() != selectedWeek - 1) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (pageCtrl.hasClients) {
              pageCtrl.animateToPage(
                selectedWeek - 1,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
              );
            }
          });
        }

        final bgPath = settings.backgroundImagePath;
        final hasBgImage = bgPath != null &&
            bgPath.isNotEmpty &&
            File(bgPath).existsSync();

        return Scaffold(
          appBar: AppBar(
            title: GestureDetector(
              onTap: () =>
                  scheduleVm.selectWeek(currentWeek, totalWeeks: totalWeeks),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('第 $selectedWeek 周'),
                      if (scheduleVm.isDemoMode) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .tertiaryContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '演示',
                            style: TextStyle(
                              fontSize: 10,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onTertiaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    scheduleVm.schedule.semester.isEmpty
                        ? '点击回到第 $currentWeek 周'
                        : '${scheduleVm.schedule.semester} · 本周第$currentWeek周',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            actions: [
              IconButton(
                tooltip: scheduleVm.isDayView ? '切换周视图' : '切换日视图',
                icon: Icon(
                  scheduleVm.isDayView
                      ? Icons.calendar_view_week_rounded
                      : Icons.view_day_outlined,
                ),
                onPressed: () => scheduleVm.toggleDayView(),
              ),
              IconButton(
                tooltip: '自定义课程与调课',
                icon: const Icon(Icons.edit_calendar_outlined),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const CustomCoursesPage(),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: '全屏课表',
                icon: const Icon(Icons.fullscreen_rounded),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const ScheduleFullscreenPage(),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: '教务同步',
                icon: const Icon(Icons.school_outlined),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const LoginPage(),
                    ),
                  );
                },
              ),
            ],
          ),
          body: Stack(
            children: [
              if (hasBgImage)
                Positioned.fill(
                  child: Opacity(
                    opacity: settings.backgroundOpacity,
                    child: Image.file(
                      File(bgPath),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              Column(
                children: [
                  WeekSelector(
                    selectedWeek: selectedWeek,
                    currentWeek: currentWeek,
                    totalWeeks: totalWeeks,
                    onSelectWeek: (w) =>
                        scheduleVm.selectWeek(w, totalWeeks: totalWeeks),
                  ),
                  Expanded(
                    child: scheduleVm.isDayView
                        ? _buildDayView(context, selectedWeek)
                        : PageView.builder(
                            controller: pageCtrl,
                            itemCount: totalWeeks,
                            onPageChanged: (idx) => scheduleVm.selectWeek(
                              idx + 1,
                              totalWeeks: totalWeeks,
                            ),
                            itemBuilder: (context, idx) {
                              final week = idx + 1;
                              final courses = scheduleVm.coursesForWeek(
                                week,
                                includeInactive: settings.showNonCurrentWeek,
                              );
                              return ScheduleGrid(
                                courses: courses,
                                selectedWeek: week,
                                semesterStartDate:
                                    settings.effectiveSemesterStart,
                                slotHeight: settings.rowHeightMode.slotHeight,
                                showWeekend: settings.showWeekend,
                                showNonCurrentWeek: settings.showNonCurrentWeek,
                                showEndTime: settings.showSectionEndTime,
                                colorSetId: settings.colorSetId,
                                colorOverrides: settings.courseColorOverrides,
                                onTapCourses: (group) =>
                                    _openDetailSheet(context, group, week),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDayView(BuildContext context, int selectedWeek) {
    final controller = AppScope.of(context);
    final scheduleVm = controller.scheduleViewModel;
    final settings = controller.settingsViewModel.settings;
    final day = scheduleVm.selectedWeekday;
    const labels = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];

    final dayCourses = scheduleVm
        .coursesForWeek(selectedWeek)
        .where((c) => c.weekday == day)
        .toList()
      ..sort((a, b) => a.startSection.compareTo(b.startSection));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (i) {
              final w = i + 1;
              final selected = w == day;
              return ChoiceChip(
                label: Text(labels[i]),
                selected: selected,
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => scheduleVm.selectWeekday(w),
              );
            }),
          ),
        ),
        Expanded(
          child: dayCourses.isEmpty
              ? Center(
                  child: Text(
                    '第$selectedWeek周 ${labels[day - 1]} 暂无课程',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
                  itemCount: dayCourses.length,
                  itemBuilder: (context, index) {
                    final course = dayCourses[index];
                    final bg = CourseColorSets.colorForCourse(
                      course.name,
                      setId: settings.colorSetId,
                      overrideHex: settings.courseColorOverrides[course.name],
                      brightness: Theme.of(context).brightness,
                    );
                    final fg = CourseColorSets.foregroundFor(bg);
                    final range = ScheduleTimeFormat.timeRangeFor(
                      course.startSection,
                      course.endSection,
                    );
                    return Card(
                      color: bg,
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        onTap: () =>
                            _openDetailSheet(context, [course], selectedWeek),
                        title: Text(
                          course.name,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: fg,
                          ),
                        ),
                        subtitle: Text(
                          '第${course.startSection}-${course.endSection}节 ($range)\n'
                          '${course.classroom.isNotEmpty ? course.classroom : '地点待定'}'
                          '${course.teacher.isNotEmpty ? ' · ${course.teacher}' : ''}',
                          style: TextStyle(color: fg.withValues(alpha: 0.85)),
                        ),
                        trailing: course.category != null
                            ? Chip(
                                label: Text(
                                  course.category!,
                                  style: const TextStyle(fontSize: 11),
                                ),
                              )
                            : null,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _openDetailSheet(
    BuildContext context,
    List<CourseBlockData> group,
    int week,
  ) {
    CourseDetailSheet.show(
      context,
      coursesAtSlot: group,
      selectedWeek: week,
      onEditCustom: (course) {
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => CustomCoursesPage(initialEditCourse: course),
          ),
        );
      },
    );
  }
}
