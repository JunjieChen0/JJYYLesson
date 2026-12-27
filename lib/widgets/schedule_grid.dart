import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/app_type_scale.dart';
import '../data/course_color_sets.dart';
import '../data/schedule_time_format.dart';
import '../models/course_block_data.dart';
import '../models/exam_entry.dart';
import 'app_background.dart';
import 'liquid_glass.dart';
import 'schedule_time_axis.dart';
import '../l10n/l10n.dart';

typedef CourseGroupTapCallback = void Function(
  List<CourseBlockData> coursesAtSlot,
);

/// Weekly timetable grid with 13 NJUST periods, break bands, and overlap badges.
class ScheduleGrid extends StatelessWidget {
  const ScheduleGrid({
    super.key,
    required this.courses,
    required this.selectedWeek,
    required this.semesterStartDate,
    required this.slotHeight,
    required this.showWeekend,
    required this.showNonCurrentWeek,
    required this.showEndTime,
    required this.colorSetId,
    required this.colorOverrides,
    required this.onTapCourses,
    this.exams = const [],
    this.onTapExam,
    this.onTapDayHeader,
    this.breakBandHeight = 20.0,
    this.isSemesterOverview = false,
    this.liquidGlass = false,
    this.coursesWithPendingTodos = const <String>{},
    this.pinnedCourses = const <String>{},
    this.fitsScreen = false,
  });

  final List<CourseBlockData> courses;
  final List<ExamEntry> exams;
  final int selectedWeek;
  final DateTime semesterStartDate;
  final double slotHeight;
  final bool showWeekend;
  final bool showNonCurrentWeek;
  final bool showEndTime;
  final String colorSetId;
  final Map<String, String> colorOverrides;
  final CourseGroupTapCallback onTapCourses;
  final ValueChanged<ExamEntry>? onTapExam;
  final ValueChanged<int>? onTapDayHeader;
  final double breakBandHeight;
  final bool isSemesterOverview;
  final bool liquidGlass;
  final Set<String> coursesWithPendingTodos;

  /// [CourseBlockData.slotKey] of the courses shown on top of their slot.
  final Set<String> pinnedCourses;

  /// Works out the row height so that all periods fit, ignoring [slotHeight].
  final bool fitsScreen;

  static const double _headerHeight = 44;
  // Keeps the last rows clear of the floating navigation bar.
  static const double _bottomPadding = 84;
  static const double _noonRowFactor = 1.35;

  ScheduleGrid _fittedTo(double height, double textScale) {
    final hasNoonCourses = _hasNoonCourses(_buildDisplayGroups(_dayCount));
    final bands = ScheduleTimeFormat.breakBands.length - (hasNoonCourses ? 1 : 0);
    final rows =
        ScheduleTimeFormat.totalSections + (hasNoonCourses ? _noonRowFactor : 0);
    final free =
        height - _headerHeight - _bottomPadding - bands * breakBandHeight;
    // Period number and start time must stay readable; below that it scrolls.
    final fitted = (free / rows).clamp(28.0 * textScale, 96.0 * textScale);
    return ScheduleGrid(
      courses: courses,
      selectedWeek: selectedWeek,
      semesterStartDate: semesterStartDate,
      slotHeight: fitted,
      showWeekend: showWeekend,
      showNonCurrentWeek: showNonCurrentWeek,
      showEndTime: showEndTime && fitted >= 40 * textScale,
      colorSetId: colorSetId,
      colorOverrides: colorOverrides,
      onTapCourses: onTapCourses,
      exams: exams,
      onTapExam: onTapExam,
      onTapDayHeader: onTapDayHeader,
      breakBandHeight: breakBandHeight,
      isSemesterOverview: isSemesterOverview,
      liquidGlass: liquidGlass,
      coursesWithPendingTodos: coursesWithPendingTodos,
      pinnedCourses: pinnedCourses,
    );
  }

  int get _dayCount => showWeekend ? 7 : 5;

  static bool _hasNoonCourses(List<List<CourseBlockData>> groups) => groups.any(
        (g) => ScheduleTimeFormat.isNoonSection(g.first.startSection),
      );

  double _bandHeightFor(ScheduleBreakBand band, double noonBandHeight) =>
      band.afterSection == 5 ? noonBandHeight : breakBandHeight;

