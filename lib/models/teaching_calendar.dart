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

  Map<String, dynamic> toJson() => {
        'weekNumber': weekNumber,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
        'remark': remark,
      };

  factory TeachingCalendarWeek.fromJson(Map<String, dynamic> json) =>
      TeachingCalendarWeek(
        weekNumber: (json['weekNumber'] as num?)?.toInt() ?? 1,
        startDate: DateTime.tryParse(json['startDate']?.toString() ?? '') ??
            DateTime(2026, 8, 31),
        endDate: DateTime.tryParse(json['endDate']?.toString() ?? '') ??
            DateTime(2026, 9, 6),
        remark: (json['remark'] as String?) ?? '',
      );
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

  Map<String, dynamic> toJson() => {
        'semester': semester,
        'availableSemesters': availableSemesters,
        'firstWeekMonday': firstWeekMonday?.toIso8601String(),
        'weeks': weeks.map((w) => w.toJson()).toList(),
        'fetchedAt': fetchedAt.toIso8601String(),
      };

  factory TeachingCalendarData.fromJson(Map<String, dynamic> json) {
    final rawSemesters = json['availableSemesters'];
    final rawWeeks = json['weeks'];
    return TeachingCalendarData(
      semester: (json['semester'] as String?) ?? '',
      availableSemesters: rawSemesters is List
          ? rawSemesters.map((e) => e.toString()).toList()
          : const [],
      firstWeekMonday: json['firstWeekMonday'] != null
          ? DateTime.tryParse(json['firstWeekMonday'].toString())
          : null,
      weeks: rawWeeks is List
          ? rawWeeks
              .whereType<Map>()
              .map(
                (m) => TeachingCalendarWeek.fromJson(
                  Map<String, dynamic>.from(m),
                ),
              )
              .toList()
          : const [],
      fetchedAt: DateTime.tryParse(json['fetchedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
