/// User preferences for home-screen widgets, local course/exam reminders,
/// periodic background sync, and Android 16 live ongoing course notifications.
class ReminderSettings {
  /// Background sync period for new installs (hours).
  static const int defaultBackgroundSyncIntervalHours = 1;

  const ReminderSettings({
    this.courseReminderEnabled = false,
    this.courseLeadMinutes = 15,
    this.mutedCourseNames = const {},
    this.examReminderEnabled = false,
    this.examDayBeforeEvening = true,
    this.examLeadMinutes = 60,
    this.deadlineReminderEnabled = false,
    this.widgetFollowTheme = true,
    this.backgroundSyncEnabled = false,
    this.backgroundSyncIntervalHours = defaultBackgroundSyncIntervalHours,
    this.notifyNewScores = true,
    this.notifyNewExams = true,
    this.notifyScheduleDiff = true,
    this.liveCourseNotificationEnabled = false,
  });

  final bool courseReminderEnabled;
  final int courseLeadMinutes;
  final Set<String> mutedCourseNames;
  final bool examReminderEnabled;
  final bool examDayBeforeEvening;
  final int examLeadMinutes;

  /// The evening before a course to-do or a lab report is due.
  final bool deadlineReminderEnabled;
  final bool widgetFollowTheme;
  final bool backgroundSyncEnabled;
  final int backgroundSyncIntervalHours;
  final bool notifyNewScores;
  final bool notifyNewExams;
  final bool notifyScheduleDiff;
  final bool liveCourseNotificationEnabled;

  ReminderSettings copyWith({
    bool? courseReminderEnabled,
    int? courseLeadMinutes,
    Set<String>? mutedCourseNames,
    bool? examReminderEnabled,
    bool? examDayBeforeEvening,
    int? examLeadMinutes,
    bool? deadlineReminderEnabled,
    bool? widgetFollowTheme,
    bool? backgroundSyncEnabled,
    int? backgroundSyncIntervalHours,
    bool? notifyNewScores,
    bool? notifyNewExams,
    bool? notifyScheduleDiff,
    bool? liveCourseNotificationEnabled,
  }) {
    return ReminderSettings(
      courseReminderEnabled:
          courseReminderEnabled ?? this.courseReminderEnabled,
      courseLeadMinutes: courseLeadMinutes ?? this.courseLeadMinutes,
      mutedCourseNames: mutedCourseNames ?? this.mutedCourseNames,
      examReminderEnabled: examReminderEnabled ?? this.examReminderEnabled,
      examDayBeforeEvening: examDayBeforeEvening ?? this.examDayBeforeEvening,
      examLeadMinutes: examLeadMinutes ?? this.examLeadMinutes,
      deadlineReminderEnabled:
          deadlineReminderEnabled ?? this.deadlineReminderEnabled,
      widgetFollowTheme: widgetFollowTheme ?? this.widgetFollowTheme,
      backgroundSyncEnabled:
          backgroundSyncEnabled ?? this.backgroundSyncEnabled,
      backgroundSyncIntervalHours:
          backgroundSyncIntervalHours ?? this.backgroundSyncIntervalHours,
      notifyNewScores: notifyNewScores ?? this.notifyNewScores,
      notifyNewExams: notifyNewExams ?? this.notifyNewExams,
      notifyScheduleDiff: notifyScheduleDiff ?? this.notifyScheduleDiff,
      liveCourseNotificationEnabled:
          liveCourseNotificationEnabled ?? this.liveCourseNotificationEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'courseReminderEnabled': courseReminderEnabled,
        'courseLeadMinutes': courseLeadMinutes,
        'mutedCourseNames': mutedCourseNames.toList()..sort(),
        'examReminderEnabled': examReminderEnabled,
        'examDayBeforeEvening': examDayBeforeEvening,
        'examLeadMinutes': examLeadMinutes,
        'deadlineReminderEnabled': deadlineReminderEnabled,
        'widgetFollowTheme': widgetFollowTheme,
        'backgroundSyncEnabled': backgroundSyncEnabled,
        'backgroundSyncIntervalHours': backgroundSyncIntervalHours,
        'notifyNewScores': notifyNewScores,
        'notifyNewExams': notifyNewExams,
        'notifyScheduleDiff': notifyScheduleDiff,
        'liveCourseNotificationEnabled': liveCourseNotificationEnabled,
      };

  factory ReminderSettings.fromJson(Map<String, dynamic> json) {
    final rawMuted = json['mutedCourseNames'] as List<dynamic>? ?? const [];
    return ReminderSettings(
      courseReminderEnabled: json['courseReminderEnabled'] as bool? ?? false,
      courseLeadMinutes:
          (json['courseLeadMinutes'] as num?)?.toInt().clamp(5, 60) ?? 15,
      mutedCourseNames: rawMuted.map((e) => e.toString()).toSet(),
      examReminderEnabled: json['examReminderEnabled'] as bool? ?? false,
      examDayBeforeEvening: json['examDayBeforeEvening'] as bool? ?? true,
      examLeadMinutes:
          (json['examLeadMinutes'] as num?)?.toInt().clamp(15, 180) ?? 60,
      deadlineReminderEnabled:
          json['deadlineReminderEnabled'] as bool? ?? false,
      widgetFollowTheme: json['widgetFollowTheme'] as bool? ?? true,
      backgroundSyncEnabled: json['backgroundSyncEnabled'] as bool? ?? false,
      backgroundSyncIntervalHours:
          (json['backgroundSyncIntervalHours'] as num?)?.toInt().clamp(1, 24) ??
              defaultBackgroundSyncIntervalHours,
      notifyNewScores: json['notifyNewScores'] as bool? ?? true,
      notifyNewExams: json['notifyNewExams'] as bool? ?? true,
      notifyScheduleDiff: json['notifyScheduleDiff'] as bool? ?? true,
      liveCourseNotificationEnabled:
          json['liveCourseNotificationEnabled'] as bool? ?? false,
    );
  }
}
