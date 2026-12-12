import '../l10n/l10n.dart';
import 'course_block_data.dart';

enum PublicScheduleQueryMode {
  teacher,
  course;

  String get label => switch (this) {
        PublicScheduleQueryMode.teacher => appL10n.teacherQModeTeacher,
        PublicScheduleQueryMode.course => appL10n.teacherQModeCourse,
      };

  String get hint => switch (this) {
        PublicScheduleQueryMode.teacher => appL10n.teacherQHintTeacher,
        PublicScheduleQueryMode.course => appL10n.teacherQHintCourse,
      };
}

/// Aggregated result from QiangZhi public timetable lookup (`kbxx_teacher` / `kbxx_kc`).
class PublicScheduleQueryResult {
  const PublicScheduleQueryResult({
    required this.mode,
    required this.keyword,
    required this.semester,
    required this.courses,
  });

  final PublicScheduleQueryMode mode;
  final String keyword;
  final String semester;
  final List<CourseBlockData> courses;
}
