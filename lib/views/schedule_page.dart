import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../app/app_scope.dart';
import '../data/course_color_sets.dart';
import '../data/schedule_time_format.dart';
import '../l10n/l10n.dart';
import '../models/course_block_data.dart';
import '../models/app_settings.dart';
import '../models/exam_entry.dart';
import '../utils/live_clock.dart';
import '../utils/wide_layout.dart';
import '../viewmodels/login_view_model.dart';
import '../viewmodels/schedule_view_model.dart';
import '../widgets/agenda_tray.dart';
import '../widgets/app_about_dialog.dart';
import '../widgets/course_detail_sheet.dart';
import '../widgets/donate_action_button.dart';
import '../widgets/exam_detail_sheet.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/perpetual_calendar_sheet.dart';
import '../widgets/schedule_grid.dart';
import '../widgets/schedule_poster_sheet.dart';
import '../widgets/sync_diff_sheet.dart';
import '../widgets/week_selector.dart';
import 'agenda_page.dart';
import 'custom_courses_page.dart';
import 'login_page.dart';
import 'schedule_fullscreen_page.dart';
import 'semester_report_page.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  PageController? _pageController;
  String? _presentedDiffId;
  LoginViewModel? _loginVm;

  /// What the column beside a wide timetable shows.
  ({List<CourseBlockData> courses, int week})? _detail;

  /// Whether the timetable still has [course] as it was: a sync or an edit
  /// elsewhere replaces it.
  static bool _isCurrent(
    ScheduleViewModel scheduleVm,
    CourseBlockData course,
    int week,
  ) {
    // The view of the whole semester leaves out changes of single weeks.
    final shown = scheduleVm.isSemesterView
        ? scheduleVm.allBaseCourses
        : scheduleVm.coursesForWeek(week, includeInactive: true);
    return shown.any(
      (other) =>
          identical(other, course) ||
          // Moved and added classes are made anew each time.
          course.id.contains(RegExp('#move_|^add_')) &&
              other.id == course.id &&
              jsonEncode(other.toJson()) == jsonEncode(course.toJson()),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final vm = AppScope.of(context).loginViewModel;
    if (!identical(vm, _loginVm)) {
      _loginVm?.removeListener(_onLoginChanged);
      _loginVm = vm..addListener(_onLoginChanged);
      WidgetsBinding.instance.addPostFrameCallback((_) => _onLoginChanged());
    }
  }

  @override
  void dispose() {
    _loginVm?.removeListener(_onLoginChanged);
    _pageController?.dispose();
    super.dispose();
  }

  /// Shows pure schedule changes from a sync. Listening here (instead of in
  /// build) keeps the login view model's frequent status updates from
  /// rebuilding the whole timetable.
  void _onLoginChanged() {
    final loginVm = _loginVm;
    if (loginVm == null || !mounted) return;
    final pendingDiff = loginVm.unacknowledgedDiff;
    // 含新成绩/新考试的变动由主界面的居中弹窗提醒，这里只处理纯课表变动。
    if (pendingDiff == null ||
        pendingDiff.hasScoreChanges ||
        pendingDiff.hasExamChanges ||
        pendingDiff.id == _presentedDiffId) {
      return;
    }
    _presentedDiffId = pendingDiff.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      SyncDiffSheet.show(
        context,
        history: loginVm.diffHistory,
        initialSnapshot: pendingDiff,
        onClearHistory: loginVm.clearDiffHistory,
      );
      loginVm.acknowledgeDiffAlerts();
    });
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
    final controller = AppScope.of(context);
    final scheduleVm = controller.scheduleViewModel;
    final weekClassDays = <int, Set<int>>{};
    final picked = await PerpetualCalendarSheet.show(
      context,
      initialDate: selectedDate,
      semesterStart: effectiveStart,
      totalWeeks: totalWeeks,
      exams: controller.examsViewModel.allExams,
      hasClassOn: (date) {
        final mapped = scheduleVm.schedule.weekAndDayForDate(
          date,
          overrideStart: effectiveStart,
          maxWeeks: totalWeeks,
        );
        final days = weekClassDays.putIfAbsent(
          mapped.week,
          () => scheduleVm
              .coursesForWeek(mapped.week)
              .map((c) => c.weekday)
              .toSet(),
        );
        return days.contains(mapped.weekday);
      },
    );
    if (picked != null && context.mounted) {
      scheduleVm.selectDate(
        picked,
        overrideStart: effectiveStart,
        totalWeeks: totalWeeks,
      );
      if (scheduleVm.isSemesterView) {
        scheduleVm.setViewMode(ScheduleViewMode.day);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final scheduleVm = controller.scheduleViewModel;
    final settingsVm = controller.settingsViewModel;
    final examsVm = controller.examsViewModel;
    final notesVm = controller.courseNotesViewModel;
    final loginVm = controller.loginViewModel;

    return ListenableBuilder(
      listenable: Listenable.merge([
        scheduleVm,
        settingsVm,
        examsVm,
        notesVm,
        controller.agendaViewModel,
        liveClock,
      ]),
      builder: (context, _) {
        final settings = settingsVm.settings;
        final totalWeeks = settings.totalWeeks;
        final effectiveStart = scheduleVm.schedule.effectiveSemesterStart(
          overrideStart: settings.semesterStartDate,
        );
        final now = ScheduleTimeFormat.nowBeijing();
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
        if (scheduleVm.isWeekView &&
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

        final showJumpTodayAction =
            (scheduleVm.isDayView && !isViewingToday) ||
                (scheduleVm.isWeekView && selectedWeek != currentWeek);
        final weekdayChar = context.l10n.weekdayShort(scheduleVm.selectedWeekday);
        final scheme = Theme.of(context).colorScheme;
        final allExams = examsVm.allExams;
        final semesterCourseCount =
            scheduleVm.allBaseCourses.map((c) => c.name).toSet().length;

        return Scaffold(
          backgroundColor: settings.liquidGlass ? Colors.transparent : null,
          appBar: AppBar(
            flexibleSpace: settings.liquidGlass
                ? const LiquidGlassAppBarBackground()
                : null,
            titleSpacing: 14,
            titleTextStyle: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontSize: 20),
            title: Semantics(
              button: true,
              onTapHint: context.l10n.scheduleTitleTodayHint,
              child: GestureDetector(
                onTap: () => scheduleVm.jumpToToday(
                  overrideStart: effectiveStart,
                  totalWeeks: totalWeeks,
                ),
                child: switch (scheduleVm.viewMode) {
                  ScheduleViewMode.day => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                '${context.l10n.monthDay(selectedDate.month, selectedDate.day)} $weekdayChar',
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
                                  context.l10n.scheduleToday,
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
                          context.l10n.scheduleWeekNumber(selectedWeek),
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ScheduleViewMode.week => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(context.l10n.scheduleWeekNumber(selectedWeek)),
                        Text(
                          '${weekStart.month}/${weekStart.day}-${weekEnd.month}/${weekEnd.day}',
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ScheduleViewMode.semester => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(context.l10n.scheduleSemesterView),
                        Text(
                          '${scheduleVm.schedule.semester.isNotEmpty ? '${scheduleVm.schedule.semester} · ' : ''}'
                          '${context.l10n.scheduleCourseCount(semesterCourseCount)}',
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                },
              ),
            ),
            actions: [
              if (showJumpTodayAction)
                IconButton(
                  tooltip: context.l10n.scheduleBackToToday,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                  icon: const Icon(Icons.today_rounded),
                  onPressed: () => scheduleVm.jumpToToday(
                    overrideStart: effectiveStart,
                    totalWeeks: totalWeeks,
                  ),
                ),
              KeyedSubtree(
                key: controller.tourAnchors.scheduleViewSwitchKey,
                child: Builder(
                  builder: (btnContext) => Tooltip(
                    message: context.l10n.scheduleSwitchViewTooltip,
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        key: const ValueKey('schedule_view_switch_btn'),
                        customBorder: const CircleBorder(),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          scheduleVm.cycleViewMode();
                        },
                        onLongPress: () {
                          HapticFeedback.mediumImpact();
                          _showViewModeMenu(btnContext, scheduleVm);
                        },
                        child: SizedBox(
                          width: 36,
                          height: 36,
                          child: Center(
                            child: settings.liquidGlass
                                ? Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: scheme.primaryContainer
                                          .withValues(alpha: 0.45),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha:
                                              Theme.of(context).brightness ==
                                                      Brightness.dark
                                                  ? 0.28
                                                  : 0.78,
                                        ),
                                        width: 0.9,
                                      ),
                                    ),
                                    child: Icon(
                                      _viewModeIcon(scheduleVm.viewMode),
                                      size: 19,
                                      color: scheme.primary,
                                    ),
                                  )
                                : Icon(_viewModeIcon(scheduleVm.viewMode)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              KeyedSubtree(
                key: controller.tourAnchors.scheduleMoreMenuKey,
                child: PopupMenuButton<String>(
                  tooltip: context.l10n.scheduleMoreActions,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  constraints: const BoxConstraints(
                    minWidth: 34,
                    minHeight: 36,
                  ),
                onSelected: (value) {
                  switch (value) {
                    case 'pick_date':
                      _pickDate(
                        context,
                        selectedDate: selectedDate,
                        effectiveStart: effectiveStart,
                        totalWeeks: totalWeeks,
                      );
                      break;
                    case 'agenda':
                      AgendaPage.open(context);
                      break;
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
                          builder: (_) => const LoginPage(isGate: false),
                        ),
                      );
                      break;
                    case 'poster':
                      SchedulePosterSheet.show(
                        context,
                        selectedWeek: selectedWeek,
                      );
                      break;
                    case 'diff_history':
                      SyncDiffSheet.show(
                        context,
                        history: loginVm.diffHistory,
                        onClearHistory: loginVm.clearDiffHistory,
                      );
                      break;
                    case 'semester_report':
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const SemesterReportPage(),
                        ),
                      );
                      break;
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'pick_date',
                    child: ListTile(
                      leading: Icon(Icons.calendar_month_outlined),
                      title: Text(context.l10n.scheduleViewByDate),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'agenda',
                    child: ListTile(
                      leading: const Icon(Icons.checklist_rounded),
                      title: Text(context.l10n.featureAgendaTitle),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'custom',
                    child: ListTile(
                      leading: Icon(Icons.edit_calendar_outlined),
                      title: Text(context.l10n.scheduleMenuCustom),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'fullscreen',
                    child: ListTile(
                      leading: Icon(Icons.fullscreen_rounded),
                      title: Text(context.l10n.scheduleMenuFullscreen),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'poster',
                    child: ListTile(
                      leading: Icon(Icons.image_outlined),
                      title: Text(context.l10n.scheduleMenuPoster),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'semester_report',
                    child: ListTile(
                      leading: Icon(Icons.auto_graph_rounded),
                      title: Text(context.l10n.scheduleMenuSemesterReport),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'diff_history',
                    child: ListTile(
                      leading: const Icon(Icons.notifications_active_outlined),
                      title: Text(context.l10n.scheduleMenuDiffHistory),
                      trailing: loginVm.diffHistory.isNotEmpty
                          ? Text(
                              '${loginVm.diffHistory.length}',
                              style: Theme.of(context).textTheme.labelSmall,
                            )
                          : null,
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'sync',
                    child: ListTile(
                      leading: Icon(Icons.school_outlined),
                      title: Text(context.l10n.scheduleMenuSync),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    ),
                  ),
                ],
                ),
              ),
              const DonateActionButton(compact: true),
              const AppAboutActionButton(
                key: ValueKey('about_action_schedule'),
                compact: true,
              ),
            ],
          ),
          body: _withDetailColumn(context, Stack(
            children: [
              Column(
                children: [
                  AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: scheduleVm.isSemesterView
                        ? const SizedBox(width: double.infinity)
                        : WeekSelector(
                            selectedWeek: selectedWeek,
                            currentWeek: currentWeek,
                            totalWeeks: totalWeeks,
                            liquidGlass: settings.liquidGlass,
                            onSelectWeek: (w) =>
                                scheduleVm.selectWeek(w, totalWeeks: totalWeeks),
                          ),
                  ),
                  if (settings.showAgendaTray)
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: scheduleVm.isSemesterView
                          ? const SizedBox(width: double.infinity)
                          : AgendaTray(
                              agenda: controller.agenda,
                              now: now,
                              liquidGlass: settings.liquidGlass,
                            ),
                    ),
                  Expanded(
                    // Tapping blank space cycles day / week / semester view;
                    // courses, exams and headers claim their own taps first.
                    child: GestureDetector(
                      key: const ValueKey('schedule_blank_tap_area'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        scheduleVm.cycleViewMode();
                      },
                      child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      child: KeyedSubtree(
                        key: ValueKey<ScheduleViewMode>(scheduleVm.viewMode),
                        child: switch (scheduleVm.viewMode) {
                          ScheduleViewMode.day => _buildDayView(
                              context,
                              selectedWeek: selectedWeek,
                              effectiveStart: effectiveStart,
                              selectedDate: selectedDate,
                              isViewingToday: isViewingToday,
                              totalWeeks: totalWeeks,
                              allExams: allExams,
                            ),
                          ScheduleViewMode.week => PageView.builder(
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
                                  exams: allExams,
                                  selectedWeek: week,
                                  semesterStartDate: effectiveStart,
                                  slotHeight: settings.rowHeightMode.slotHeight,
                                  fitsScreen:
                                      settings.rowHeightMode == ScheduleRowHeightMode.fit,
                                  pinnedCourses: settings.pinnedCourses,
                                  showWeekend: settings.showWeekend,
                                  showNonCurrentWeek:
                                      settings.showNonCurrentWeek,
                                  showEndTime: settings.showSectionEndTime,
                                  colorSetId: settings.colorSetId,
                                  colorOverrides: settings.courseColorOverrides,
                                  liquidGlass: settings.liquidGlass,
                                  coursesWithPendingTodos:
                                      notesVm.coursesWithPendingTodos,
                                  onTapExam: (exam) => ExamDetailSheet.show(
                                    context,
                                    exam: exam,
                                  ),
                                  onTapDayHeader: (weekday) {
                                    scheduleVm.selectWeekday(weekday);
                                    scheduleVm.setViewMode(ScheduleViewMode.day);
                                  },
                                  onTapCourses: (group) =>
                                      _openDetailSheet(context, group, week),
                                );
                              },
                            ),
                          ScheduleViewMode.semester => ScheduleGrid(
                              courses: scheduleVm.allBaseCourses,
                              exams: const [],
                              selectedWeek: currentWeek,
                              semesterStartDate: effectiveStart,
                              isSemesterOverview: true,
                              slotHeight: settings.rowHeightMode.slotHeight,
                              fitsScreen:
                                  settings.rowHeightMode == ScheduleRowHeightMode.fit,
                              pinnedCourses: settings.pinnedCourses,
                              showWeekend: settings.showWeekend,
                              showNonCurrentWeek: true,
                              showEndTime: settings.showSectionEndTime,
                              colorSetId: settings.colorSetId,
                              colorOverrides: settings.courseColorOverrides,
                              liquidGlass: settings.liquidGlass,
                              coursesWithPendingTodos:
                                  notesVm.coursesWithPendingTodos,
                              onTapDayHeader: (weekday) {
                                scheduleVm.selectWeekday(weekday);
                                scheduleVm.setViewMode(ScheduleViewMode.day);
                              },
                              onTapCourses: (group) =>
                                  _openDetailSheet(context, group, currentWeek),
                            ),
                        },
                      ),
                    ),
                    ),
                  ),
                ],
              ),
            ],
          )),
        );
      },
    );
  }

  Widget _withDetailColumn(BuildContext context, Widget timetable) {
    final wide = isWideLayout(context);
    final controller = AppScope.of(context);
    final shown = _detail;
    final detail = shown != null &&
            shown.courses.every(
              (c) => _isCurrent(controller.scheduleViewModel, c, shown.week),
            )
        ? shown
        : null;
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        // Always first, so that turning the tablet keeps its state.
        Expanded(child: timetable),
        if (wide)
          SizedBox(
            key: const ValueKey('course_detail_column'),
            width: 340,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 12, 12),
              child: LiquidGlassCard(
                enabled: controller.settingsViewModel.settings.liquidGlass,
                child: detail == null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            context.l10n.courseDetailPlaceholder,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                        ),
                      )
                    : Align(
                        alignment: Alignment.topCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: CourseDetailSheet(
                            coursesAtSlot: detail.courses,
                            selectedWeek: detail.week,
                            onEditCustom: _editCustom,
                            onClose: () {
                              if (mounted) setState(() => _detail = null);
                            },
                          ),
                        ),
                      ),
              ),
            ),
          ),
      ],
    );
  }

  static IconData _viewModeIcon(ScheduleViewMode mode) => switch (mode) {
        ScheduleViewMode.day => Icons.view_day_outlined,
        ScheduleViewMode.week => Icons.calendar_view_week_rounded,
        ScheduleViewMode.semester => Icons.grid_view_rounded,
      };

  Future<void> _showViewModeMenu(
    BuildContext btnContext,
    ScheduleViewModel scheduleVm,
  ) async {
    final overlayObj = Overlay.of(btnContext).context.findRenderObject();
    final buttonObj = btnContext.findRenderObject();
    if (overlayObj is! RenderBox || buttonObj is! RenderBox) return;

    final scheme = Theme.of(btnContext).colorScheme;
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        buttonObj.localToGlobal(Offset.zero, ancestor: overlayObj),
        buttonObj.localToGlobal(
          buttonObj.size.bottomRight(Offset.zero),
          ancestor: overlayObj,
        ),
      ),
      Offset.zero & overlayObj.size,
    );

    final selected = await showMenu<ScheduleViewMode>(
      context: btnContext,
      position: position,
      items: [
        for (final mode in ScheduleViewMode.values)
          PopupMenuItem<ScheduleViewMode>(
            value: mode,
            child: ListTile(
              leading: Icon(_viewModeIcon(mode)),
              title: Text(mode.label),
              trailing: scheduleVm.viewMode == mode
                  ? Icon(Icons.check_rounded, color: scheme.primary)
                  : null,
              contentPadding: EdgeInsets.zero,
              dense: true,
            ),
          ),
      ],
    );
    if (selected != null) {
      scheduleVm.setViewMode(selected);
    }
  }

  Widget _buildDayView(
    BuildContext context, {
    required int selectedWeek,
    required DateTime effectiveStart,
    required DateTime selectedDate,
    required bool isViewingToday,
    required int totalWeeks,
    required List<ExamEntry> allExams,
  }) {
    final controller = AppScope.of(context);
    final scheduleVm = controller.scheduleViewModel;
    final notesVm = controller.courseNotesViewModel;
    final settings = controller.settingsViewModel.settings;
    final scheme = Theme.of(context).colorScheme;
    final day = scheduleVm.selectedWeekday;
    final now = ScheduleTimeFormat.nowBeijing();
    final today = DateTime(now.year, now.month, now.day);

    final weekMonday = scheduleVm.schedule.dateForWeekAndDay(
      selectedWeek,
      1,
      overrideStart: effectiveStart,
    );

    final dayCourses = scheduleVm
        .coursesForWeek(selectedWeek)
        .where((c) => c.weekday == day)
        .toList();

    final dayExams = allExams.where((e) {
      final dt = e.startDateTime;
      if (dt == null) return false;
      return dt.year == selectedDate.year &&
          dt.month == selectedDate.month &&
          dt.day == selectedDate.day;
    }).toList();

    // Merge courses and exams into a single chronological daily agenda.
    final timeline = <({int sortMin, CourseBlockData? course, ExamEntry? exam})>[
      for (final c in dayCourses)
        (
          sortMin: _courseStartMinutes(c),
          course: c,
          exam: null,
        ),
      for (final e in dayExams)
        (
          sortMin: e.startDateTime!.hour * 60 + e.startDateTime!.minute,
          course: null,
          exam: e,
        ),
    ]..sort((a, b) {
        final cmp = a.sortMin.compareTo(b.sortMin);
        if (cmp != 0) return cmp;
        // Put exams before courses starting at the exact same minute.
        if (a.exam != null && b.course != null) return -1;
        if (a.course != null && b.exam != null) return 1;
        return 0;
      });

    final weekdayChar = context.l10n.weekdayShort(day);
    final nextUpcomingId = isViewingToday
        ? _findFirstUpcomingCourseId(
            [...dayCourses]..sort(
                (a, b) => _courseStartMinutes(a).compareTo(
                  _courseStartMinutes(b),
                ),
              ),
            selectedDate,
            now,
          )
        : null;
    final nextUpcomingExamId = isViewingToday
        ? _findFirstUpcomingExamId(
            [...dayExams]
              ..sort((a, b) => a.startDateTime!.compareTo(b.startDateTime!)),
            now,
          )
        : null;

    final summaryParts = <String>[
      if (dayCourses.isNotEmpty || dayExams.isEmpty) context.l10n.scheduleCourseCount(dayCourses.length),
      if (dayExams.isNotEmpty) context.l10n.scheduleExamCount(dayExams.length),
    ];
    final summaryText =
        context.l10n.scheduleDaySummary(isViewingToday ? context.l10n.scheduleTodayShort : context.l10n.monthDay(selectedDate.month, selectedDate.day), summaryParts.join(' · '));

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
              final hasExam = allExams.any((e) {
                final dt = e.startDateTime;
                return dt != null &&
                    dt.year == chipDate.year &&
                    dt.month == chipDate.month &&
                    dt.day == chipDate.day;
              });

              final isDark = Theme.of(context).brightness == Brightness.dark;
              final chipContent = InkWell(
                borderRadius: BorderRadius.circular(12),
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
                            context.l10n.weekdayChip(i + 1),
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
                          if (hasExam) ...[
                            const SizedBox(width: 2),
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: selected
                                    ? scheme.errorContainer
                                    : scheme.error,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ] else if (isChipToday) ...[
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
              );

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: settings.liquidGlass
                      ? LiquidGlassSurface(
                          borderRadius: 12,
                          blurSigma: 12,
                          enableShadow: selected,
                          accentColor: selected || isChipToday
                              ? scheme.primary
                              : null,
                          tintColor: selected
                              ? scheme.primary.withValues(
                                  alpha: isDark ? 0.78 : 0.84,
                                )
                              : (isChipToday
                                  ? scheme.primaryContainer
                                      .withValues(alpha: 0.44)
                                  : null),
                          child: Material(
                            type: MaterialType.transparency,
                            child: chipContent,
                          ),
                        )
                      : Material(
                          color: selected
                              ? scheme.primary
                              : (isChipToday
                                  ? scheme.primaryContainer
                                      .withValues(alpha: 0.65)
                                  : scheme.surfaceContainerHighest
                                      .withValues(alpha: 0.45)),
                          borderRadius: BorderRadius.circular(10),
                          child: chipContent,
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
                  summaryText,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ),
              IconButton(
                tooltip: context.l10n.schedulePrevDay,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: (selectedWeek == 1 && day == 1)
                    ? null
                    : () => scheduleVm.stepDay(-1, totalWeeks: totalWeeks),
              ),
              IconButton(
                tooltip: context.l10n.scheduleNextDay,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: (selectedWeek == totalWeeks && day == 7)
                    ? null
                    : () => scheduleVm.stepDay(1, totalWeeks: totalWeeks),
              ),
              TextButton(
                onPressed: () => scheduleVm.toggleDayView(false),
                child: Text(context.l10n.scheduleWeekViewButton),
              ),
            ],
          ),
        ),
        Expanded(
          child: DaySwipeArea(
            onStepDay: (direction) =>
                scheduleVm.stepDay(direction, totalWeeks: totalWeeks),
            child: timeline.isEmpty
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
                            isViewingToday ? context.l10n.scheduleNoCoursesToday : context.l10n.scheduleNoCoursesOnDay(selectedWeek, weekdayChar),
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () => scheduleVm.toggleDayView(false),
                            icon: const Icon(Icons.calendar_view_week_rounded),
                            label: Text(context.l10n.scheduleViewThisWeek),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                    itemCount: timeline.length,
                    itemBuilder: (context, index) {
                      final entry = timeline[index];
                      if (entry.exam != null) {
                        return _buildDayExamCard(
                          context,
                          exam: entry.exam!,
                          isViewingToday: isViewingToday,
                          isNextUpcoming: entry.exam!.id == nextUpcomingExamId,
                          now: now,
                          liquidGlass: settings.liquidGlass,
                        );
                      }
                      final course = entry.course!;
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

                      final isDark =
                          Theme.of(context).brightness == Brightness.dark;
                      final listTile = ListTile(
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
                            '${ScheduleTimeFormat.formatSectionSummary(course.startSection, course.endSection)} · $range\n'
                            '${course.classroom.isNotEmpty ? course.classroom : context.l10n.scheduleLocationTbd}'
                            '${course.teacher.isNotEmpty ? ' · ${course.teacher}' : ''}',
                            style:
                                TextStyle(color: fg.withValues(alpha: 0.85)),
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (notesVm.pendingCountFor(course.name) > 0)
                              Container(
                                margin: const EdgeInsets.only(right: 6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.tertiaryContainer,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  context.l10n.scheduleTodoCount(notesVm.pendingCountFor(course.name)),
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onTertiaryContainer,
                                  ),
                                ),
                              ),
                            if (course.category != null)
                              Chip(
                                label: Text(
                                  course.category!,
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                          ],
                        ),
                      );

                      return Opacity(
                        opacity: cardOpacity,
                        child: settings.liquidGlass
                            ? Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: LiquidGlassSurface(
                                  borderRadius: 18,
                                  blurSigma: 18,
                                  tintColor: bg.withValues(
                                    alpha: isDark ? 0.44 : 0.48,
                                  ),
                                  accentColor: bg,
                                  child: Material(
                                    type: MaterialType.transparency,
                                    child: listTile,
                                  ),
                                ),
                              )
                            : Card(
                                color: bg,
                                margin: const EdgeInsets.only(bottom: 10),
                                child: listTile,
                              ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildDayExamCard(
    BuildContext context, {
    required ExamEntry exam,
    required bool isViewingToday,
    required bool isNextUpcoming,
    required DateTime now,
    required bool liquidGlass,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final status = isViewingToday
        ? _examStatusForToday(exam, now, isNextUpcoming: isNextUpcoming)
        : null;
    final ended = status?.ended ?? exam.isFinishedAt(now);

    return Opacity(
      opacity: ended ? 0.72 : 1.0,
      child: LiquidGlassCard(
        enabled: liquidGlass,
        borderRadius: 18,
        blurSigma: 18,
        tintColor: scheme.errorContainer.withValues(
          alpha: isDark ? 0.58 : 0.64,
        ),
        accentColor: scheme.error,
        cardColor: scheme.errorContainer,
        cardShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: scheme.error.withValues(alpha: 0.55),
            width: 1.1,
          ),
        ),
        margin: const EdgeInsets.only(bottom: 10),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 6,
          ),
          onTap: () => ExamDetailSheet.show(context, exam: exam),
          leading: CircleAvatar(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
            radius: 18,
            child: const Icon(Icons.assignment_late_outlined, size: 18),
          ),
          title: Row(
            children: [
              Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: scheme.error,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  exam.examType,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: scheme.onError,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  exam.courseName,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: scheme.onErrorContainer,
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
                        ? scheme.error
                        : scheme.onErrorContainer.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    status.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: status.inProgress
                          ? scheme.onError
                          : scheme.onErrorContainer,
                    ),
                  ),
                ),
              ],
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '${exam.clockRangeText}\n'
              '${exam.roomAndSeatText}'
              '${exam.campus.isNotEmpty ? ' · ${exam.campus}' : ''}',
              style: TextStyle(
                color: scheme.onErrorContainer.withValues(alpha: 0.88),
              ),
            ),
          ),
        ),
      ),
    );
  }

  int _courseStartMinutes(CourseBlockData course) {
    final hm = ScheduleTimeFormat.parseHm(
      ScheduleTimeFormat.sectionAt(course.startSection).start,
    );
    return hm.$1 * 60 + hm.$2;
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

  String? _findFirstUpcomingExamId(List<ExamEntry> dayExams, DateTime now) {
    for (final e in dayExams) {
      final start = e.startDateTime;
      if (start != null && now.isBefore(start)) {
        return e.id;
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
    return _statusForWindow(
      start,
      end,
      now,
      isNextUpcoming: isNextUpcoming,
      upcomingLabel: context.l10n.statusClassSoon,
      pendingLabel: context.l10n.statusClassPending,
      activeLabel: context.l10n.statusClassActive,
    );
  }

  ({String label, bool inProgress, bool ended}) _examStatusForToday(
    ExamEntry exam,
    DateTime now, {
    required bool isNextUpcoming,
  }) {
    final start = exam.startDateTime!;
    final end = exam.endDateTime ?? start.add(const Duration(hours: 2));
    return _statusForWindow(
      start,
      end,
      now,
      isNextUpcoming: isNextUpcoming,
      upcomingLabel: context.l10n.statusExamSoon,
      pendingLabel: context.l10n.statusExamPending,
      activeLabel: context.l10n.statusExamActive,
    );
  }

  ({String label, bool inProgress, bool ended}) _statusForWindow(
    DateTime start,
    DateTime end,
    DateTime now, {
    required bool isNextUpcoming,
    required String upcomingLabel,
    required String pendingLabel,
    required String activeLabel,
  }) {
    if (!now.isBefore(start) && now.isBefore(end)) {
      return (label: activeLabel, inProgress: true, ended: false);
    }
    if (!now.isBefore(end)) {
      return (label: context.l10n.statusEnded, inProgress: false, ended: true);
    }
    if (isNextUpcoming) {
      final diffMin = ScheduleTimeFormat.beijingDifference(start, now).inMinutes;
      final label = diffMin <= 90 ? context.l10n.statusMinutesLater(diffMin.clamp(1, 90).toInt()) : upcomingLabel;
      return (label: label, inProgress: false, ended: false);
    }
    return (label: pendingLabel, inProgress: false, ended: false);
  }

  DateTime _sectionClock(DateTime dayDate, int section, {required bool isEnd}) =>
      ScheduleTimeFormat.sectionClock(dayDate, section, isEnd: isEnd);

  void _openDetailSheet(
    BuildContext context,
    List<CourseBlockData> group,
    int week,
  ) {
    if (isWideLayout(context)) {
      setState(() => _detail = (courses: group, week: week));
      return;
    }
    CourseDetailSheet.show(
      context,
      coursesAtSlot: group,
      selectedWeek: week,
      onEditCustom: _editCustom,
    );
  }

  void _editCustom(CourseBlockData course) => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => CustomCoursesPage(initialEditCourse: course),
        ),
      );
}

