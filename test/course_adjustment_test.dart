import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/models/course_adjustment.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/week_spec.dart';

void main() {
  test('CourseAdjustmentResolver applies cancel, move, and add per week', () {
    final base = [
      CourseBlockData(
        id: 'c1',
        name: '高等数学',
        weekday: 1,
        startSection: 1,
        endSection: 2,
        weekSpec: WeekSpec.parse('1-16(周)'),
      ),
    ];

    final adjustments = [
      const CourseAdjustment(
        id: 'a1',
        courseId: 'c1',
        courseName: '高等数学',
        kind: CourseAdjustmentKind.cancel,
        fromWeek: 3,
      ),
      const CourseAdjustment(
        id: 'a2',
        courseId: 'c1',
        courseName: '高等数学',
        kind: CourseAdjustmentKind.move,
        fromWeek: 5,
        toWeek: 6,
        newWeekday: 6,
        newStartSection: 3,
        newEndSection: 4,
        newClassroom: '逸夫楼 105',
      ),
      const CourseAdjustment(
        id: 'a3',
        courseId: 'c1',
        courseName: '高数习题补课',
        kind: CourseAdjustmentKind.add,
        fromWeek: 4,
        newWeekday: 7,
        newStartSection: 11,
        newEndSection: 12,
      ),
    ];

    expect(
      CourseAdjustmentResolver.resolveForWeek(
        baseCourses: base,
        adjustments: adjustments,
        week: 3,
      ),
      isEmpty,
    );

    final week4 = CourseAdjustmentResolver.resolveForWeek(
      baseCourses: base,
      adjustments: adjustments,
      week: 4,
    );
    expect(week4, hasLength(2));
    expect(week4.any((c) => c.name == '高数习题补课' && c.weekday == 7), isTrue);

    expect(
      CourseAdjustmentResolver.resolveForWeek(
        baseCourses: base,
        adjustments: adjustments,
        week: 5,
      ),
      isEmpty,
    );

    final week6 = CourseAdjustmentResolver.resolveForWeek(
      baseCourses: base,
      adjustments: adjustments,
      week: 6,
    );
    expect(week6, hasLength(2));
    expect(
      week6.any((c) => c.weekday == 6 && c.classroom == '逸夫楼 105'),
      isTrue,
    );
  });
}
