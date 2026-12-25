import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/models/sync_diff_models.dart';
import 'package:njust_schedule/widgets/sync_diff_sheet.dart';

SyncDiffSnapshot _snapshot(String id, {String source = 'manual'}) =>
    SyncDiffSnapshot(
      id: id,
      detectedAt: DateTime(2026, 12, 4, 8, 30),
      semester: '2026-2027-1',
      source: source,
      scheduleChanges: [
        for (final kind in ScheduleChangeKind.values)
          ScheduleChangeItem(
            kind: kind,
            courseName: '$id-${kind.name}',
            weekday: 1,
            startSection: 2,
            span: 2,
            room: '四工A101',
            oldRoom: '二工B202',
          ),
      ],
      newScores: const [
        ScoreEntry(
          id: 's1',
          semester: '2026-2027-1',
          courseName: '高等数学',
          scoreText: '95',
          credit: 4,
        ),
      ],
      newExams: [
        ExamEntry(
          id: 'e1',
          courseName: '大学物理',
          startDateTime: DateTime(2027, 1, 8, 9),
          endDateTime: DateTime(2027, 1, 8, 11),
          room: '四工C303',
        ),
      ],
    );

void main() {
  Future<void> open(
    WidgetTester tester, {
    required List<SyncDiffSnapshot> history,
    SyncDiffSnapshot? latest,
    Future<void> Function()? onClear,
  }) async {
    tester.view
      ..physicalSize = const Size(800, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => SyncDiffSheet.show(
              context,
              history: history,
              initialSnapshot: latest,
              onClearHistory: onClear,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows every kind of change, new scores and exams',
      (tester) async {
    final latest = _snapshot('new', source: 'background');
    await open(tester, history: [latest, _snapshot('old')], latest: latest);

    expect(find.text('检测到教务更新'), findsOneWidget);
    for (final id in ['new', 'old']) {
      for (final kind in ScheduleChangeKind.values) {
        // The latest one is also part of the history, but listed only once.
        expect(find.text('$id-${kind.name}'), findsOneWidget);
      }
    }
    expect(find.textContaining('二工B202'), findsWidgets);
    expect(find.text('95 (4.0学分)'), findsNWidgets(2));
    expect(find.textContaining('大学物理'), findsNWidgets(2));
    expect(find.text('后台自动同步 · 12-04 08:30'), findsOneWidget);
    expect(find.text('手动同步 · 12-04 08:30'), findsOneWidget);
    expect(find.text('清空'), findsNothing);
  });

  testWidgets('clearing the history closes the sheet', (tester) async {
    var cleared = 0;
    await open(
      tester,
      history: [_snapshot('old')],
      onClear: () async => cleared++,
    );
    await tester.tap(find.text('清空'));
    await tester.pumpAndSettle();
    expect(cleared, 1);
    expect(find.byType(SyncDiffSheet), findsNothing);
  });

  testWidgets('explains an empty history', (tester) async {
    await open(tester, history: const [], onClear: () async {});
    expect(find.text('暂无课表或成绩变动记录'), findsOneWidget);
    expect(find.text('清空'), findsNothing);
  });
}
