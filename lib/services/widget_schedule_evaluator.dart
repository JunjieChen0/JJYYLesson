import 'dart:ui';

import '../data/course_color_sets.dart';
import '../data/schedule_time_format.dart';
import '../models/agenda.dart';
import '../models/app_settings.dart';
import '../models/course_adjustment.dart';
import '../models/course_block_data.dart';
import '../models/exam_entry.dart';
import '../models/library_models.dart';
import '../models/reminder_settings.dart';
import '../models/schedule_result.dart';

import '../l10n/l10n.dart';
import 'agenda_reminders.dart';

class WidgetCourseOccurrence {
  const WidgetCourseOccurrence({
    required this.course,
    required this.startTime,
    required this.endTime,
    required this.startLabel,
    required this.endLabel,
    required this.isOngoing,
  });

  final CourseBlockData course;
  final DateTime startTime;
  final DateTime endTime;
  final String startLabel;
  final String endLabel;
  final bool isOngoing;
}

class WidgetDayEvaluation {
  const WidgetDayEvaluation({
    required this.currentWeek,
    required this.weekday,
    required this.todayCourses,
    required this.activeCourse,
    required this.nextCourse,
    required this.minutesUntilNext,
    required this.tomorrowFirstCourse,
    required this.upcomingExams,
    this.todayExams = const [],
  });

  final int currentWeek;
  final int weekday;
  final List<WidgetCourseOccurrence> todayCourses;
  final WidgetCourseOccurrence? activeCourse;
  final WidgetCourseOccurrence? nextCourse;
  final int? minutesUntilNext;
  final WidgetCourseOccurrence? tomorrowFirstCourse;
  final List<ExamEntry> upcomingExams;
  final List<ExamEntry> todayExams;
}

class ScheduledReminderItem {
  const ScheduledReminderItem({
    required this.id,
    required this.kind,
    required this.triggerAtEpochMs,
    required this.title,
    required this.body,
    required this.launchRoute,
  });

  final String id;
  final String kind;
  final int triggerAtEpochMs;
  final String title;
  final String body;
  final String launchRoute;

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'triggerAtEpochMs': triggerAtEpochMs,
        'title': title,
        'body': body,
        'launchRoute': launchRoute,
      };
}

/// Pure-Dart evaluator shared by unit tests and Android home-screen widgets / alarms.
class WidgetScheduleEvaluator {
  const WidgetScheduleEvaluator._();

  static const int snapshotSchemaVersion = 1;
  static const int maxQueuedReminders = 200;

  static WidgetDayEvaluation evaluateDay({
    required ScheduleResult schedule,
    required List<CourseBlockData> baseCourses,
    required List<CourseAdjustment> adjustments,
    required List<ExamEntry> exams,
    required DateTime semesterStart,
    required int totalWeeks,
    required DateTime now,
  }) {
    final mapped = schedule.weekAndDayForDate(
      now,
      overrideStart: semesterStart,
      maxWeeks: totalWeeks,
    );
    final today = DateTime(now.year, now.month, now.day);
    final todayList = _occurrencesForDate(
      schedule: schedule,
      baseCourses: baseCourses,
      adjustments: adjustments,
      semesterStart: semesterStart,
      totalWeeks: totalWeeks,
      date: today,
      now: now,
    );

    WidgetCourseOccurrence? active;
    WidgetCourseOccurrence? next;
    for (final occ in todayList) {
      if (occ.isOngoing && active == null) {
        active = occ;
      } else if (occ.startTime.isAfter(now) && next == null) {
        next = occ;
      }
    }

    int? minutesUntilNext;
    if (active != null) {
      minutesUntilNext = ScheduleTimeFormat.beijingDifference(
        active.endTime,
        now,
      ).inMinutes.clamp(0, 999);
    } else if (next != null) {
      minutesUntilNext = ScheduleTimeFormat.beijingDifference(
        next.startTime,
        now,
      ).inMinutes.clamp(0, 999);
    }

    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final tomorrowCourses = _occurrencesForDate(
      schedule: schedule,
      baseCourses: baseCourses,
      adjustments: adjustments,
      semesterStart: semesterStart,
      totalWeeks: totalWeeks,
      date: tomorrow,
      now: now,
    );

    final upcomingExams = exams.where((e) => !e.isFinishedAt(now)).toList()
      ..sort(_compareByStart);
    final todayExams = exams.where((e) {
      final dt = e.startDateTime;
      return dt != null && _isSameDay(dt, today);
    }).toList()
      ..sort(_compareByStart);

    return WidgetDayEvaluation(
      currentWeek: mapped.week,
      weekday: mapped.weekday,
      todayCourses: todayList,
      activeCourse: active,
      nextCourse: next,
      minutesUntilNext: minutesUntilNext,
      tomorrowFirstCourse:
          tomorrowCourses.isEmpty ? null : tomorrowCourses.first,
      upcomingExams: upcomingExams,
      todayExams: todayExams,
    );
  }

