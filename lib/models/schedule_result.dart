import '../data/schedule_time_format.dart';
import 'course_block_data.dart';

/// Complete timetable payload for a semester.
class ScheduleResult {
  const ScheduleResult({
    required this.semester,
    required this.courses,
    this.availableSemesters = const [],
    this.semesterStartDate,
    this.totalWeeks = 20,
    this.syncedAt,
    this.source = 'local',
    this.isComplete = true,
  });

  final String semester;
  final List<String> availableSemesters;
  final DateTime? semesterStartDate;
  final int totalWeeks;
  final List<CourseBlockData> courses;
  final DateTime? syncedAt;
  final String source;
  final bool isComplete;

  static const Map<String, String> knownSemesterStarts = {
    '2024-2025-1': '2024-09-02',
    '2024-2025-2': '2025-02-24',
    '2025-2026-1': '2025-09-01',
    '2025-2026-2': '2026-02-23',
    '2026-2027-1': '2026-08-24',
    '2026-2027-2': '2027-02-22',
  };

  /// Snaps any [date] to the Monday (00:00:00) of its calendar week.
  static DateTime snapToMonday(DateTime date) {
    return DateTime(
      date.year,
      date.month,
      date.day - (date.weekday - DateTime.monday),
    );
  }

  /// Infers the Monday of Week 1 from an NJUST term id like `2026-2027-1`.
  static DateTime? inferSemesterStartFromTerm(String semester) {
    final trimmed = semester.trim();
    if (trimmed.isEmpty) return null;
    final known = knownSemesterStarts[trimmed];
    if (known != null) {
      final parsed = DateTime.tryParse(known);
      if (parsed != null) return snapToMonday(parsed);
    }
    final m = RegExp(r'^(\d{4})-(\d{4})-([12])$').firstMatch(trimmed);
    if (m == null) return null;
    final y1 = int.parse(m.group(1)!);
    final y2 = int.parse(m.group(2)!);
    final term = m.group(3)!;
    return term == '1'
        ? snapToMonday(DateTime(y1, 9, 1))
        : snapToMonday(DateTime(y2, 2, 23));
  }

  /// Derives a plausible semester Monday when neither settings nor term id provide one.
  static DateTime fallbackStartForDate(DateTime referenceDate) {
    final y = referenceDate.year;
    final String key;
    final DateTime fallbackAnchor;
    if (referenceDate.month >= 8) {
      key = '$y-${y + 1}-1';
      fallbackAnchor = DateTime(y, 9, 1);
    } else if (referenceDate.month == 1) {
      key = '${y - 1}-$y-1';
      fallbackAnchor = DateTime(y - 1, 9, 1);
    } else {
      key = '${y - 1}-$y-2';
      fallbackAnchor = DateTime(y, 2, 23);
    }
    final known = knownSemesterStarts[key];
    if (known != null) {
      final parsed = DateTime.tryParse(known);
      if (parsed != null) return snapToMonday(parsed);
    }
    return snapToMonday(fallbackAnchor);
  }

  /// Resolves the canonical Week 1 Monday across manual override, synced calendar, and term inference.
  DateTime effectiveSemesterStart({
    DateTime? overrideStart,
    DateTime? referenceDate,
  }) {
    final chosen = overrideStart ??
        semesterStartDate ??
        inferSemesterStartFromTerm(semester) ??
        fallbackStartForDate(referenceDate ?? ScheduleTimeFormat.todayBeijing());
    return snapToMonday(chosen);
  }

  /// Computes the calendar date for a given 1-based [week] and [weekday] (1=Mon..7=Sun).
  DateTime dateForWeekAndDay(
    int week,
    int weekday, {
    DateTime? overrideStart,
    DateTime? referenceDate,
  }) {
    final start = effectiveSemesterStart(
      overrideStart: overrideStart,
      referenceDate: referenceDate,
    );
    return DateTime(
      start.year,
      start.month,
      start.day + (week - 1) * 7 + (weekday - 1),
    );
  }

  /// Maps a calendar [date] to its `(week, weekday)` pair clamped to `1..maxWeeks`.
  ({int week, int weekday}) weekAndDayForDate(
    DateTime date, {
    DateTime? overrideStart,
    int? maxWeeks,
  }) {
    return (
      week: currentWeekForDate(
        date,
        overrideStart: overrideStart,
        maxWeeks: maxWeeks,
      ),
      weekday: date.weekday.clamp(1, 7),
    );
  }

  /// Computes the 1-based teaching week for [date], clamped to `1..maxWeeks`.
  int currentWeekForDate(
    DateTime date, {
    DateTime? overrideStart,
    int? maxWeeks,
  }) {
    final startDay = effectiveSemesterStart(
      overrideStart: overrideStart,
      referenceDate: date,
    );
    final startUtc = DateTime.utc(startDay.year, startDay.month, startDay.day);
    final targetUtc = DateTime.utc(date.year, date.month, date.day);
    final diffDays = targetUtc.difference(startUtc).inDays;
    final limit = maxWeeks ?? totalWeeks;
    if (diffDays < 0) return 1;
    final week = (diffDays ~/ 7) + 1;
    return week.clamp(1, limit);
  }

  ScheduleResult copyWith({
    String? semester,
    List<String>? availableSemesters,
    DateTime? semesterStartDate,
    int? totalWeeks,
    List<CourseBlockData>? courses,
    DateTime? syncedAt,
    String? source,
    bool? isComplete,
  }) {
    return ScheduleResult(
      semester: semester ?? this.semester,
      availableSemesters: availableSemesters ?? this.availableSemesters,
      semesterStartDate: semesterStartDate ?? this.semesterStartDate,
      totalWeeks: totalWeeks ?? this.totalWeeks,
      courses: courses ?? this.courses,
      syncedAt: syncedAt ?? this.syncedAt,
      source: source ?? this.source,
      isComplete: isComplete ?? this.isComplete,
    );
  }

  Map<String, dynamic> toJson() => {
        'semester': semester,
        'availableSemesters': availableSemesters,
        'semesterStartDate': semesterStartDate == null
            ? null
            : ScheduleTimeFormat.formatBeijingDateIso(semesterStartDate!),
        'totalWeeks': totalWeeks,
        'courses': courses.map((c) => c.toJson()).toList(),
        'syncedAt': syncedAt?.toIso8601String(),
        'source': source,
      };

  factory ScheduleResult.fromJson(Map<String, dynamic> json) {
    return ScheduleResult(
      semester: (json['semester'] as String?) ?? '',
      availableSemesters: (json['availableSemesters'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      semesterStartDate: json['semesterStartDate'] != null
          ? ScheduleTimeFormat.parseBeijingDate(
              json['semesterStartDate'].toString(),
            )
          : null,
      totalWeeks: ((json['totalWeeks'] as num?) ?? 20).toInt().clamp(1, 30),
      courses: (json['courses'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(CourseBlockData.fromJson)
              .toList() ??
          const [],
      syncedAt: json['syncedAt'] != null
          ? DateTime.tryParse(json['syncedAt'].toString())
          : null,
      source: (json['source'] as String?) ?? 'local',
      isComplete: (json['isComplete'] as bool?) ?? true,
    );
  }
}
