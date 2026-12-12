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

/// One entry of JWC's teacher list (`select#jg0101id` on `kbxx_teacher`).
class TeacherRef {
  const TeacherRef({required this.id, required this.name});

  /// `jg0101id`: the only teacher filter the server honours.
  final String id;
  final String name;
}

/// School-wide teacher list plus the term the query form preselects.
class TeacherDirectory {
  const TeacherDirectory({required this.teachers, required this.semester});

  final List<TeacherRef> teachers;
  final String semester;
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