  static List<WidgetCourseOccurrence> _occurrencesForDate({
    required ScheduleResult schedule,
    required List<CourseBlockData> baseCourses,
    required List<CourseAdjustment> adjustments,
    required DateTime semesterStart,
    required int totalWeeks,
    required DateTime date,
    required DateTime now,
  }) {
    final monday = ScheduleResult.snapToMonday(semesterStart);
    final dayOnly = DateTime(date.year, date.month, date.day);
    final diffDays = DateTime.utc(dayOnly.year, dayOnly.month, dayOnly.day)
        .difference(DateTime.utc(monday.year, monday.month, monday.day))
        .inDays;
    if (diffDays < 0 || diffDays >= totalWeeks * 7) {
      return const [];
    }
    final week = (diffDays ~/ 7) + 1;
    final weekday = (diffDays % 7) + 1;
    final resolved = CourseAdjustmentResolver.resolveForWeek(
      baseCourses: baseCourses,
      adjustments: adjustments,
      week: week,
    ).where((c) => c.weekday == weekday).toList();

    resolved.sort((a, b) {
      final aSort = ScheduleTimeFormat.isNoonSection(a.startSection)
          ? 5.5
          : a.startSection.toDouble();
      final bSort = ScheduleTimeFormat.isNoonSection(b.startSection)
          ? 5.5
          : b.startSection.toDouble();
      final cmp = aSort.compareTo(bSort);
      if (cmp != 0) return cmp;
      return a.endSection.compareTo(b.endSection);
    });

    return [
      for (final c in resolved)
        () {
          final startSec = ScheduleTimeFormat.sectionAt(c.startSection);
          final endSec = ScheduleTimeFormat.sectionAt(c.endSection);
          final startTime = ScheduleTimeFormat.sectionClock(
            dayOnly,
            c.startSection,
            isEnd: false,
          );
          final endTime = ScheduleTimeFormat.sectionClock(
            dayOnly,
            c.endSection,
            isEnd: true,
          );
          final isOngoing =
              !now.isBefore(startTime) && now.isBefore(endTime);
          return WidgetCourseOccurrence(
            course: c,
            startTime: startTime,
            endTime: endTime,
            startLabel: startSec.start,
            endLabel: endSec.end,
            isOngoing: isOngoing,
          );
        }(),
    ];
  }