  double _topForSection(int section, double noonBandHeight) {
    if (ScheduleTimeFormat.isNoonSection(section)) {
      return 5 * slotHeight;
    }
    final s = section.clamp(1, ScheduleTimeFormat.totalSections);
    var top = (s - 1) * slotHeight;
    for (final band in ScheduleTimeFormat.breakBands) {
      if (s > band.afterSection) {
        top += _bandHeightFor(band, noonBandHeight);
      }
    }
    return top;
  }

  double _heightForRange(
    int startSection,
    int endSection,
    double noonBandHeight,
    double totalGridHeight,
  ) {
    if (ScheduleTimeFormat.isNoonSection(startSection)) {
      return noonBandHeight;
    }
    final startTop = _topForSection(startSection, noonBandHeight);
    final endBottom = _topForSection(endSection, noonBandHeight) + slotHeight;
    return (endBottom - startTop).clamp(slotHeight, totalGridHeight);
  }

  @override
  Widget build(BuildContext context) {
    if (fitsScreen) {
      final textScale = MediaQuery.textScalerOf(context).scale(1);
      return LayoutBuilder(
        builder: (_, constraints) =>
            _fittedTo(constraints.maxHeight, textScale),
      );
    }
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final dayCount = _dayCount;
    final monday = DateTime(
      semesterStartDate.year,
      semesterStartDate.month,
      semesterStartDate.day - (semesterStartDate.weekday - DateTime.monday),
    );
    final weekStart = DateTime(
      monday.year,
      monday.month,
      monday.day + (selectedWeek - 1) * 7,
    );
    final now = ScheduleTimeFormat.nowBeijing();
    final dayBuckets = _buildDisplayGroups(dayCount);
    final weekExams = _buildWeekExams(weekStart, dayCount);
    final hasNoonCourses = _hasNoonCourses(dayBuckets);
    final effectiveNoonBandHeight = hasNoonCourses
        ? math.max(breakBandHeight, slotHeight * _noonRowFactor)
        : breakBandHeight;

    final totalGridHeight = ScheduleTimeFormat.totalSections * slotHeight +
        ScheduleTimeFormat.breakBands.fold<double>(
          0,
          (sum, b) => sum + _bandHeightFor(b, effectiveNoonBandHeight),
        );

    return Column(
      children: [
        // Day header row
        ClipRect(
          child: liquidGlass && LiquidGlassQuality.of(context).usesBackdrop
              ? BackdropFilter(
                  filter: liquidGlassFilter(18, isDark: isDark),
                  child: _buildDayHeaderBar(
                    scheme: scheme,
                    isDark: isDark,
                    dayCount: dayCount,
                    weekStart: weekStart,
                    now: now,
                  ),
                )
              : _buildDayHeaderBar(
                  scheme: scheme,
                  isDark: isDark,
                  dayCount: dayCount,
                  weekStart: weekStart,
                  now: now,
                ),
        ),
        // Scrollable timetable body
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: _bottomPadding),
            child: SizedBox(
              height: totalGridHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScheduleTimeAxis(
                    slotHeight: slotHeight,
                    breakBandHeight: breakBandHeight,
                    noonBandHeight: effectiveNoonBandHeight,
                    showEndTime: showEndTime,
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final colWidth = constraints.maxWidth / dayCount;

                        // Course tiles share one backdrop read via
                        // BackdropFilter.grouped (see LiquidGlassSurface).
                        return BackdropGroup(child: Stack(
                          children: [
                            // Grid lines & break bands
                            Column(
                              children: [
                                for (final sec in ScheduleTimeFormat.sections) ...[
                                  Container(
                                    height: slotHeight,
                                    decoration: BoxDecoration(
                                      border: Border(
                                        bottom: BorderSide(
                                          color: scheme.outlineVariant.withValues(
                                            alpha: (sec.section == 3 ||
                                                    sec.section == 7)
                                                ? 0.55
                                                : 0.25,
                                          ),
                                          width: (sec.section == 3 ||
                                                  sec.section == 7)
                                              ? 1.0
                                              : 0.5,
                                        ),
                                      ),
                                    ),
                                      child: Row(
                                        children: [
                                          for (var d = 0; d < dayCount; d++)
                                            Expanded(
                                              child: Builder(
                                                builder: (_) {
                                                  final colDate = DateTime(
                                                    weekStart.year,
                                                    weekStart.month,
                                                    weekStart.day + d,
                                                  );
                                                  final isTodayCol =
                                                      !isSemesterOverview &&
                                                          colDate.year ==
                                                              now.year &&
                                                          colDate.month ==
                                                              now.month &&
                                                          colDate.day ==
                                                              now.day;
                                                  return Container(
                                                    decoration: BoxDecoration(
                                                      color: isTodayCol
                                                          ? scheme
                                                              .primaryContainer
                                                              .withValues(
                                                                alpha: 0.14,
                                                              )
                                                          : null,
                                                      border: Border(
                                                        right: BorderSide(
                                                          color: scheme
                                                              .outlineVariant
                                                              .withValues(
                                                                alpha: 0.2,
                                                              ),
                                                          width: 0.5,
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),
                                            ),
                                        ],
                                      ),
                                  ),
                                  for (final band
                                      in ScheduleTimeFormat.breakBands)
                                    if (band.afterSection == sec.section)
                                      _buildBreakBandRow(
                                        context: context,
                                        scheme: scheme,
                                        band: band,
                                        bandHeight: _bandHeightFor(
                                          band,
                                          effectiveNoonBandHeight,
                                        ),
                                        showColumns:
                                            band.afterSection == 5 &&
                                            hasNoonCourses,
                                        dayCount: dayCount,
                                        weekStart: weekStart,
                                        now: now,
                                      ),
                                ],
                              ],
                            ),
                            // Course blocks
                            for (final group in dayBuckets)
                              _buildCourseCard(
                                context: context,
                                group: group,
                                colWidth: colWidth,
                                brightness: brightness,
                                noonBandHeight: effectiveNoonBandHeight,
                                totalGridHeight: totalGridHeight,
                              ),
                            // Exam blocks overlaid in distinct warning styling
                            for (final item in weekExams)
                              _buildExamCard(
                                context: context,
                                exam: item.exam,
                                dayIndex: item.dayIndex,
                                colWidth: colWidth,
                                noonBandHeight: effectiveNoonBandHeight,
                                totalGridHeight: totalGridHeight,
                              ),
                          ],
                        ));
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDayHeaderBar({
    required ColorScheme scheme,
    required bool isDark,
    required int dayCount,
    required DateTime weekStart,
    required DateTime now,
  }) {
    return Container(
      height: _headerHeight,
      decoration: BoxDecoration(
        color: liquidGlass
            ? (isDark
                ? const Color(0xFF141C2A).withValues(alpha: 0.30)
                : Colors.white.withValues(alpha: 0.34))
            : scheme.surface.withValues(alpha: 0.72),
        border: Border(
          bottom: BorderSide(
            color: liquidGlass
                ? Colors.white.withValues(alpha: isDark ? 0.16 : 0.68)
                : scheme.outlineVariant.withValues(alpha: 0.5),
            width: liquidGlass ? 0.8 : 1.0,
          ),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Center(
              child: Text(
                isSemesterOverview ? appL10n.scheduleGrid7 : appL10n.scheduleGrid8(weekStart.month),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          for (var d = 0; d < dayCount; d++)
            Expanded(
              child: Builder(
                builder: (context) {
                  final date = DateTime(
                    weekStart.year,
                    weekStart.month,
                    weekStart.day + d,
                  );
                  final isToday = !isSemesterOverview &&
                      date.year == now.year &&
                      date.month == now.month &&
                      date.day == now.day;
                  return InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: onTapDayHeader != null
                        ? () => onTapDayHeader!(d + 1)
                        : null,
                    child: Container(
                      decoration: isToday
                          ? BoxDecoration(
                              color: scheme.primaryContainer.withValues(
                                alpha: liquidGlass ? 0.48 : 0.55,
                              ),
                              borderRadius: BorderRadius.circular(8),
                              border: liquidGlass
                                  ? Border.all(
                                      color: Colors.white.withValues(
                                        alpha: isDark ? 0.22 : 0.78,
                                      ),
                                      width: 0.8,
                                    )
                                  : null,
                            )
                          : null,
                      margin: const EdgeInsets.symmetric(
                        vertical: 4,
                        horizontal: 2,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              context.l10n.weekdayShort(d + 1),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: isToday
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color:
                                    isToday ? scheme.primary : scheme.onSurface,
                              ),
                            ),
                            if (!isSemesterOverview)
                              Text(
                                '${date.month}/${date.day}',
                                style: TextStyle(
                                  fontSize: AppTypeScale.micro,
                                  color: isToday
                                      ? scheme.primary
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  /// Groups overlapping courses in the same day so a primary block displays
  /// cleanly with a `+N` badge when multiple courses collide.
  List<List<CourseBlockData>> _buildDisplayGroups(int dayCount) {
    final visible = courses.where((c) {
      if (c.weekday < 1 || c.weekday > dayCount) return false;
      if (isSemesterOverview || c.isActiveInWeek(selectedWeek)) return true;
      return showNonCurrentWeek;
    }).toList();

    // Active courses take priority over inactive ones when colliding.
    visible.sort((a, b) {
      final aActive = a.isActiveInWeek(selectedWeek) ? 0 : 1;
      final bActive = b.isActiveInWeek(selectedWeek) ? 0 : 1;
      if (aActive != bActive) return aActive.compareTo(bActive);
      if (isSemesterOverview) {
        final aFirst = a.weekSpec.weeks.isEmpty ? 99 : a.weekSpec.weeks.first;
        final bFirst = b.weekSpec.weeks.isEmpty ? 99 : b.weekSpec.weeks.first;
        if (aFirst != bFirst) return aFirst.compareTo(bFirst);
      }
      return a.startSection.compareTo(b.startSection);
    });

    final groups = <List<CourseBlockData>>[];
    for (final course in visible) {
      List<CourseBlockData>? matchedGroup;
      for (final g in groups) {
        if (g.any((existing) => existing.overlapsWith(course))) {
          matchedGroup = g;
          break;
        }
      }
      if (matchedGroup != null) {
        matchedGroup.add(course);
      } else {
        groups.add([course]);
      }
    }
    return [for (final group in groups) _pinnedFirst(group)];
  }

  /// A course that is not held this week never covers one that is.
  List<CourseBlockData> _pinnedFirst(List<CourseBlockData> group) {
    bool isActive(CourseBlockData c) =>
        isSemesterOverview || c.isActiveInWeek(selectedWeek);
    final pinned = CourseBlockData.pinnedAmong(
      group.where((c) => isActive(c) == isActive(group.first)),
      pinnedCourses,
    );
    if (pinned == null) return group;
    return [pinned, ...group.where((c) => !identical(c, pinned))];
  }

  Widget _buildBreakBandRow({
    required BuildContext context,
    required ColorScheme scheme,
    required ScheduleBreakBand band,
    required double bandHeight,
    required bool showColumns,
    required int dayCount,
    required DateTime weekStart,
    required DateTime now,
  }) {
    final label = Text(
      '${band.label} (${band.timeRange})',
      style: TextStyle(
        fontSize: AppTypeScale.micro,
        color: scheme.onSurfaceVariant.withValues(
          alpha: AppBackground.faintTextAlpha(context, 0.75),
        ),
      ),
    );
    if (!showColumns) {
      return Container(
        height: bandHeight,
        width: double.infinity,
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
        alignment: Alignment.center,
        child: label,
      );
    }
    return Container(
      height: bandHeight,
      width: double.infinity,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.25),
        border: Border(
          bottom: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.55),
            width: 1.0,
          ),
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            children: [
              for (var d = 0; d < dayCount; d++)
                Expanded(
                  child: Builder(
                    builder: (_) {
                      final colDate = DateTime(
                        weekStart.year,
                        weekStart.month,
                        weekStart.day + d,
                      );
                      final isTodayCol = !isSemesterOverview &&
                          colDate.year == now.year &&
                          colDate.month == now.month &&
                          colDate.day == now.day;
                      return Container(
                        decoration: BoxDecoration(
                          color: isTodayCol
                              ? scheme.primaryContainer.withValues(alpha: 0.14)
                              : null,
                          border: Border(
                            right: BorderSide(
                              color:
                                  scheme.outlineVariant.withValues(alpha: 0.2),
                              width: 0.5,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
          label,
        ],
      ),
    );
  }

  Widget _buildCourseCard({
    required BuildContext context,
    required List<CourseBlockData> group,
    required double colWidth,
    required Brightness brightness,
    required double noonBandHeight,
    required double totalGridHeight,
  }) {
    final primary = group.first;
    final isCurrent =
        isSemesterOverview || primary.isActiveInWeek(selectedWeek);
    final compactWeeks =
        isSemesterOverview ? primary.weekSpec.formatCompact() : '';
    final top = _topForSection(primary.startSection, noonBandHeight) + 1.5;
    final height = _heightForRange(
          primary.startSection,
          primary.endSection,
          noonBandHeight,
          totalGridHeight,
        ) -
        3.0;
    final left = (primary.weekday - 1) * colWidth + 1.5;
    final width = (colWidth - 3.0).clamp(24.0, 500.0);

    final bg = CourseColorSets.colorForCourse(
      primary.name,
      setId: colorSetId,
      overrideHex: colorOverrides[primary.name],
      brightness: brightness,
    );
    final isDark = brightness == Brightness.dark;
    final fg = CourseColorSets.foregroundFor(bg);
    final effectiveBg = liquidGlass
        ? bg.withValues(alpha: isCurrent ? (isDark ? 0.44 : 0.48) : 0.22)
        : (isCurrent ? bg.withValues(alpha: 0.94) : bg.withValues(alpha: 0.42));
    final effectiveFg =
        isCurrent ? fg : fg.withValues(alpha: 0.55);

    final l10n = context.l10n;
    // One spoken label per block for TalkBack instead of its scattered texts.
    final semanticsLabel = StringBuffer(
      l10n.scheduleCourseSemantics(
        l10n.weekdayShort(primary.weekday),
        primary.startSection,
        primary.endSection,
        primary.name,
      ),
    );
    if (primary.classroom.isNotEmpty) {
      semanticsLabel.write(l10n.scheduleCourseSemanticsRoom(primary.classroom));
    }
    if (group.length > 1) {
      semanticsLabel.write(l10n.scheduleCourseSemanticsMore(group.length - 1));
    }
    if (!isCurrent) semanticsLabel.write(l10n.scheduleCourseSemanticsInactive);

    final cardContent = Material(
      color: liquidGlass ? Colors.transparent : effectiveBg,
      borderRadius: BorderRadius.circular(liquidGlass ? 11 : 8),
      elevation: liquidGlass ? 0 : (isCurrent ? 1 : 0),
      child: Semantics(
        container: true,
        button: true,
        label: semanticsLabel.toString(),
        excludeSemantics: true,
        onTap: () => onTapCourses(group),
        child: InkWell(
          borderRadius: BorderRadius.circular(liquidGlass ? 11 : 8),
          onTap: () => onTapCourses(group),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Stack(
              children: [
                SingleChildScrollView(
                  physics: const NeverScrollableScrollPhysics(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isCurrent ? primary.name : context.l10n.scheduleGrid10(primary.name),
                        maxLines: isSemesterOverview
                            ? (primary.span >= 3 ? 2 : 1)
                            : (primary.span >= 3 ? 3 : 2),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: AppTypeScale.caption,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                          color: effectiveFg,
                        ),
                      ),
                      if (primary.classroom.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          '@${primary.classroom}',
                          maxLines: isSemesterOverview ? 1 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: AppTypeScale.micro,
                            height: 1.1,
                            color: effectiveFg.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                      if (compactWeeks.isNotEmpty) ...[
                        const SizedBox(height: 1),
                        Text(
                          compactWeeks,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: AppTypeScale.micro,
                            height: 1.1,
                            color: effectiveFg.withValues(alpha: 0.78),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (group.length > 1)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '+${group.length - 1}',
                        style: const TextStyle(
                          fontSize: AppTypeScale.micro,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                if (coursesWithPendingTodos.contains(primary.name.trim()))
                  Positioned(
                    right: 1,
                    top: 1,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFFFBBF24)
                            : const Color(0xFFD97706),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.85),
                          width: 0.8,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: liquidGlass
          ? LiquidGlassSurface(
              borderRadius: 11,
              blurSigma: 12,
              tintColor: effectiveBg,
              accentColor: bg,
              enableShadow: isCurrent,
              rimOpacity: isCurrent ? 0.95 : 0.50,
              // A week view puts 20–30 of these on screen at once, so the
              // per-tile sheen and refraction band are dropped; the blur,
              // vibrancy and specular rim that carry the glass read stay.
              quality: LiquidGlassQuality.reduced,
              child: cardContent,
            )
          : cardContent,
    );
  }

  List<({ExamEntry exam, int dayIndex})> _buildWeekExams(
    DateTime weekStart,
    int dayCount,
  ) {
    if (isSemesterOverview) return const [];
    final weekStartUtc =
        DateTime.utc(weekStart.year, weekStart.month, weekStart.day);
    final results = <({ExamEntry exam, int dayIndex})>[];
    for (final exam in exams) {
      final dt = exam.startDateTime;
      if (dt == null) continue;
      final examUtc = DateTime.utc(dt.year, dt.month, dt.day);
      final dayIndex = examUtc.difference(weekStartUtc).inDays;
      if (dayIndex >= 0 && dayIndex < dayCount) {
        results.add((exam: exam, dayIndex: dayIndex));
      }
    }
    return results;
  }

  Widget _buildExamCard({
    required BuildContext context,
    required ExamEntry exam,
    required int dayIndex,
    required double colWidth,
    required double noonBandHeight,
    required double totalGridHeight,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (startSec, endSec) = ScheduleTimeFormat.sectionRangeForClock(
      exam.startDateTime!,
      exam.endDateTime,
    );
    final top = _topForSection(startSec, noonBandHeight) + 1.5;
    final height =
        _heightForRange(startSec, endSec, noonBandHeight, totalGridHeight) -
            3.0;
    final left = dayIndex * colWidth + 1.5;
    final width = (colWidth - 3.0).clamp(24.0, 500.0);

    // A single row has room for exactly one line each of name, time and room,
    // so the "exam" prefix makes way for the name; the colour still tells.
    final singleRow = startSec == endSec;
    final textLines = singleRow ? 1 : 2;

    final examInkWellRaw = InkWell(
      borderRadius: BorderRadius.circular(liquidGlass ? 11 : 8),
      onTap: onTapExam != null ? () => onTapExam!(exam) : null,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                singleRow
                    ? exam.courseName
                    : context.l10n.scheduleGrid11(exam.courseName),
                maxLines: textLines,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                  color: scheme.onErrorContainer,
                ),
              ),
              if (!singleRow) const SizedBox(height: 2),
              Text(
                exam.clockRangeText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: AppTypeScale.micro,
                  height: 1.1,
                  fontWeight: FontWeight.w600,
                  color: scheme.onErrorContainer.withValues(alpha: 0.9),
                ),
              ),
              if (exam.room.isNotEmpty || exam.seat.isNotEmpty)
                Text(
                  '@${exam.room}${exam.seat.isNotEmpty ? ' ${context.l10n.gridExamSeat(exam.seat)}' : ''}',
                  maxLines: textLines,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppTypeScale.micro,
                    height: 1.1,
                    color: scheme.onErrorContainer.withValues(alpha: 0.85),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    final examInkWell = Semantics(
      container: true,
      button: onTapExam != null,
      label: context.l10n.scheduleExamSemantics(
        exam.courseName,
        exam.clockRangeText,
      ),
      excludeSemantics: true,
      onTap: onTapExam != null ? () => onTapExam!(exam) : null,
      child: examInkWellRaw,
    );

    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: liquidGlass
          ? LiquidGlassSurface(
              borderRadius: 11,
              blurSigma: 12,
              tintColor: scheme.errorContainer.withValues(
                alpha: isDark ? 0.58 : 0.64,
              ),
              accentColor: scheme.error,
              child: Material(
                type: MaterialType.transparency,
                child: examInkWell,
              ),
            )
          : Material(
              color: scheme.errorContainer.withValues(alpha: 0.96),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(
                  color: scheme.error.withValues(alpha: 0.72),
                  width: 1.2,
                ),
              ),
              elevation: 1.5,
              child: examInkWell,
            ),
    );
  }
}
