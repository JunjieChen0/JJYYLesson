import '../data/schedule_time_format.dart';
import '../models/course_adjustment.dart';
import '../models/course_block_data.dart';
import '../models/exam_entry.dart';

import '../l10n/l10n.dart';

/// Generates RFC 5545 `.ics` calendar exports in `Asia/Shanghai`.
class CalendarExportService {
  const CalendarExportService._();

  static String generateIcs({
    required List<CourseBlockData> baseCourses,
    required List<CourseAdjustment> adjustments,
    required DateTime semesterStartDate,
    List<ExamEntry> exams = const [],
    int totalWeeks = 20,
    String calendarName = 'JJYY课表',
  }) {
    final monday = DateTime(
      semesterStartDate.year,
      semesterStartDate.month,
      semesterStartDate.day - (semesterStartDate.weekday - DateTime.monday),
    );

    final buf = StringBuffer();
    buf.writeln('BEGIN:VCALENDAR');
    buf.writeln('VERSION:2.0');
    buf.writeln('PRODID:-//JJYYLesson//JJYYSchedule//CN');
    buf.writeln('CALSCALE:GREGORIAN');
    buf.writeln('X-WR-CALNAME:${_escape(calendarName)}');
    buf.writeln('X-WR-TIMEZONE:Asia/Shanghai');
    buf.writeln('BEGIN:VTIMEZONE');
    buf.writeln('TZID:Asia/Shanghai');
    buf.writeln('BEGIN:STANDARD');
    buf.writeln('DTSTART:19700101T000000');
    buf.writeln('TZOFFSETFROM:+0800');
    buf.writeln('TZOFFSETTO:+0800');
    buf.writeln('TZNAME:CST');
    buf.writeln('END:STANDARD');
    buf.writeln('END:VTIMEZONE');

    final stamp = _formatUtc(DateTime.now().toUtc());

    for (var week = 1; week <= totalWeeks; week++) {
      final weekCourses = CourseAdjustmentResolver.resolveForWeek(
        baseCourses: baseCourses,
        adjustments: adjustments,
        week: week,
      );
      for (final course in weekCourses) {
        final date = DateTime(
          monday.year,
          monday.month,
          monday.day + (week - 1) * 7 + (course.weekday - 1),
        );
        final startHm = ScheduleTimeFormat.parseHm(
          ScheduleTimeFormat.sectionAt(course.startSection).start,
        );
        final endHm = ScheduleTimeFormat.parseHm(
          ScheduleTimeFormat.sectionAt(course.endSection).end,
        );
        final startDt = DateTime(
          date.year,
          date.month,
          date.day,
          startHm.$1,
          startHm.$2,
        );
        final endDt = DateTime(
          date.year,
          date.month,
          date.day,
          endHm.$1,
          endHm.$2,
        );

        final uid =
            'jjyy-${course.id.hashCode}-w$week-d${course.weekday}-s${course.startSection}@jjyylesson';
        final descParts = <String>[
          appL10n.icsWeekSection(
            week,
            ScheduleTimeFormat.formatSectionSummary(
              course.startSection,
              course.endSection,
            ),
          ),
          if (course.teacher.isNotEmpty) appL10n.icsTeacher(course.teacher),
          if (course.courseCode.isNotEmpty)
            appL10n.icsCourseCode(course.courseCode),
          if (course.note != null && course.note!.isNotEmpty) course.note!,
        ];

        buf.writeln('BEGIN:VEVENT');
        buf.writeln('UID:$uid');
        buf.writeln('DTSTAMP:$stamp');
        buf.writeln('DTSTART;TZID=Asia/Shanghai:${_formatLocal(startDt)}');
        buf.writeln('DTEND;TZID=Asia/Shanghai:${_formatLocal(endDt)}');
        buf.writeln('SUMMARY:${_escape(course.name)}');
        if (course.classroom.isNotEmpty) {
          buf.writeln('LOCATION:${_escape(course.classroom)}');
        }
        buf.writeln('DESCRIPTION:${_escape(descParts.join('\\n'))}');
        buf.writeln('END:VEVENT');
      }
    }

    for (final exam in exams) {
      final startDt = exam.startDateTime;
      if (startDt == null) continue;
      final endDt = exam.endDateTime ?? startDt.add(const Duration(hours: 2));
      final location = [
        if (exam.room.isNotEmpty) exam.room,
        if (exam.seat.isNotEmpty) appL10n.icsSeatShort(exam.seat),
      ].join(' ');
      final descParts = <String>[
        exam.examType,
        if (exam.campus.isNotEmpty) appL10n.icsCampus(exam.campus),
        if (exam.seat.isNotEmpty) appL10n.icsSeat(exam.seat),
        if (exam.note.isNotEmpty) exam.note,
      ];

      buf.writeln('BEGIN:VEVENT');
      buf.writeln('UID:jjyy-exam-${exam.id.hashCode}@jjyylesson');
      buf.writeln('DTSTAMP:$stamp');
      buf.writeln('DTSTART;TZID=Asia/Shanghai:${_formatLocal(startDt)}');
      buf.writeln('DTEND;TZID=Asia/Shanghai:${_formatLocal(endDt)}');
      buf.writeln(
        'SUMMARY:${_escape(appL10n.icsExamSummary(exam.courseName))}',
      );
      if (location.isNotEmpty) {
        buf.writeln('LOCATION:${_escape(location)}');
      }
      buf.writeln('DESCRIPTION:${_escape(descParts.join('\\n'))}');
      buf.writeln('END:VEVENT');
    }

    buf.writeln('END:VCALENDAR');
    return buf.toString();
  }

  static String _formatLocal(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$y$m${d}T$h${min}00';
  }

  static String _formatUtc(DateTime dt) => '${_formatLocal(dt)}Z';

  static String _escape(String raw) => raw
      .replaceAll('\\', '\\\\')
      .replaceAll(',', '\\,')
      .replaceAll(';', '\\;')
      .replaceAll('\n', '\\n');
}