  static List<ScheduledReminderItem> buildReminderQueue({
    required ScheduleResult schedule,
    required List<CourseBlockData> baseCourses,
    required List<CourseAdjustment> adjustments,
    required List<ExamEntry> exams,
    required DateTime semesterStart,
    required int totalWeeks,
    required ReminderSettings reminderSettings,
    List<LibraryLoanRecord> libraryLoans = const [],
    Agenda agenda = const Agenda(),
    required DateTime now,
    int horizonDays = 30,
  }) {
    final queue = <ScheduledReminderItem>[];
    final today = DateTime(now.year, now.month, now.day);

    if (reminderSettings.courseReminderEnabled) {
      final lead = Duration(minutes: reminderSettings.courseLeadMinutes);
      for (var d = 0; d < horizonDays; d++) {
        final date = DateTime(today.year, today.month, today.day + d);
        final occs = _occurrencesForDate(
          schedule: schedule,
          baseCourses: baseCourses,
          adjustments: adjustments,
          semesterStart: semesterStart,
          totalWeeks: totalWeeks,
          date: date,
          now: now,
        );
        for (final occ in occs) {
          final course = occ.course;
          if (reminderSettings.mutedCourseNames.contains(course.name)) {
            continue;
          }
          final trigger = occ.startTime.subtract(lead);
          if (!trigger.isAfter(now)) continue;
          final triggerUtc = ScheduleTimeFormat.beijingToUtc(trigger);
          final roomPart = course.classroom.isNotEmpty
              ? course.classroom
              : appL10n.remindRoomTbd;
          final id =
              'course_${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}_${course.startSection}_${course.name.hashCode}';
          queue.add(
            ScheduledReminderItem(
              id: id,
              kind: 'course',
              triggerAtEpochMs: triggerUtc.millisecondsSinceEpoch,
              title: appL10n.remindCourseTitle(course.name),
              body: appL10n.remindCourseBody(
                reminderSettings.courseLeadMinutes,
                occ.startLabel,
                occ.endLabel,
                roomPart,
              ),
              launchRoute: 'schedule_day',
            ),
          );
        }
      }
    }

    if (reminderSettings.examReminderEnabled) {
      final lead = Duration(minutes: reminderSettings.examLeadMinutes);
      final horizonEnd = today.add(Duration(days: horizonDays + 1));
      for (final exam in exams) {
        final start = exam.startDateTime;
        if (start == null || start.isAfter(horizonEnd)) continue;

        final roomPart = exam.roomAndSeatText;
        if (reminderSettings.examDayBeforeEvening) {
          final eve = DateTime(start.year, start.month, start.day - 1, 20, 0);
          if (eve.isAfter(now)) {
            queue.add(
              ScheduledReminderItem(
                id: 'exam_eve_${exam.id}',
                kind: 'exam',
                triggerAtEpochMs: ScheduleTimeFormat.beijingToUtc(eve)
                    .millisecondsSinceEpoch,
                title: appL10n.remindExamEveTitle(exam.courseName),
                body: appL10n.remindExamEveBody(exam.clockRangeText, roomPart),
                launchRoute: 'exams',
              ),
            );
          }
        }

        final preTrigger = start.subtract(lead);
        if (preTrigger.isAfter(now)) {
          queue.add(
            ScheduledReminderItem(
              id: 'exam_pre_${exam.id}',
              kind: 'exam',
              triggerAtEpochMs: ScheduleTimeFormat.beijingToUtc(preTrigger)
                  .millisecondsSinceEpoch,
              title: appL10n.remindExamSoonTitle(exam.courseName),
              body: appL10n.remindExamSoonBody(
                reminderSettings.examLeadMinutes,
                exam.clockRangeText,
                roomPart,
              ),
              launchRoute: 'exams',
            ),
          );
        }
      }
    }

    for (final loan in libraryLoans) {
      for (final offsetDays in const [3, 1]) {
        final triggerLocal = DateTime(
          loan.dueDate.year,
          loan.dueDate.month,
          loan.dueDate.day - offsetDays,
          9,
          0,
        );
        if (triggerLocal.isAfter(now) &&
            triggerLocal.isBefore(today.add(Duration(days: horizonDays + 5)))) {
          queue.add(
            ScheduledReminderItem(
              id: 'lib_due_${offsetDays}d_${loan.id}',
              kind: 'library',
              triggerAtEpochMs: ScheduleTimeFormat.beijingToUtc(triggerLocal)
                  .millisecondsSinceEpoch,
              title: offsetDays == 1
                  ? appL10n.remindLoanTomorrow(loan.title)
                  : appL10n.remindLoanThreeDays(loan.title),
              body: appL10n.remindLoanBody,
              launchRoute: 'library',
            ),
          );
        }
      }
    }

    queue.addAll(
      AgendaReminders.build(
        agenda,
        now: now,
        horizonDays: horizonDays,
        includesDeadlines: reminderSettings.deadlineReminderEnabled,
      ),
    );

    queue.sort((a, b) => a.triggerAtEpochMs.compareTo(b.triggerAtEpochMs));
    if (queue.length > maxQueuedReminders) {
      return queue.sublist(0, maxQueuedReminders);
    }
    return queue;
  }

