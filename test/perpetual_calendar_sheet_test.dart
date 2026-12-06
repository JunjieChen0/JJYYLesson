import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/widgets/perpetual_calendar_sheet.dart';

void main() {
  final semesterStart = DateTime(2026, 9, 7);
  const totalWeeks = 20; // 学期至 2027-01-24

  Future<List<DateTime?>> openSheet(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final results = <DateTime?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                results.add(
                  await PerpetualCalendarSheet.show(
                    context,
                    initialDate: DateTime(2026, 12, 3),
                    today: DateTime(2026, 12, 3),
                    semesterStart: semesterStart,
                    totalWeeks: totalWeeks,
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return results;
  }

  testWidgets('tapping a day in semester and confirming returns it',
      (tester) async {
    final results = await openSheet(tester);

    expect(find.text('2026年 12月'), findsOneWidget);
    await tester.tap(find.text('10'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('查看当天课表'));
    await tester.pumpAndSettle();

    expect(results, [DateTime(2026, 12, 10)]);
  });

  testWidgets('date outside semester cannot jump to schedule',
      (tester) async {
    await openSheet(tester);

    await tester.tap(find.byTooltip('下个月'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('下个月'));
    await tester.pumpAndSettle();
    expect(find.text('2027年 2月'), findsOneWidget);

    await tester.tap(find.text('15'));
    await tester.pumpAndSettle();

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '查看当天课表'),
    );
    expect(button.onPressed, isNull);
    expect(find.textContaining('不在本学期'), findsOneWidget);
  });

  testWidgets('swiping the grid changes month', (tester) async {
    await openSheet(tester);

    await tester.fling(find.text('10'), const Offset(-250, 0), 1000);
    await tester.pumpAndSettle();

    expect(find.text('2027年 1月'), findsOneWidget);
  });
}
