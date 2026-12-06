import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/views/schedule_page.dart';

/// Exercises the production [DaySwipeArea] rather than a copy of it, so the
/// thresholds and commit logic cannot drift away from the tests.
///
/// Note: the widget-test binding reports `primaryVelocity == 0` for every
/// gesture, so the velocity branch cannot be observed here. These tests pin
/// the displacement branch and the follow-the-finger feedback, which is the
/// behaviour that was previously missing entirely.
void main() {
  late List<int> steps;

  Widget host() => MaterialApp(
    home: Scaffold(
      body: DaySwipeArea(
        onStepDay: steps.add,
        child: const SizedBox.expand(child: Center(child: Text('body'))),
      ),
    ),
  );

  setUp(() => steps = []);

  Future<void> drag(
    WidgetTester tester, {
    required double totalDx,
    int moves = 20,
  }) async {
    final gesture = await tester.startGesture(const Offset(300, 400));
    for (var i = 0; i < moves; i++) {
      await gesture.moveBy(Offset(totalDx / moves, 0));
      await tester.pump(const Duration(milliseconds: 40));
    }
    await gesture.up();
    await tester.pumpAndSettle();
  }

  group('DaySwipeArea displacement commit', () {
    testWidgets('slow long drag advances to the next day', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(host());

      // 200px of 360 = 55%, past the 30% commit fraction.
      await drag(tester, totalDx: -200);

      expect(steps, [1],
          reason: 'a slow 55% drag must commit; it previously did nothing');
    });

    testWidgets('slow short drag does not advance', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(host());

      // 60px of 360 = 16%, below the threshold.
      await drag(tester, totalDx: -60, moves: 6);

      expect(steps, isEmpty);
    });

    testWidgets('reverse long drag steps to the previous day', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(host());

      await drag(tester, totalDx: 200);

      expect(steps, [-1]);
    });

    testWidgets('exactly at the threshold does not commit', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(host());

      // 108px is exactly 30% of 360; the comparison is strictly greater-than.
      await drag(tester, totalDx: -108);

      expect(steps, isEmpty);
    });
  });

  group('DaySwipeArea follow feedback', () {
    testWidgets('content follows the finger during the drag', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(host());

      final before = tester.getTopLeft(find.text('body')).dx;
      final gesture = await tester.startGesture(const Offset(300, 400));
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(-10, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      final during = tester.getTopLeft(find.text('body')).dx;
      await gesture.up();
      await tester.pumpAndSettle();

      expect(during, lessThan(before),
          reason: 'the list must visibly move with the finger');
      expect(tester.takeException(), isNull);
    });

    testWidgets('content snaps back after release', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(host());

      final before = tester.getTopLeft(find.text('body')).dx;
      await drag(tester, totalDx: -60, moves: 6);

      expect(tester.getTopLeft(find.text('body')).dx, before);
    });
  });
}