  /// Coalesces base + per-week adjusted courses so native widgets handle cancel/move/add natively.
  static List<Map<String, dynamic>> buildResolvedWidgetCourses({
    required List<CourseBlockData> baseCourses,
    required List<CourseAdjustment> adjustments,
    required int totalWeeks,
    required AppSettings settings,
    required Set<String> coursesWithPendingTodos,
  }) {
    final buckets = <String, _CoalescedCourse>{};
    for (var week = 1; week <= totalWeeks; week++) {
      final resolved = CourseAdjustmentResolver.resolveForWeek(
        baseCourses: baseCourses,
        adjustments: adjustments,
        week: week,
      );
      for (final c in resolved) {
        final key =
            '${c.name}|${c.weekday}|${c.startSection}|${c.endSection}|${c.classroom}|${c.teacher}';
        final bucket = buckets.putIfAbsent(
          key,
          () => _CoalescedCourse(sample: c),
        );
        bucket.weeks.add(week);
      }
    }

    return [
      for (final entry in buckets.values)
        () {
          final c = entry.sample;
          final lightBg = CourseColorSets.colorForCourse(
            c.name,
            setId: settings.colorSetId,
            overrideHex: settings.courseColorOverrides[c.name],
            brightness: Brightness.light,
          );
          final lightFg = CourseColorSets.foregroundFor(lightBg);
          final darkBg = CourseColorSets.colorForCourse(
            c.name,
            setId: settings.colorSetId,
            overrideHex: settings.courseColorOverrides[c.name],
            brightness: Brightness.dark,
          );
          final darkFg = CourseColorSets.foregroundFor(darkBg);
          return <String, dynamic>{
            'id': c.id,
            'name': c.name,
            'classroom': c.classroom,
            'teacher': c.teacher,
            'weekday': c.weekday,
            'startSection': c.startSection,
            'endSection': c.endSection,
            'weeks': entry.weeks.toList()..sort(),
            'lightColorArgb': lightBg.toARGB32(),
            'lightFgArgb': lightFg.toARGB32(),
            'darkColorArgb': darkBg.toARGB32(),
            'darkFgArgb': darkFg.toARGB32(),
            'hasPendingTodo': coursesWithPendingTodos.contains(c.name.trim()),
          };
        }(),
    ];
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Earliest start first; exams without a scheduled time go last.
  static int _compareByStart(ExamEntry a, ExamEntry b) {
    final da = a.startDateTime;
    final db = b.startDateTime;
    if (da == null && db == null) return 0;
    if (da == null) return 1;
    if (db == null) return -1;
    return da.compareTo(db);
  }

  static Map<String, dynamic> buildSnapshotPayload({
    required ScheduleResult schedule,
    required List<CourseBlockData> baseCourses,
    required List<CourseAdjustment> adjustments,
    required List<ExamEntry> exams,
    required AppSettings settings,
    required ReminderSettings reminderSettings,
    required Set<String> coursesWithPendingTodos,
    List<LibraryLoanRecord> libraryLoans = const [],
    Agenda agenda = const Agenda(),
    DateTime? now,
  }) {
    final clock = now ?? ScheduleTimeFormat.nowBeijing();
    final effectiveStart = ScheduleResult.snapToMonday(
      schedule.effectiveSemesterStart(overrideStart: settings.semesterStartDate),
    );
    final totalWeeks = settings.totalWeeks;
    final palette = CourseColorSets.byId(settings.colorSetId);

    final coursesJson = buildResolvedWidgetCourses(
      baseCourses: baseCourses,
      adjustments: adjustments,
      totalWeeks: totalWeeks,
      settings: settings,
      coursesWithPendingTodos: coursesWithPendingTodos,
    );

    // Sorted so the widget's "nearest exam" is really the next one to start,
    // while keeping today's finished exams so the 4x2 widget can still count
    // and display today's full course + exam agenda.
    final today = DateTime(clock.year, clock.month, clock.day);
    final upcomingExams = exams.where((e) {
      if (!e.isFinishedAt(clock)) return true;
      final dt = e.startDateTime;
      return dt != null && _isSameDay(dt, today);
    }).toList()
      ..sort(_compareByStart);
    final examsJson = [
      for (final e in upcomingExams)
        <String, dynamic>{
          'id': e.id,
          'courseName': e.courseName,
          'startIso': e.startDateTime == null
              ? ''
              : ScheduleTimeFormat.formatBeijingIso(e.startDateTime!),
          'endIso': e.endDateTime == null
              ? ''
              : ScheduleTimeFormat.formatBeijingIso(e.endDateTime!),
          if (e.startDateTime != null)
            'startEpochMs':
                ScheduleTimeFormat.beijingToUtc(e.startDateTime!)
                    .millisecondsSinceEpoch,
          if (e.endDateTime != null)
            'endEpochMs':
                ScheduleTimeFormat.beijingToUtc(e.endDateTime!)
                    .millisecondsSinceEpoch,
          'room': e.room,
          'seat': e.seat,
          'timeText': e.clockRangeText,
        },
    ];

    final reminders = buildReminderQueue(
      schedule: schedule,
      baseCourses: baseCourses,
      adjustments: adjustments,
      exams: exams,
      semesterStart: effectiveStart,
      totalWeeks: totalWeeks,
      reminderSettings: reminderSettings,
      libraryLoans: libraryLoans,
      agenda: agenda,
      now: clock,
    );

    final startIso = ScheduleTimeFormat.formatBeijingDateIso(effectiveStart);

    return {
      'schemaVersion': snapshotSchemaVersion,
      'generatedAtEpochMs': DateTime.now().toUtc().millisecondsSinceEpoch,
      'semester': schedule.semester,
      'semesterStartIso': startIso,
      'totalWeeks': totalWeeks,
      'themeMode': settings.themeMode.name,
      'appLanguage': settings.language.id,
      'seedColorArgb': palette.seedColor.toARGB32(),
      'followTheme': reminderSettings.widgetFollowTheme,
      'courses': coursesJson,
      'exams': examsJson,
      'reminders': reminders.map((r) => r.toJson()).toList(),
    };
  }
}

class _CoalescedCourse {
  _CoalescedCourse({required this.sample});

  final CourseBlockData sample;
  final Set<int> weeks = {};
}
