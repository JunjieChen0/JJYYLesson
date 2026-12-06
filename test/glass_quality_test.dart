import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/widgets/liquid_glass.dart';
import 'package:njust_schedule/widgets/swipe_tab_pager.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MediaQuery(
  data: MediaQueryData(disableAnimations: disableAnimations),
  child: MaterialApp(home: Center(child: child)),
);

void main() {
  group('LiquidGlassQuality tiers', () {
    testWidgets('full tier samples the backdrop by default', (tester) async {
      await tester.pumpWidget(
        _host(const LiquidGlassSurface(child: SizedBox(width: 80, height: 40))),
      );
      expect(find.byType(BackdropFilter), findsOneWidget);
    });

    testWidgets('reduced tier keeps the backdrop', (tester) async {
      await tester.pumpWidget(
        _host(
          const LiquidGlassSurface(
            quality: LiquidGlassQuality.reduced,
            child: SizedBox(width: 80, height: 40),
          ),
        ),
      );
      expect(find.byType(BackdropFilter), findsOneWidget);
    });

    testWidgets('flat tier drops the backdrop entirely', (tester) async {
      await tester.pumpWidget(
        _host(
          const LiquidGlassSurface(
            quality: LiquidGlassQuality.flat,
            child: SizedBox(width: 80, height: 40),
          ),
        ),
      );
      expect(find.byType(BackdropFilter), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('explicit tier still respects the OS setting', (tester) async {
      // An explicit tier is a performance hint, not an override of an
      // accessibility promise: reduced motion wins.
      await tester.pumpWidget(
        _host(
          const LiquidGlassSurface(
            quality: LiquidGlassQuality.reduced,
            child: SizedBox(width: 80, height: 40),
          ),
          disableAnimations: true,
        ),
      );
      expect(find.byType(BackdropFilter), findsNothing);
    });

    testWidgets('no explicit tier degrades to flat under reduced motion', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const LiquidGlassSurface(child: SizedBox(width: 80, height: 40)),
          disableAnimations: true,
        ),
      );
      expect(find.byType(BackdropFilter), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('app bar background drops the blur under reduced motion', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const SizedBox(
            width: 200,
            height: 56,
            child: LiquidGlassAppBarBackground(),
          ),
          disableAnimations: true,
        ),
      );
      expect(find.byType(BackdropFilter), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('SwipeTabPager under reduced motion', () {
    testWidgets('switches page without a sliding animation', (tester) async {
      var index = 0;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: StatefulBuilder(
              builder: (context, setState) => Scaffold(
                body: SwipeTabPager(
                  index: index,
                  onIndexChanged: (i) => setState(() => index = i),
                  children: const [Text('p0'), Text('p1')],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.fling(find.text('p0'), const Offset(-300, 0), 1000);
      // A single pump must already be settled: no animation frames to advance.
      await tester.pump();

      expect(index, 1);
      expect(tester.takeException(), isNull);
    });
  });
}
