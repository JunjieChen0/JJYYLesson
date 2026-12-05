import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/models/reminder_settings.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/services/widget_schedule_evaluator.dart';

void main() {
  test('widget snapshot lists upcoming exams in start-time order', () {
    final now = DateTime(2026, 6, 10, 20, 0);
    final payload = WidgetScheduleEvaluator.buildSnapshotPayload(
      schedule: const ScheduleResult(semester: '2025-2026-2', courses: []),
      baseCourses: const [],
      adjustments: const [],
      exams: [
        ExamEntry(
          id: 'later',
          courseName: '大学物理',
          startDateTime: DateTime(2026, 6, 15, 14, 0),
          endDateTime: DateTime(2026, 6, 15, 16, 0),
        ),
        const ExamEntry(
          id: 'unscheduled',
          courseName: '待定考试',
          startDateTime: null,
          endDateTime: null,
        ),
        ExamEntry(
          id: 'tomorrow',
          courseName: '高等数学',
          startDateTime: DateTime(2026, 6, 11, 9, 0),
          endDateTime: DateTime(2026, 6, 11, 11, 0),
        ),
        ExamEntry(
          id: 'finished',
          courseName: '线性代数',
          startDateTime: DateTime(2026, 6, 9, 9, 0),
          endDateTime: DateTime(2026, 6, 9, 11, 0),
        ),
      ],
      settings: const AppSettings(),
      reminderSettings: const ReminderSettings(),
      coursesWithPendingTodos: const {},
      now: now,
    );

    final ids = [
      for (final e in payload['exams'] as List) (e as Map)['id'],
    ];
    expect(ids, ['tomorrow', 'later', 'unscheduled']);
  });

  test('widget snapshot preserves finished exams from today while pruning earlier days', () {
    final now = DateTime(2026, 6, 10, 20, 0);
    final payload = WidgetScheduleEvaluator.buildSnapshotPayload(
      schedule: const ScheduleResult(semester: '2025-2026-2', courses: []),
      baseCourses: const [],
      adjustments: const [],
      exams: [
        ExamEntry(
          id: 'yesterday_finished',
          courseName: '线性代数',
          startDateTime: DateTime(2026, 6, 9, 9, 0),
          endDateTime: DateTime(2026, 6, 9, 11, 0),
        ),
        ExamEntry(
          id: 'today_finished',
          courseName: '高等数学',
          startDateTime: DateTime(2026, 6, 10, 9, 0),
          endDateTime: DateTime(2026, 6, 10, 11, 0),
        ),
        ExamEntry(
          id: 'tomorrow',
          courseName: '大学物理',
          startDateTime: DateTime(2026, 6, 11, 9, 0),
          endDateTime: DateTime(2026, 6, 11, 11, 0),
        ),
      ],
      settings: const AppSettings(),
      reminderSettings: const ReminderSettings(),
      coursesWithPendingTodos: const {},
      now: now,
    );

    final ids = [
      for (final e in payload['exams'] as List) (e as Map)['id'],
    ];
    expect(ids, ['today_finished', 'tomorrow']);
  });
}
