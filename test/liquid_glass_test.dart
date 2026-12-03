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
}
