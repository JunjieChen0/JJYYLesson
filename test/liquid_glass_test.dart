import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/widgets/floating_nav_bar.dart';
import 'package:njust_schedule/widgets/liquid_glass.dart';

const _destinations = [
  NavDestinationItem(icon: Icons.today, selectedIcon: Icons.today, label: 'A'),
  NavDestinationItem(
    icon: Icons.school,
    selectedIcon: Icons.school,
    label: 'B',
  ),
  NavDestinationItem(
    icon: Icons.person,
    selectedIcon: Icons.person,
    label: 'C',
  ),
];

void main() {
  testWidgets('liquid glass nav lens slides to the tapped item and settles', (
    tester,
  ) async {
    var index = 0;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => MaterialApp(
          home: Scaffold(
            bottomNavigationBar: FloatingNavBar(
              selectedIndex: index,
              destinations: _destinations,
              onSelect: (i) => setState(() => index = i),
              liquidGlass: true,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('C'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();

    expect(index, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('glass surface shares the backdrop inside a BackdropGroup', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: Brightness.dark),
        home: BackdropGroup(
          child: const Center(
            child: LiquidGlassSurface(child: SizedBox(width: 80, height: 40)),
          ),
        ),
      ),
    );

    final render = tester.renderObject<RenderBackdropFilter>(
      find.byType(BackdropFilter),
    );
    expect(render.backdropKey, isNotNull);
  });

  testWidgets('glass surface uses a standalone backdrop outside a group', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: LiquidGlassSurface(child: SizedBox(width: 80, height: 40)),
        ),
      ),
    );

    final render = tester.renderObject<RenderBackdropFilter>(
      find.byType(BackdropFilter),
    );
    expect(render.backdropKey, isNull);
  });

  group('LiquidGlassScrollBehavior', () {
    Widget host(Widget child) => MaterialApp(
          theme: ThemeData(platform: TargetPlatform.android),
          scrollBehavior: const LiquidGlassScrollBehavior(),
          home: Scaffold(body: child),
        );

    testWidgets('bounces instead of stretching so glass keeps its backdrop',
        (tester) async {
      await tester.pumpWidget(
        host(ListView(children: [for (var i = 0; i < 40; i++) Text('$i')])),
      );

      final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
      final chain = <ScrollPhysics>[];
      for (ScrollPhysics? p = scrollable.position.physics;
          p != null;
          p = p.parent) {
        chain.add(p);
      }
      expect(chain.whereType<BouncingScrollPhysics>(), isNotEmpty);
      expect(chain.whereType<ClampingScrollPhysics>(), isEmpty);
      expect(find.byType(StretchingOverscrollIndicator), findsNothing);
      expect(find.byType(GlowingOverscrollIndicator), findsNothing);
    });

    testWidgets('pull-to-refresh still fires with bounce physics',
        (tester) async {
      var refreshed = 0;
      await tester.pumpWidget(
        host(
          RefreshIndicator(
            onRefresh: () async => refreshed++,
            child: ListView(
              children: [for (var i = 0; i < 40; i++) Text('$i')],
            ),
          ),
        ),
      );

      await tester.fling(find.text('0'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();

      expect(refreshed, 1);
    });
  });

  testWidgets('refractive glass renders a backdrop in light and dark',
      (tester) async {
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: const Center(
            child: LiquidGlassSurface(
              refraction: true,
              borderRadius: 34,
              child: SizedBox(width: 300, height: 64),
            ),
          ),
        ),
      );
      // Second frame: the surface measures itself after the first one.
      await tester.pump();
      // Third frame: verify repeated rebuilds with identical geometry stay clean.
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: const Center(
            child: LiquidGlassSurface(
              refraction: true,
              borderRadius: 34,
              child: SizedBox(width: 300, height: 64),
            ),
          ),
        ),
      );

      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('refractive glass handles empty size without throwing',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: LiquidGlassSurface(
            refraction: true,
            borderRadius: 34,
            child: SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
