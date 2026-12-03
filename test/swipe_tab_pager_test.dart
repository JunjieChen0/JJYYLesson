import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/widgets/floating_nav_bar.dart';
import 'package:njust_schedule/widgets/swipe_tab_pager.dart';

class _Harness extends StatefulWidget {
  const _Harness({this.initialIndex = 0, this.reported});

  final int initialIndex;
  final List<int>? reported;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  late int index = widget.initialIndex;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            Text('index=$index'),
            TextButton(
              onPressed: () => setState(() => index = 2),
              child: const Text('jump'),
            ),
            Expanded(
              child: SwipeTabPager(
                index: index,
                onIndexChanged: (i) {
                  widget.reported?.add(i);
                  setState(() => index = i);
                },
                longPressOnlyIndexes: const {0},
                children: [
                  for (var i = 0; i < 3; i++)
                    ColoredBox(
                      color: Colors.white,
                      child: Center(child: Text('page$i')),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void main() {
  testWidgets('plain swipe switches pages on normal tabs', (tester) async {
    await tester.pumpWidget(const _Harness(initialIndex: 1));

    await tester.fling(find.text('page1'), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();

    expect(find.text('index=2'), findsOneWidget);
  });

  testWidgets('plain swipe does nothing on long-press-only tab',
      (tester) async {
    await tester.pumpWidget(const _Harness());

    await tester.fling(find.text('page0'), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();

    expect(find.text('index=0'), findsOneWidget);
  });

  testWidgets('long press then drag switches the long-press-only tab',
      (tester) async {
    await tester.pumpWidget(const _Harness());

    final gesture =
        await tester.startGesture(tester.getCenter(find.text('page0')));
    await tester.pump(const Duration(milliseconds: 600));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(-30, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.text('index=1'), findsOneWidget);
  });

  testWidgets('short drag snaps back to the current tab', (tester) async {
    await tester.pumpWidget(const _Harness(initialIndex: 1));

    final gesture =
        await tester.startGesture(tester.getCenter(find.text('page1')));
    await gesture.moveBy(const Offset(-20, 0));
    await tester.pump(const Duration(milliseconds: 300));
    await gesture.moveBy(const Offset(-20, 0));
    await tester.pump(const Duration(milliseconds: 300));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.text('index=1'), findsOneWidget);
    expect(tester.getCenter(find.text('page1')).dx, closeTo(400, 1));
  });

  for (final liquidGlass in [false, true]) {
    testWidgets('dragging across nav bar selects item under finger '
        '(liquidGlass=$liquidGlass)', (tester) async {
      var selected = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              bottomNavigationBar: FloatingNavBar(
                selectedIndex: selected,
                liquidGlass: liquidGlass,
                destinations: [
                  for (final l in ['A', 'B', 'C', 'D'])
                    NavDestinationItem(
                      icon: Icons.circle_outlined,
                      selectedIcon: Icons.circle,
                      label: l,
                    ),
                ],
                onSelect: (i) => setState(() => selected = i),
              ),
            ),
          ),
        ),
      );

      final gesture = await tester.startGesture(tester.getCenter(find.text('A')));
      for (var i = 0; i < 20; i++) {
        await gesture.moveBy(const Offset(25, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await tester.pumpAndSettle();

      expect(selected, 3);
    });
  }

  // 手动推进事件时间戳，否则 moveBy 默认时间戳为 0，速度无法计算
  var eventTime = Duration.zero;

  Future<void> dragSteps(
    WidgetTester tester,
    TestGesture gesture, {
    required double dx,
    required int steps,
    required Duration interval,
  }) async {
    for (var i = 0; i < steps; i++) {
      eventTime += interval;
      await gesture.moveBy(Offset(dx, 0), timeStamp: eventTime);
      await tester.pump(interval);
    }
  }

  Future<void> release(TestGesture gesture) =>
      gesture.up(timeStamp: eventTime);

  setUp(() => eventTime = Duration.zero);

  testWidgets('fling back after passing threshold stays on current tab',
      (tester) async {
    await tester.pumpWidget(const _Harness(initialIndex: 1));
    final gesture =
        await tester.startGesture(tester.getCenter(find.text('page1')));
    // 慢慢左拉到 50%，再快速向右甩回 10%
    await dragSteps(tester, gesture,
        dx: -40, steps: 10, interval: const Duration(milliseconds: 100));
    await dragSteps(tester, gesture,
        dx: 30, steps: 3, interval: const Duration(milliseconds: 8));
    await release(gesture);
    await tester.pumpAndSettle();

    expect(find.text('index=1'), findsOneWidget);
  });

  testWidgets('small pull then reverse fling does not jump the other way',
      (tester) async {
    await tester.pumpWidget(const _Harness(initialIndex: 1));
    final gesture =
        await tester.startGesture(tester.getCenter(find.text('page1')));
    // 慢慢左拉约 20%，再快速向右甩但仍停在当前页左侧
    await dragSteps(tester, gesture,
        dx: -40, steps: 6, interval: const Duration(milliseconds: 100));
    await dragSteps(tester, gesture,
        dx: 25, steps: 3, interval: const Duration(milliseconds: 8));
    await release(gesture);
    await tester.pumpAndSettle();

    expect(find.text('index=1'), findsOneWidget);
  });

  testWidgets('reported tab during drag matches release threshold',
      (tester) async {
    final reported = <int>[];
    await tester.pumpWidget(_Harness(initialIndex: 1, reported: reported));
    final gesture =
        await tester.startGesture(tester.getCenter(find.text('page1')));
    // 拉到 55% 再退回 40% 松手（慢速，无甩动）
    await dragSteps(tester, gesture,
        dx: -40, steps: 11, interval: const Duration(milliseconds: 100));
    await dragSteps(tester, gesture,
        dx: 40, steps: 3, interval: const Duration(milliseconds: 100));
    eventTime += const Duration(milliseconds: 300);
    await tester.pump(const Duration(milliseconds: 300));
    await release(gesture);
    await tester.pumpAndSettle();

    expect(reported, [2]);
    expect(find.text('index=2'), findsOneWidget);
  });

  testWidgets('external index change jumps without breaking state',
      (tester) async {
    await tester.pumpWidget(const _Harness());

    await tester.tap(find.text('jump'));
    await tester.pumpAndSettle();

    expect(find.text('index=2'), findsOneWidget);
    expect(tester.getCenter(find.text('page2')).dx, closeTo(400, 1));
  });
}
