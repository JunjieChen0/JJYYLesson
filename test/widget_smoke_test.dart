import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Unauthenticated startup shows JJYY课表 login gate without demo mode', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final controller = await AppController.create(loadAssets: false);
    addTearDown(controller.dispose);

    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('欢迎使用 JJYY课表'), findsOneWidget);
    expect(find.text('登录并进入课表'), findsOneWidget);
    expect(find.text('演示模式'), findsNothing);
    expect(find.text('设置'), findsNothing);
  });

  testWidgets('Authenticated state renders RootPage and switches tabs', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final controller = await AppController.create(loadAssets: false);
    addTearDown(controller.dispose);

    controller.loginViewModel.setAuthenticatedForTest(true);
    await controller.scheduleViewModel.addCustomCourse(
      CourseBlockData(
        id: 'test_c1',
        name: '编译原理',
        weekday: DateTime.now().weekday,
        startSection: 1,
        endSection: 2,
        weekSpec: WeekSpec.parse('1-20(周)'),
        classroom: '第四教学楼 201',
        isCustom: true,
      ),
    );

    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    await tester.pumpAndSettle();

    expect(controller.scheduleViewModel.isDayView, isTrue);
    expect(find.text('课表'), findsOneWidget);
    expect(find.text('今天'), findsOneWidget);
    expect(find.text('编译原理'), findsWidgets);

    // Switch to weekly view and back to day view.
    await tester.tap(find.text('周课表'));
    await tester.pumpAndSettle();
    expect(controller.scheduleViewModel.isDayView, isFalse);

    await tester.tap(find.byIcon(Icons.view_day_outlined));
    await tester.pumpAndSettle();
    expect(controller.scheduleViewModel.isDayView, isTrue);

    await tester.tap(find.text('成绩'));
    await tester.pumpAndSettle();
    expect(find.text('成绩与绩点模拟'), findsOneWidget);

    await tester.tap(find.text('考试'));
    await tester.pumpAndSettle();
    expect(find.text('考试倒计时'), findsOneWidget);

    await tester.tap(find.text('同步'));
    await tester.pumpAndSettle();
    expect(find.text('教务同步与本地备份'), findsOneWidget);

    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    expect(find.text('退出登录'), findsOneWidget);

    await tester.tap(find.text('课表'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('编译原理').first);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.event_busy_outlined), findsOneWidget);
  });
}
