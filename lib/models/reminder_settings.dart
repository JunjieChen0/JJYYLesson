/// Preferences controlling local Android reminders and home-screen widgets.
class ReminderSettings {
  const ReminderSettings({
    this.courseReminderEnabled = false,
    this.courseLeadMinutes = 15,
    this.mutedCourseNames = const {},
    this.examReminderEnabled = false,
    this.examDayBeforeEvening = true,
    this.examLeadMinutes = 60,
    this.widgetFollowTheme = true,
  });

  final bool courseReminderEnabled;
  final int courseLeadMinutes;
  final Set<String> mutedCourseNames;
  final bool examReminderEnabled;
  final bool examDayBeforeEvening;
  final int examLeadMinutes;
  final bool widgetFollowTheme;

  ReminderSettings copyWith({
    bool? courseReminderEnabled,
    int? courseLeadMinutes,
    Set<String>? mutedCourseNames,
    bool? examReminderEnabled,
    bool? examDayBeforeEvening,
    int? examLeadMinutes,
    bool? widgetFollowTheme,
  }) {
    return ReminderSettings(
      courseReminderEnabled:
          courseReminderEnabled ?? this.courseReminderEnabled,
      courseLeadMinutes: courseLeadMinutes ?? this.courseLeadMinutes,
      mutedCourseNames: mutedCourseNames ?? this.mutedCourseNames,
      examReminderEnabled: examReminderEnabled ?? this.examReminderEnabled,
      examDayBeforeEvening: examDayBeforeEvening ?? this.examDayBeforeEvening,
      examLeadMinutes: examLeadMinutes ?? this.examLeadMinutes,
      widgetFollowTheme: widgetFollowTheme ?? this.widgetFollowTheme,
    );
  }

  Map<String, dynamic> toJson() => {
        'courseReminderEnabled': courseReminderEnabled,
        'courseLeadMinutes': courseLeadMinutes,
        'mutedCourseNames': mutedCourseNames.toList()..sort(),
        'examReminderEnabled': examReminderEnabled,
        'examDayBeforeEvening': examDayBeforeEvening,
        'examLeadMinutes': examLeadMinutes,
        'widgetFollowTheme': widgetFollowTheme,
      };

  factory ReminderSettings.fromJson(Map<String, dynamic> json) {
    final muted = (json['mutedCourseNames'] as List<dynamic>?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toSet() ??
        const <String>{};
    return ReminderSettings(
      courseReminderEnabled: (json['courseReminderEnabled'] as bool?) ?? false,
      courseLeadMinutes:
          ((json['courseLeadMinutes'] as num?) ?? 15).toInt().clamp(5, 60),
      mutedCourseNames: muted,
      examReminderEnabled: (json['examReminderEnabled'] as bool?) ?? false,
      examDayBeforeEvening: (json['examDayBeforeEvening'] as bool?) ?? true,
      examLeadMinutes:
          ((json['examLeadMinutes'] as num?) ?? 60).toInt().clamp(15, 180),
      widgetFollowTheme: (json['widgetFollowTheme'] as bool?) ?? true,
    );
  }
}
