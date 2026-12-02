/// Single teaching week entry from NJUST `jxzl_query` teaching calendar.
class TeachingCalendarWeek {
  const TeachingCalendarWeek({
    required this.weekNumber,
    required this.startDate,
    required this.endDate,
    this.remark = '',
  });

  final int weekNumber;
  final DateTime startDate;
  final DateTime endDate;
  final String remark;
}

/// Complete teaching calendar parsed from NJUST `jxzl_query`.
class TeachingCalendarData {
  const TeachingCalendarData({
    required this.semester,
    required this.availableSemesters,
    required this.firstWeekMonday,
    required this.weeks,
    required this.fetchedAt,
  });

  final String semester;
  final List<String> availableSemesters;
  final DateTime? firstWeekMonday;
  final List<TeachingCalendarWeek> weeks;
  final DateTime fetchedAt;
}
