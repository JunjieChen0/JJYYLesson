import '../data/schedule_time_format.dart';
import 'week_spec.dart';

/// Represents a single scheduled course block on the weekly timetable.
class CourseBlockData {
  const CourseBlockData({
    required this.id,
    required this.name,
    required this.weekday,
    required this.startSection,
    required this.endSection,
    required this.weekSpec,
    this.courseCode = '',
    this.teacher = '',
    this.classroom = '',
    this.credits,
    this.category,
    this.groupName,
    this.note,
    this.isCustom = false,
  });

  final String id;
  final String name;
  final String courseCode;
  final String teacher;
  final String classroom;

  /// 1 = Monday .. 7 = Sunday.
  final int weekday;

  /// 1..14 inclusive, where 14 = 中午.
  final int startSection;

  /// 1..14 inclusive, where 14 = 中午.
  final int endSection;

  final WeekSpec weekSpec;
  final double? credits;
  final String? category;
  final String? groupName;
  final String? note;
  final bool isCustom;

  int get span =>
      (endSection - startSection + 1).clamp(1, ScheduleTimeFormat.maxSection);

  bool isActiveInWeek(int week) => weekSpec.containsWeek(week);

  /// Tells this course apart from the others in its slot of the week. Stays
  /// the same across syncs, unlike [id]. One course may be there twice, with
  /// other weeks or in another room.
  String get slotKey => '$weekday-$startSection-${name.trim()}'
      '-${weekSpec.formatCompact()}-$classroom';

  /// Which of [courses] was last chosen to be shown on top. More than one can
  /// have been, in weeks when the others were not there.
  static CourseBlockData? pinnedAmong(
    Iterable<CourseBlockData> courses,
    Set<String> pinned,
  ) {
    for (final key in pinned.toList().reversed) {
      for (final course in courses) {
        if (course.slotKey == key) return course;
      }
    }
    return null;
  }

  bool get isSports => '$name${category ?? ''}'.contains('体育');

  bool overlapsWith(CourseBlockData other) {
    if (weekday != other.weekday) return false;
    return startSection <= other.endSection && endSection >= other.startSection;
  }

  CourseBlockData copyWith({
    String? id,
    String? name,
    String? courseCode,
    String? teacher,
    String? classroom,
    int? weekday,
    int? startSection,
    int? endSection,
    WeekSpec? weekSpec,
    double? credits,
    String? category,
    String? groupName,
    String? note,
    bool? isCustom,
  }) {
    return CourseBlockData(
      id: id ?? this.id,
      name: name ?? this.name,
      courseCode: courseCode ?? this.courseCode,
      teacher: teacher ?? this.teacher,
      classroom: classroom ?? this.classroom,
      weekday: weekday ?? this.weekday,
      startSection: startSection ?? this.startSection,
      endSection: endSection ?? this.endSection,
      weekSpec: weekSpec ?? this.weekSpec,
      credits: credits ?? this.credits,
      category: category ?? this.category,
      groupName: groupName ?? this.groupName,
      note: note ?? this.note,
      isCustom: isCustom ?? this.isCustom,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'courseCode': courseCode,
        'teacher': teacher,
        'classroom': classroom,
        'weekday': weekday,
        'startSection': startSection,
        'endSection': endSection,
        'weekSpec': weekSpec.toJson(),
        'credits': credits,
        'category': category,
        'groupName': groupName,
        'note': note,
        'isCustom': isCustom,
      };

  factory CourseBlockData.fromJson(Map<String, dynamic> json) {
    return CourseBlockData(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      courseCode: (json['courseCode'] as String?) ?? '',
      teacher: (json['teacher'] as String?) ?? '',
      classroom: (json['classroom'] as String?) ?? '',
      weekday: ((json['weekday'] as num?) ?? 1).toInt().clamp(1, 7),
      startSection: ((json['startSection'] as num?) ?? 1)
          .toInt()
          .clamp(1, ScheduleTimeFormat.maxSection),
      endSection: ((json['endSection'] as num?) ?? 2)
          .toInt()
          .clamp(1, ScheduleTimeFormat.maxSection),
      weekSpec: json['weekSpec'] is Map<String, dynamic>
          ? WeekSpec.fromJson(json['weekSpec'] as Map<String, dynamic>)
          : WeekSpec.parse((json['weekText'] as String?) ?? ''),
      credits: (json['credits'] as num?)?.toDouble(),
      category: json['category'] as String?,
      groupName: json['groupName'] as String?,
      note: json['note'] as String?,
      isCustom: (json['isCustom'] as bool?) ?? false,
    );
  }
}
