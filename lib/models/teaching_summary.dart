import 'course_block_data.dart';

/// What a list of arrangements adds up to.
class TeachingSummary {
  TeachingSummary._({
    required this.courses,
    required this.teachers,
    required this.sections,
    required this.busiestWeekday,
  });

  factory TeachingSummary.of(Iterable<CourseBlockData> blocks) {
    // Classes taught together are listed once for each class.
    final lessons = {
      for (final block in blocks)
        '${block.teacher}|${block.slotKey}|${block.endSection}': block,
    }.values;
    final courses = <String, int>{};
    final weekdays = <int, int>{};
    for (final lesson in lessons) {
      final sections = lesson.span * lesson.weekSpec.weeks.length;
      final name = lesson.name.trim();
      courses[name] = (courses[name] ?? 0) + sections;
      weekdays[lesson.weekday] = (weekdays[lesson.weekday] ?? 0) + sections;
    }
    final busiest = weekdays.entries.fold<MapEntry<int, int>?>(
      null,
      (best, day) => best == null || day.value > best.value ? day : best,
    );
    return TeachingSummary._(
      courses: [
        for (final MapEntry(:key, :value) in courses.entries)
          (name: key, sections: value),
      ]..sort((a, b) => b.sections.compareTo(a.sections)),
      teachers: {
        for (final lesson in lessons)
          if (lesson.teacher.trim().isNotEmpty) lesson.teacher.trim(),
      }.length,
      sections: courses.values.fold(0, (sum, count) => sum + count),
      busiestWeekday: (busiest?.value ?? 0) > 0 ? busiest!.key : null,
    );
  }

  /// With the sections of the whole term, the most first.
  final List<({String name, int sections})> courses;
  final int teachers;
  final int sections;
  final int? busiestWeekday;
}
