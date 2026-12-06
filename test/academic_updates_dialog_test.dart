import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/models/sync_diff_models.dart';
import 'package:njust_schedule/widgets/academic_updates_dialog.dart';

SyncDiffSnapshot _diff({int scores = 1, int exams = 1}) => SyncDiffSnapshot(
      id: 'd1',
      detectedAt: DateTime(2026, 12, 4, 8),
      semester: '2025-2026-1',
      newScores: [
        for (var i = 0; i < scores; i++)
          ScoreEntry(
            id: 's$i',
            semester: '2025-2026-1',
            courseName: '课程$i',
            scoreText: '${80 + i}',
            credit: 2,
          ),
      ],
      newExams: [
        for (var i = 0; i < exams; i++)
          ExamEntry(
            id: 'e$i',
            courseName: '考试$i',
            startDateTime: DateTime(2026, 12, 20, 9),
            endDateTime: DateTime(2026, 12, 20, 11),
            room: '四工 10$i',
          ),
      ],
    );

Future<AcademicUpdatesAction?> _open(
  WidgetTester tester,
  SyncDiffSnapshot diff, {
  required String tap,
}) async {
  AcademicUpdatesAction? result;
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            result = await AcademicUpdatesDialog.show(context, diff);
          },
          child: const Text('open'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(tap));
  await tester.pumpAndSettle();
  return result;
}

void main() {
  testWidgets('lists new scores and exams and returns the chosen action',
      (tester) async {
    AcademicUpdatesAction? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await AcademicUpdatesDialog.show(context, _diff());
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('新成绩 1 门'), findsOneWidget);
    expect(find.text('课程0'), findsOneWidget);
    expect(find.text('80'), findsOneWidget);
    expect(find.text('新考试 1 场'), findsOneWidget);
    expect(find.text('考试0'), findsOneWidget);
    expect(find.textContaining('12月20日 09:00'), findsOneWidget);
    expect(find.textContaining('四工 100'), findsOneWidget);

    await tester.tap(find.text('查看考试'));
    await tester.pumpAndSettle();
    expect(result, AcademicUpdatesAction.viewExams);
  });

  testWidgets('dismiss returns dismiss', (tester) async {
    expect(
      await _open(tester, _diff(), tap: '知道了'),
      AcademicUpdatesAction.dismiss,
    );
  });

  testWidgets('only shows the button for the kind that changed',
      (tester) async {
    expect(
      await _open(tester, _diff(exams: 0), tap: '查看成绩'),
      AcademicUpdatesAction.viewScores,
    );
    expect(find.text('查看考试'), findsNothing);
  });

  testWidgets('long lists are truncated with a count', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => AcademicUpdatesDialog.show(
              context,
              _diff(scores: 8, exams: 0),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('课程4'), findsOneWidget);
    expect(find.text('课程5'), findsNothing);
    expect(find.text('还有 3 门'), findsOneWidget);
  });
}
