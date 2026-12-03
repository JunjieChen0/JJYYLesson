import 'course_block_data.dart';

enum PublicScheduleQueryMode {
  teacher('按教师查课表', '输入教师姓名，如：张伟'),
  course('按课程查开课', '输入课程名称，如：操作系统');

  const PublicScheduleQueryMode(this.label, this.hint);

  final String label;
  final String hint;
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