/// Day-view horizontal swipe: follows the finger and commits on either
/// displacement or release velocity.
@visibleForTesting
class DaySwipeArea extends StatefulWidget {
  const DaySwipeArea({
    super.key,
    required this.onStepDay,
    required this.child,
  });

  /// Called with +1 for "next day" (swipe left) and -1 for "previous day".
  final ValueChanged<int> onStepDay;
  final Widget child;

  /// A slow drag past this fraction of the width still advances the day.
  static const double commitFraction = 0.3;

  /// Fast flings commit regardless of how far they travelled.
  static const double flingVelocity = 250;

  /// Drag distance (px) before the content starts following the finger, so
  /// ordinary taps and scroll jitter are unaffected.
  static const double followThreshold = 12;

  @override
  State<DaySwipeArea> createState() => _DaySwipeAreaState();
}

class _DaySwipeAreaState extends State<DaySwipeArea> {
  double _dragDx = 0;
  bool _following = false;

  void _onStart(DragStartDetails details) {
    _dragDx = 0;
    _following = false;
  }

  void _onUpdate(DragUpdateDetails details) {
    _dragDx += details.primaryDelta ?? 0;
    final shouldFollow = _dragDx.abs() > DaySwipeArea.followThreshold;
    if (shouldFollow != _following) {
      setState(() => _following = shouldFollow);
    }
  }

  void _onEnd(DragEndDetails details) {
    final v = details.primaryVelocity ?? 0;
    final width = context.size?.width ?? 0;
    final travelled = _dragDx.abs();
    final committedByDistance =
        width > 0 && travelled > width * DaySwipeArea.commitFraction;
    final committedByFling = v.abs() > DaySwipeArea.flingVelocity;

    // Direction comes from the fling when there is one, otherwise from how far
    // the finger actually moved. A fast flick that barely moves still has a
    // direction; a slow long drag has no meaningful velocity.
    final int? direction;
    if (committedByFling) {
      direction = v < 0 ? 1 : -1;
    } else if (committedByDistance) {
      direction = _dragDx < 0 ? 1 : -1;
    } else {
      direction = null;
    }

    if (_following) setState(() => _following = false);
    _dragDx = 0;
    if (direction != null) widget.onStepDay(direction);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: _onStart,
      onHorizontalDragUpdate: _onUpdate,
      onHorizontalDragEnd: _onEnd,
      child: _following
          ? Transform.translate(
              // Resist the drag so it reads as "pulling against" the day
              // boundary rather than sliding the list off screen.
              offset: Offset(_dragDx * 0.35, 0),
              child: widget.child,
            )
          : widget.child,
    );
  }
}
