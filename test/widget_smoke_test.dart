import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('NjustScheduleApp renders demo schedule and switches tabs', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final controller = await AppController.create(loadAssets: false);
    addTearDown(controller.dispose);

    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('课表'), findsOneWidget);
    expect(find.text('高等数学（下）'), findsWidgets);

    // Switch to 成绩
    await tester.tap(find.text('成绩'));
    await tester.pumpAndSettle();
    expect(find.text('成绩与绩点模拟'), findsOneWidget);
    expect(find.text('GPA (5.0)'), findsOneWidget);

    // Switch to 考试
    await tester.tap(find.text('考试'));
    await tester.pumpAndSettle();
    expect(find.text('考试倒计时'), findsOneWidget);

    // Switch to 同步
    await tester.tap(find.text('同步'));
    await tester.pumpAndSettle();
    expect(find.text('教务同步与本地备份'), findsOneWidget);

    // Switch to 设置
    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    expect(find.text('设置与外观'), findsOneWidget);

    // Return to 课表 and tap a course block to open CourseDetailSheet
    await tester.tap(find.text('课表'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('高等数学（下）').first);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.event_busy_outlined), findsOneWidget);
  });
}
