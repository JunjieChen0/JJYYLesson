import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/data/schedule_time_format.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/models/course_adjustment.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/widgets/floating_nav_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const tablet = Size(1180, 820);
  final column = find.byKey(const ValueKey('course_detail_column'));

  Future<AppController> start(WidgetTester tester, Size size) async {
    SharedPreferences.setMockInitialValues({
      'jjyy_onboarding_completed_v1': true,
    });
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    final controller = await AppController.create(loadAssets: false);
    addTearDown(controller.dispose);
    controller.loginViewModel.setAuthenticatedForTest(true);
    await controller.scheduleViewModel.addCustomCourse(
      CourseBlockData(
        id: 'a',
        name: '编译原理',
        weekday: ScheduleTimeFormat.nowBeijing().weekday,
        startSection: 1,
        endSection: 2,
        weekSpec: WeekSpec.parse('1-20(周)'),
        classroom: '第四教学楼201',
        isCustom: true,
      ),
    );
    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    await tester.pumpAndSettle();
    return controller;
  }

  testWidgets('a tablet has a rail and keeps the details beside the grid', (
    tester,
  ) async {
    await start(tester, tablet);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(FloatingNavBar), findsNothing);
    expect(find.text('点一门课，在这里查看详情'), findsOneWidget);

    await tester.tap(find.text('编译原理').first);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    final inColumn = find.descendant(
      of: column,
      matching: find.textContaining('第四教学楼201'),
    );
    expect(inColumn, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancelling a class from the column clears it only', (
    tester,
  ) async {
    final controller = await start(tester, tablet);
    await tester.tap(find.text('编译原理').first);
    await tester.pumpAndSettle();
    final cancel = find.descendant(
      of: column,
      matching: find.byIcon(Icons.event_busy_outlined),
    );
    await tester.ensureVisible(cancel);
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(controller.scheduleViewModel.adjustments, hasLength(1));
    expect(find.text('点一门课，在这里查看详情'), findsOneWidget);
    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets('a class deleted elsewhere leaves the column', (tester) async {
    final controller = await start(tester, tablet);
    await tester.tap(find.text('编译原理').first);
    await tester.pumpAndSettle();
    expect(find.text('点一门课，在这里查看详情'), findsNothing);
    await controller.scheduleViewModel.deleteCustomCourse('a');
    await tester.pumpAndSettle();
    expect(find.text('点一门课，在这里查看详情'), findsOneWidget);
  });

  testWidgets('a class cancelled elsewhere leaves the column', (tester) async {
    final controller = await start(tester, tablet);
    await tester.tap(find.text('编译原理').first);
    await tester.pumpAndSettle();
    await controller.scheduleViewModel.addAdjustment(
      CourseAdjustment(
        id: 'x',
        courseId: 'a',
        courseName: '编译原理',
        kind: CourseAdjustmentKind.cancel,
        fromWeek: controller.scheduleViewModel.selectedWeek,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('点一门课，在这里查看详情'), findsOneWidget);
  });

  testWidgets('the rail switches pages, and turning keeps the page', (
    tester,
  ) async {
    await start(tester, tablet);
    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    final search = find.byKey(const ValueKey('settings_search'));
    await tester.enterText(search, '主题');
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(820, 1180);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(FloatingNavBar), findsOneWidget);
    expect(tester.widget<TextField>(search).controller!.text, '主题');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a phone on its side stays as it was', (tester) async {
    await start(tester, const Size(900, 412));
    expect(find.byType(NavigationRail), findsNothing);
    expect(column, findsNothing);
    await tester.tap(find.text('编译原理').first);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
  });
}
