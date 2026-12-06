import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/widgets/floating_nav_bar.dart';

const _navHeight = 80.0;

/// Mirrors RootPage: an outer Scaffold with `extendBody` and a floating
/// bottom bar, hosting a tab page that has its own Scaffold + FAB.
Widget _host({required bool withInsetsFix}) {
  final page = Scaffold(
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () {},
      icon: const Icon(Icons.add),
      label: const Text('新增考试'),
    ),
    body: const SizedBox.expand(),
  );
  return MaterialApp(
    home: Scaffold(
      extendBody: true,
      body: withInsetsFix ? FloatingNavBodyInsets(child: page) : page,
      bottomNavigationBar: const SizedBox(
        key: ValueKey('nav'),
        height: _navHeight,
      ),
    ),
  );
}

void main() {
  testWidgets('tab page FAB sits above the floating nav bar', (tester) async {
    await tester.pumpWidget(_host(withInsetsFix: true));

    final fabBottom =
        tester.getRect(find.byType(FloatingActionButton)).bottom;
    final navTop = tester.getRect(find.byKey(const ValueKey('nav'))).top;

    expect(fabBottom, lessThanOrEqualTo(navTop));
  });

  testWidgets('without the fix the FAB overlaps the nav bar (regression guard)',
      (tester) async {
    await tester.pumpWidget(_host(withInsetsFix: false));

    final fabBottom =
        tester.getRect(find.byType(FloatingActionButton)).bottom;
    final navTop = tester.getRect(find.byKey(const ValueKey('nav'))).top;

    expect(fabBottom, greaterThan(navTop));
  });
}
