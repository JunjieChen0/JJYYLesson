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

  static const List<String> _weekdayChars = ['一', '二', '三', '四', '五', '六', '日'];

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  PageController _ensureController(int initialPage) {
    if (_pageController == null) {
      _pageController = PageController(initialPage: initialPage);
    } else if (!_pageController!.hasClients &&
        _pageController!.initialPage != initialPage) {
      _pageController!.dispose();
      _pageController = PageController(initialPage: initialPage);
    }
    return _pageController!;
  }

  Future<void> _pickDate(
    BuildContext context, {
    required DateTime selectedDate,
    required DateTime effectiveStart,
    required int totalWeeks,
  }) async {
    final scheduleVm = AppScope.of(context).scheduleViewModel;
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: effectiveStart.subtract(const Duration(days: 30)),
      lastDate: effectiveStart.add(Duration(days: totalWeeks * 7 + 30)),
    );
    if (picked != null && context.mounted) {
      scheduleVm.selectDate(
        picked,
        overrideStart: effectiveStart,
        totalWeeks: totalWeeks,
      );
    }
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
        final effectiveStart = scheduleVm.schedule.effectiveSemesterStart(
          overrideStart: settings.semesterStartDate,
        );
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);

        final currentWeek = scheduleVm.schedule
            .currentWeekForDate(
              now,
              overrideStart: effectiveStart,
              maxWeeks: totalWeeks,
            )
            .clamp(1, totalWeeks);
        final selectedWeek = scheduleVm.selectedWeek.clamp(1, totalWeeks);
        final selectedDate = scheduleVm.schedule.dateForWeekAndDay(
          selectedWeek,
          scheduleVm.selectedWeekday,
          overrideStart: effectiveStart,
        );
        final isViewingToday = selectedDate.year == today.year &&
            selectedDate.month == today.month &&
            selectedDate.day == today.day;

        final weekStart = scheduleVm.schedule.dateForWeekAndDay(
          selectedWeek,
          1,
          overrideStart: effectiveStart,
        );
        final weekEnd =
            DateTime(weekStart.year, weekStart.month, weekStart.day + 6);

        final pageCtrl = _ensureController(selectedWeek - 1);
        if (!scheduleVm.isDayView &&
            pageCtrl.hasClients &&
            pageCtrl.page?.round() != selectedWeek - 1) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && pageCtrl.hasClients) {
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

        final showJumpTodayAction =
            (scheduleVm.isDayView && !isViewingToday) ||
                (!scheduleVm.isDayView && selectedWeek != currentWeek);
        final weekdayChar = _weekdayChars[scheduleVm.selectedWeekday - 1];
        final scheme = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 16,
            title: GestureDetector(
              onTap: () => scheduleVm.jumpToToday(
                overrideStart: effectiveStart,
                totalWeeks: totalWeeks,
              ),
              child: scheduleVm.isDayView
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                '${selectedDate.month}月${selectedDate.day}日 周$weekdayChar',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isViewingToday) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '今天',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: scheme.onPrimaryContainer,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Text(
                          '第 $selectedWeek 周'
                          '${scheduleVm.schedule.semester.isNotEmpty ? ' · ${scheduleVm.schedule.semester}' : ''}'
                          '${isViewingToday ? '' : ' · 点击回今天'}',
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('第 $selectedWeek 周'),
                        Text(
                          '${weekStart.month}/${weekStart.day}-${weekEnd.month}/${weekEnd.day} · 本周第$currentWeek周',
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
            ),
            actions: [
              if (showJumpTodayAction)
                IconButton(
                  tooltip: '回到今天',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.today_rounded),
                  onPressed: () => scheduleVm.jumpToToday(
                    overrideStart: effectiveStart,
                    totalWeeks: totalWeeks,
                  ),
                ),
              IconButton(
                tooltip: '按日期查看',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.calendar_month_outlined),
                onPressed: () => _pickDate(
                  context,
                  selectedDate: selectedDate,
                  effectiveStart: effectiveStart,
                  totalWeeks: totalWeeks,
                ),
              ),
              IconButton(
                tooltip: scheduleVm.isDayView ? '切换周课表' : '切换当日课程',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  scheduleVm.isDayView
                      ? Icons.calendar_view_week_rounded
                      : Icons.view_day_outlined,
                ),
                onPressed: () => scheduleVm.toggleDayView(),
              ),
              PopupMenuButton<String>(
                tooltip: '更多操作',
                onSelected: (value) {
                  switch (value) {
                    case 'custom':
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const CustomCoursesPage(),
                        ),
                      );
                      break;
                    case 'fullscreen':
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const ScheduleFullscreenPage(),
                        ),
                      );
                      break;
                    case 'sync':
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const LoginPage(),
                        ),
                      );
                      break;
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'custom',
                    child: ListTile(
                      leading: Icon(Icons.edit_calendar_outlined),
                      title: Text('自定义课程与调课'),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'fullscreen',
                    child: ListTile(
                      leading: Icon(Icons.fullscreen_rounded),
                      title: Text('全屏课表'),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'sync',
                    child: ListTile(
                      leading: Icon(Icons.school_outlined),
                      title: Text('教务同步'),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    ),
                  ),
                ],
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
                        ? _buildDayView(
                            context,
                            selectedWeek: selectedWeek,
                            effectiveStart: effectiveStart,
                            selectedDate: selectedDate,
                            isViewingToday: isViewingToday,
                            totalWeeks: totalWeeks,
                          )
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
                                semesterStartDate: effectiveStart,
                                slotHeight: settings.rowHeightMode.slotHeight,
                                showWeekend: settings.showWeekend,
                                showNonCurrentWeek: settings.showNonCurrentWeek,
                                showEndTime: settings.showSectionEndTime,
                                colorSetId: settings.colorSetId,
                                colorOverrides: settings.courseColorOverrides,
                                onTapDayHeader: (weekday) {
                                  scheduleVm.selectWeekday(weekday);
                                  scheduleVm.toggleDayView(true);
                                },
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

  Widget _buildDayView(
    BuildContext context, {
    required int selectedWeek,
    required DateTime effectiveStart,
    required DateTime selectedDate,
    required bool isViewingToday,
    required int totalWeeks,
  }) {
    final controller = AppScope.of(context);
    final scheduleVm = controller.scheduleViewModel;
    final settings = controller.settingsViewModel.settings;
    final scheme = Theme.of(context).colorScheme;
    final day = scheduleVm.selectedWeekday;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final weekMonday = scheduleVm.schedule.dateForWeekAndDay(
      selectedWeek,
      1,
      overrideStart: effectiveStart,
    );

    final dayCourses = scheduleVm
        .coursesForWeek(selectedWeek)
        .where((c) => c.weekday == day)
        .toList()
      ..sort((a, b) => a.startSection.compareTo(b.startSection));

    final weekdayChar = _weekdayChars[day - 1];
    final nextUpcomingId = isViewingToday
        ? _findFirstUpcomingCourseId(dayCourses, selectedDate, now)
        : null;

    return Column(
      children: [
        // 7-day date strip for the selected week
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
          child: Row(
            children: List.generate(7, (i) {
              final w = i + 1;
              final chipDate = DateTime(
                weekMonday.year,
                weekMonday.month,
                weekMonday.day + i,
              );
              final selected = w == day;
              final isChipToday = chipDate.year == today.year &&
                  chipDate.month == today.month &&
                  chipDate.day == today.day;

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Material(
                    color: selected
                        ? scheme.primary
                        : (isChipToday
                            ? scheme.primaryContainer.withValues(alpha: 0.65)
                            : scheme.surfaceContainerHighest
                                .withValues(alpha: 0.45)),
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => scheduleVm.selectWeekday(w),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _weekdayChars[i],
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: selected
                                        ? scheme.onPrimary
                                        : (isChipToday
                                            ? scheme.primary
                                            : scheme.onSurface),
                                  ),
                                ),
                                if (isChipToday) ...[
                                  const SizedBox(width: 2),
                                  Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? scheme.onPrimary
                                          : scheme.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${chipDate.month}/${chipDate.day}',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: selected
                                    ? scheme.onPrimary.withValues(alpha: 0.9)
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        // Daily summary and prev/next navigation bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 10, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${isViewingToday ? '今日' : '${selectedDate.month}月${selectedDate.day}日'}共 ${dayCourses.length} 门课程',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ),
              IconButton(
                tooltip: '前一天',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: (selectedWeek == 1 && day == 1)
                    ? null
                    : () => scheduleVm.stepDay(-1, totalWeeks: totalWeeks),
              ),
              IconButton(
                tooltip: '后一天',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: (selectedWeek == totalWeeks && day == 7)
                    ? null
                    : () => scheduleVm.stepDay(1, totalWeeks: totalWeeks),
              ),
              TextButton(
                onPressed: () => scheduleVm.toggleDayView(false),
                child: const Text('周课表'),
              ),
            ],
          ),
        ),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragEnd: (details) {
              final v = details.primaryVelocity ?? 0;
              if (v < -250) {
                scheduleVm.stepDay(1, totalWeeks: totalWeeks);
              } else if (v > 250) {
                scheduleVm.stepDay(-1, totalWeeks: totalWeeks);
              }
            },
            child: dayCourses.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 72),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.event_available_outlined,
                            size: 48,
                            color: scheme.outline,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '${isViewingToday ? '今日' : '第$selectedWeek周 周$weekdayChar'}暂无课程',
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () => scheduleVm.toggleDayView(false),
                            icon: const Icon(Icons.calendar_view_week_rounded),
                            label: const Text('查看本周课表'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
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
                      final status = isViewingToday
                          ? _courseStatusForToday(
                              course,
                              selectedDate,
                              now,
                              isNextUpcoming: course.id == nextUpcomingId,
                            )
                          : null;
                      final cardOpacity =
                          (status != null && status.ended) ? 0.72 : 1.0;

                      return Opacity(
                        opacity: cardOpacity,
                        child: Card(
                          color: bg,
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 6,
                            ),
                            onTap: () => _openDetailSheet(
                              context,
                              [course],
                              selectedWeek,
                            ),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    course.name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: fg,
                                    ),
                                  ),
                                ),
                                if (status != null) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: status.inProgress
                                          ? scheme.primary
                                          : fg.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      status.label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: status.inProgress
                                            ? scheme.onPrimary
                                            : fg,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                '第${course.startSection}-${course.endSection}节 · $range\n'
                                '${course.classroom.isNotEmpty ? course.classroom : '地点待定'}'
                                '${course.teacher.isNotEmpty ? ' · ${course.teacher}' : ''}',
                                style:
                                    TextStyle(color: fg.withValues(alpha: 0.85)),
                              ),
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
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  String? _findFirstUpcomingCourseId(
    List<CourseBlockData> dayCourses,
    DateTime dayDate,
    DateTime now,
  ) {
    for (final c in dayCourses) {
      final startTime = _sectionClock(dayDate, c.startSection, isEnd: false);
      if (now.isBefore(startTime)) {
        return c.id;
      }
    }
    return null;
  }

  ({String label, bool inProgress, bool ended}) _courseStatusForToday(
    CourseBlockData course,
    DateTime dayDate,
    DateTime now, {
    required bool isNextUpcoming,
  }) {
    final start = _sectionClock(dayDate, course.startSection, isEnd: false);
    final end = _sectionClock(dayDate, course.endSection, isEnd: true);

    if (!now.isBefore(start) && now.isBefore(end)) {
      return (label: '上课中', inProgress: true, ended: false);
    }
    if (!now.isBefore(end)) {
      return (label: '已结束', inProgress: false, ended: true);
    }
    if (isNextUpcoming) {
      final diffMin = start.difference(now).inMinutes;
      final label = diffMin <= 90 ? '${diffMin.clamp(1, 90)}分钟后' : '即将上课';
      return (label: label, inProgress: false, ended: false);
    }
    return (label: '待上课', inProgress: false, ended: false);
  }

  DateTime _sectionClock(DateTime dayDate, int section, {required bool isEnd}) {
    final sec = ScheduleTimeFormat.sectionAt(section);
    final hm = ScheduleTimeFormat.parseHm(isEnd ? sec.end : sec.start);
    return DateTime(dayDate.year, dayDate.month, dayDate.day, hm.$1, hm.$2);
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
