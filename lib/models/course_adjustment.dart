import '../data/schedule_time_format.dart';
import 'course_block_data.dart';
import 'week_spec.dart';
import '../l10n/l10n.dart';

enum CourseAdjustmentKind {
  cancel('cancel'),
  move('move'),
  add('add');

  const CourseAdjustmentKind(this.id);

  final String id;

  String get label => switch (this) {
        CourseAdjustmentKind.cancel => appL10n.adjustCancel,
        CourseAdjustmentKind.move => appL10n.adjustMove,
        CourseAdjustmentKind.add => appL10n.adjustAdd,
      };

  static CourseAdjustmentKind fromId(String? id) {
    for (final value in values) {
      if (value.id == id) return value;
    }
    return CourseAdjustmentKind.cancel;
  }
}

/// Represents a user-defined per-week schedule override (cancel, move, or add).
class CourseAdjustment {
  const CourseAdjustment({
    required this.id,
    required this.courseId,
    required this.courseName,
    required this.kind,
    required this.fromWeek,
    this.toWeek,
    this.newWeekday,
    this.newStartSection,
    this.newEndSection,
    this.newClassroom,
    this.reason = '',
  });

  final String id;
  final String courseId;
  final String courseName;
  final CourseAdjustmentKind kind;
  final int fromWeek;
  final int? toWeek;
  final int? newWeekday;
  final int? newStartSection;
  final int? newEndSection;
  final String? newClassroom;
  final String reason;

  Map<String, dynamic> toJson() => {
        'id': id,
        'courseId': courseId,
        'courseName': courseName,
        'kind': kind.id,
        'fromWeek': fromWeek,
        'toWeek': toWeek,
        'newWeekday': newWeekday,
        'newStartSection': newStartSection,
        'newEndSection': newEndSection,
        'newClassroom': newClassroom,
        'reason': reason,
      };

  factory CourseAdjustment.fromJson(Map<String, dynamic> json) {
    return CourseAdjustment(
      id: (json['id'] as String?) ?? '',
      courseId: (json['courseId'] as String?) ?? '',
      courseName: (json['courseName'] as String?) ?? '',
      kind: CourseAdjustmentKind.fromId(json['kind'] as String?),
      fromWeek: ((json['fromWeek'] as num?) ?? 1).toInt(),
      toWeek: (json['toWeek'] as num?)?.toInt(),
      newWeekday: (json['newWeekday'] as num?)?.toInt(),
      newStartSection: (json['newStartSection'] as num?)?.toInt(),
      newEndSection: (json['newEndSection'] as num?)?.toInt(),
      newClassroom: json['newClassroom'] as String?,
      reason: (json['reason'] as String?) ?? '',
    );
  }
}

/// Applies [CourseAdjustment] rules onto base courses for a given teaching week.
class CourseAdjustmentResolver {
  const CourseAdjustmentResolver._();

  static List<CourseBlockData> resolveForWeek({
    required List<CourseBlockData> baseCourses,
    required List<CourseAdjustment> adjustments,
    required int week,
    bool includeInactive = false,
  }) {
    final cancelledIds = <String>{};
    final movedTargets = <CourseBlockData>[];
    final addedBlocks = <CourseBlockData>[];
    final byId = {for (final c in baseCourses) c.id: c};

    for (final adj in adjustments) {
      switch (adj.kind) {
        case CourseAdjustmentKind.cancel:
          if (adj.fromWeek == week) {
            cancelledIds.add(adj.courseId);
          }
        case CourseAdjustmentKind.move:
          if (adj.fromWeek == week) {
            cancelledIds.add(adj.courseId);
          }
          final targetWeek = adj.toWeek ?? adj.fromWeek;
          if (targetWeek == week) {
            final origin = byId[adj.courseId];
            if (origin != null) {
              movedTargets.add(
                origin.copyWith(
                  id: '${origin.id}#move_${adj.id}',
                  weekday: adj.newWeekday ?? origin.weekday,
                  startSection: adj.newStartSection ?? origin.startSection,
                  endSection: adj.newEndSection ?? origin.endSection,
                  classroom: (adj.newClassroom != null &&
                          adj.newClassroom!.trim().isNotEmpty)
                      ? adj.newClassroom!.trim()
                      : origin.classroom,
                  weekSpec: WeekSpec.fromWeeks([week]),
                  note: adj.reason.isNotEmpty
                      ? '调课: ${adj.reason}'
                      : '第${adj.fromWeek}周调至第$targetWeek周',
                ),
              );
            }
          }
        case CourseAdjustmentKind.add:
          final targetWeek = adj.toWeek ?? adj.fromWeek;
          if (targetWeek == week) {
            final origin = byId[adj.courseId];
            addedBlocks.add(
              CourseBlockData(
                id: 'add_${adj.id}',
                name: adj.courseName.isNotEmpty
                    ? adj.courseName
                    : (origin?.name ?? '补课'),
                courseCode: origin?.courseCode ?? '',
                teacher: origin?.teacher ?? '',
                classroom: adj.newClassroom ?? origin?.classroom ?? '',
                weekday: (adj.newWeekday ?? origin?.weekday ?? 1).clamp(1, 7),
                startSection:
                    (adj.newStartSection ?? origin?.startSection ?? 1)
                        .clamp(1, ScheduleTimeFormat.maxSection),
                endSection: (adj.newEndSection ?? origin?.endSection ?? 2)
                    .clamp(1, ScheduleTimeFormat.maxSection),
                weekSpec: WeekSpec.fromWeeks([week]),
                credits: origin?.credits,
                category: origin?.category,
                note: adj.reason.isNotEmpty ? '补课: ${adj.reason}' : '临时补课',
                isCustom: true,
              ),
            );
          }
      }
    }

    final result = <CourseBlockData>[];
    for (final course in baseCourses) {
      if (cancelledIds.contains(course.id)) continue;
      if (includeInactive || course.isActiveInWeek(week)) {
        result.add(course);
      }
    }
    result.addAll(movedTargets);
    result.addAll(addedBlocks);
    return result;
  }
}
