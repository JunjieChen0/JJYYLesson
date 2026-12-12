import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/views/teacher_course_query_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppController> _pumpPage(
  WidgetTester tester, {
  AppLanguage language = AppLanguage.zh,
}) async {
  SharedPreferences.setMockInitialValues({});
  final controller = await AppController.create(loadAssets: false);
  addTearDown(controller.dispose);
  await controller.settingsViewModel.setLanguage(language);
  await controller.loginViewModel.enterDemoMode();
  await tester.pumpWidget(NjustScheduleApp(controller: controller));
  await tester.pumpAndSettle();
  tester
      .state<NavigatorState>(find.byType(Navigator).first)
      .push(MaterialPageRoute<void>(builder: (_) => const TeacherCourseQueryPage()));
  await tester.pumpAndSettle();
  return controller;
}

void main() {
  testWidgets('demo mode explains lookup is unavailable instead of hitting JWC', (
    tester,
  ) async {
    await _pumpPage(tester);

    await tester.enterText(
      find.descendant(
        of: find.byType(TeacherCourseQueryPage),
        matching: find.byType(EditableText),
      ),
      '张伟',
    );
    await tester.tap(find.text('查询'));
    await tester.pumpAndSettle();

    expect(find.textContaining('演示模式下无法查询全校课表'), findsOneWidget);
    expect(find.textContaining('教务会话未登录'), findsNothing);
  });

  testWidgets('query modes and hints follow the English UI', (tester) async {
    await _pumpPage(tester, language: AppLanguage.en);

    expect(find.text('By teacher'), findsOneWidget);
    expect(find.text('By course'), findsOneWidget);
    expect(find.text('Teacher name, e.g. Zhang Wei'), findsOneWidget);

    await tester.tap(find.text('By course'));
    await tester.pumpAndSettle();
    expect(find.text('Course name, e.g. Operating Systems'), findsOneWidget);
    expect(find.text('按教师查课表'), findsNothing);
  });
}
