import '../data/schedule_time_format.dart';
import '../models/course_adjustment.dart';
import '../models/course_block_data.dart';
import '../models/course_category_catalog.dart';
import '../models/schedule_result.dart';
import '../models/score_entry.dart';
import 'curriculum_progress_service.dart';

class SemesterReportSummary {
  const SemesterReportSummary({
    required this.semester,
    required this.uniqueCourseCount,
    required this.totalSessions,
    required this.totalHours,
    required this.earlyEightCount,
    required this.latestEndSection,
    required this.latestEndTimeText,
    required this.busiestWeekday,
    required this.busiestWeekdaySessions,
    required this.topBuildings,
    required this.categoryDistribution,
    required this.gpaSummary,
    this.isSemesterGpa = true,
  });

  final String semester;
  final int uniqueCourseCount;
  final int totalSessions;
  final double totalHours;
  final int earlyEightCount;
  final int latestEndSection;
  final String latestEndTimeText;
  final int busiestWeekday;
  final int busiestWeekdaySessions;
  final List<MapEntry<String, int>> topBuildings;
  final Map<String, int> categoryDistribution;
  final GpaSummary gpaSummary;
  final bool isSemesterGpa;

  static const List<String> _weekdayNames = [
    '周一',
    '周二',
    '周三',
    '周四',
    '周五',
    '周六',
    '周日',
  ];

  String get busiestWeekdayLabel =>
      busiestWeekday >= 1 && busiestWeekday <= 7
          ? _weekdayNames[busiestWeekday - 1]
          : '周一';
}

/// Computes rich semester statistics for the 9:16 shareable summary poster.
class SemesterReportService {
  SemesterReportService._();

  static String extractBuildingName(String classroom) {
    final clean = classroom.trim();
    if (clean.isEmpty) return '';
    final m = RegExp(r'^([\u4e00-\u9fa5A-Za-zIVXⅠ-Ⅴ\-]+)').firstMatch(clean);
    if (m != null && m.group(1)!.trim().isNotEmpty) {
      final token = m.group(1)!.trim();
      final stripRoom = RegExp(r'^([\u4e00-\u9fa5]+楼?|[一二三四五六]工)').firstMatch(token);
      if (stripRoom != null) return stripRoom.group(1)!;
      return token;
    }
    return clean;
  }

  static SemesterReportSummary generate({
    required ScheduleResult schedule,
    required List<CourseBlockData> baseCourses,
    required List<CourseAdjustment> adjustments,
    required int totalWeeks,
    required List<ScoreEntry> scores,
    required CourseCategoryCatalog catalog,
    LevelScoreStandard levelStandard = LevelScoreStandard.njustTenLevel,
  }) {
    final clampedWeeks = totalWeeks.clamp(1, 30);
    final uniqueCourses = <String>{};
    var totalSessions = 0;
    var totalSections = 0;
    var earlyEightCount = 0;
    var latestEndSection = 0;
    final weekdayCounts = <int, int>{for (var d = 1; d <= 7; d++) d: 0};
    final buildingCounts = <String, int>{};
    final categoryCounts = <String, int>{};
    final categorySeenCourses = <String>{};

    for (var w = 1; w <= clampedWeeks; w++) {
      final resolved = CourseAdjustmentResolver.resolveForWeek(
        baseCourses: baseCourses,
        adjustments: adjustments,
        week: w,
      );
      for (final c in resolved) {
        uniqueCourses.add(c.name.trim());
        totalSessions++;
        totalSections += c.span;
        if (c.startSection == 1) {
          earlyEightCount++;
        }
        if (c.endSection != ScheduleTimeFormat.noonSection &&
            c.endSection > latestEndSection) {
          latestEndSection = c.endSection;
        }
        weekdayCounts[c.weekday] = (weekdayCounts[c.weekday] ?? 0) + 1;

        final bld = extractBuildingName(c.classroom);
        if (bld.isNotEmpty) {
          buildingCounts[bld] = (buildingCounts[bld] ?? 0) + 1;
        }

        if (categorySeenCourses.add('${c.name.trim()}|${c.courseCode}')) {
          final cat = (c.category != null && c.category!.trim().isNotEmpty)
              ? c.category!.trim()
              : CurriculumProgressService.resolveCategory(
                  courseCode: c.courseCode,
                  courseName: c.name,
                  catalog: catalog,
                );
          categoryCounts[cat] = (categoryCounts[cat] ?? 0) + 1;
        }
      }
    }

    var busiestDay = 1;
    var busiestCount = 0;
    weekdayCounts.forEach((day, count) {
      if (count > busiestCount) {
        busiestCount = count;
        busiestDay = day;
      }
    });

    final topBuildings = buildingCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final latestEndText = latestEndSection > 0
        ? ScheduleTimeFormat.sectionAt(latestEndSection).end
        : '--:--';

    final normalizedSem =
        schedule.semester.replaceAll(' (演示)', '').trim();
    final semesterScores = normalizedSem.isEmpty
        ? const <ScoreEntry>[]
        : scores.where((s) => s.semester.trim() == normalizedSem).toList();
    final useSemesterGpa = semesterScores.isNotEmpty;
    final gpaSummary = GpaCalculator.compute(
      useSemesterGpa ? semesterScores : scores,
      standard: levelStandard,
    );

    return SemesterReportSummary(
      semester: schedule.semester.isNotEmpty ? schedule.semester : '本学期',
      uniqueCourseCount: uniqueCourses.length,
      totalSessions: totalSessions,
      totalHours: totalSections * 45.0 / 60.0,
      earlyEightCount: earlyEightCount,
      latestEndSection: latestEndSection,
      latestEndTimeText: latestEndText,
      busiestWeekday: busiestDay,
      busiestWeekdaySessions: busiestCount,
      topBuildings: topBuildings.take(3).toList(),
      categoryDistribution: categoryCounts,
      gpaSummary: gpaSummary,
      isSemesterGpa: useSemesterGpa,
    );
  }
}
