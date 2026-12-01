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
  });

  final String semester;
  final List<String> availableSemesters;
  final DateTime? semesterStartDate;
  final int totalWeeks;
  final List<CourseBlockData> courses;
  final DateTime? syncedAt;
  final String source;

  /// Computes the 1-based teaching week for [date], clamped to `1..totalWeeks`.
  int currentWeekForDate(DateTime date, {DateTime? overrideStart}) {
    final start = overrideStart ?? semesterStartDate;
    if (start == null) return 1;
    final startDay = DateTime(start.year, start.month, start.day);
    final targetDay = DateTime(date.year, date.month, date.day);
    final diffDays = targetDay.difference(startDay).inDays;
    if (diffDays < 0) return 1;
    final week = (diffDays ~/ 7) + 1;
    return week.clamp(1, totalWeeks);
  }

  ScheduleResult copyWith({
    String? semester,
    List<String>? availableSemesters,
    DateTime? semesterStartDate,
    int? totalWeeks,
    List<CourseBlockData>? courses,
    DateTime? syncedAt,
    String? source,
  }) {
    return ScheduleResult(
      semester: semester ?? this.semester,
      availableSemesters: availableSemesters ?? this.availableSemesters,
      semesterStartDate: semesterStartDate ?? this.semesterStartDate,
      totalWeeks: totalWeeks ?? this.totalWeeks,
      courses: courses ?? this.courses,
      syncedAt: syncedAt ?? this.syncedAt,
      source: source ?? this.source,
    );
  }

  Map<String, dynamic> toJson() => {
        'semester': semester,
        'availableSemesters': availableSemesters,
        'semesterStartDate': semesterStartDate?.toIso8601String(),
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
          ? DateTime.tryParse(json['semesterStartDate'].toString())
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
    );
  }
}
