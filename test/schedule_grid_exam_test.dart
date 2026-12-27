import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/widgets/schedule_grid.dart';

const _name = '马克思主义基本原理概论';
const _room = '第四教学楼B201';

void main() {
  Future<void> showExam(
    WidgetTester tester,
    String start,
    String end, {
    double textScale = 1,
    bool liquidGlass = false,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 900);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(390, 900),
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(
            body: ScheduleGrid(
              courses: const [],
              exams: [
                ExamEntry(
                  id: 'e',
                  courseName: _name,
                  startDateTime: DateTime.parse('2026-12-07 $start:00'),
                  endDateTime: DateTime.parse('2026-12-07 $end:00'),
                  room: _room,
                  seat: '23',
                ),
              ],
              selectedWeek: 1,
              semesterStartDate: DateTime(2026, 12, 7),
              slotHeight: AppSettings.defaultRowHeightMode.slotHeight,
              showWeekend: true,
              showNonCurrentWeek: false,
              showEndTime: true,
              colorSetId: 'default',
              colorOverrides: const {},
              liquidGlass: liquidGlass,
              onTapCourses: (_) {},
              onTapExam: (_) {},
            ),
          ),
        ),
      ),
    );
  }

  final cardFinder = find.ancestor(
    of: find.textContaining(_name),
    matching: find.byType(InkWell),
  );

  // The time axis shows the same hours, so look inside the card only.
  Rect line(WidgetTester tester, String text) => tester.getRect(
        find.descendant(of: cardFinder, matching: find.textContaining(text)),
      );

  // Exams that touch a single class period, by day and in the evening.
  const short = [
    ('14:00', '14:45'),
    ('17:30', '19:00'),
    ('19:00', '19:45'),
    ('20:40', '22:40'),
    ('21:30', '23:00'),
  ];

  for (final (start, end) in short) {
    testWidgets('an exam at $start-$end fits its row', (tester) async {
      await showExam(tester, start, end);
      expect(tester.takeException(), isNull);
      final bottom = tester.getRect(cardFinder).bottom;
      for (final text in [_name, start, _room]) {
        expect(line(tester, text).bottom, lessThanOrEqualTo(bottom));
      }
    });
  }

  testWidgets('large text is cut off at the edge of the card', (tester) async {
    for (final (start, end) in [...short, ('19:00', '21:00')]) {
      await showExam(tester, start, end, textScale: 1.3);
      expect(tester.takeException(), isNull, reason: start);
      final clip = tester.getRect(
        find.descendant(
          of: cardFinder,
          matching: find.byType(SingleChildScrollView),
        ),
      );
      expect(
        clip.bottom,
        lessThanOrEqualTo(tester.getRect(cardFinder).bottom),
      );
    }
  });

  testWidgets('it fits with liquid glass too', (tester) async {
    await showExam(tester, '19:00', '19:45', liquidGlass: true);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a longer exam still wraps its name and room', (tester) async {
    await showExam(tester, '19:00', '21:00');
    expect(tester.takeException(), isNull);
    final oneLine = line(tester, '19:00').height;
    expect(line(tester, _name).height, greaterThan(oneLine * 1.8));
    expect(line(tester, _room).height, greaterThan(oneLine * 1.8));
  });
}
