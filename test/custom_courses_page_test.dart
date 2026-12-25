import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/views/custom_courses_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppController controller;

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> open(WidgetTester tester, {CourseBlockData? existing}) async {
    controller = await AppController.create(loadAssets: false);
    addTearDown(controller.dispose);
    if (existing != null) {
      await controller.scheduleViewModel.addCustomCourse(existing);
    }
    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: const MaterialApp(home: CustomCoursesPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<CourseBlockData> courses() =>
      controller.scheduleViewModel.customCourses;

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
  }

  testWidgets('says what is missing before a course can be saved',
      (tester) async {
    await open(tester);
    await tester.tap(find.text('添加课程'));
    await tester.pumpAndSettle();

    await save(tester);
    expect(find.text('请输入课程名称'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, '课程名称 *'), '晨跑');
    await tester.enterText(find.widgetWithText(TextField, '上课周次'), '随便');
    await save(tester);
    expect(find.text('请输入课程名称'), findsNothing);
    expect(find.text('无法识别周次，请按示例填写'), findsOneWidget);
    expect(courses(), isEmpty);

    await tester.enterText(find.widgetWithText(TextField, '上课周次'), '1-8');
    await save(tester);
    expect(courses().single.name, '晨跑');
    expect(courses().single.isActiveInWeek(8), isTrue);
    expect(courses().single.isActiveInWeek(9), isFalse);
    expect(find.text('晨跑'), findsOneWidget);
  });

  testWidgets('editing keeps the details the dialog does not show',
      (tester) async {
    await open(
      tester,
      existing: CourseBlockData(
        id: 'custom_1',
        name: '操作系统',
        weekday: 3,
        startSection: 2,
        endSection: 3,
        weekSpec: WeekSpec.parse('1-16(周)'),
        credits: 3.5,
        category: '专业课',
        groupName: '1班',
        note: '带电脑',
        isCustom: true,
      ),
    );
    await tester.tap(find.text('操作系统'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, '课程名称 *'), '操作系统实验');
    await save(tester);

    final course = courses().single;
    expect(course.id, 'custom_1');
    expect(course.name, '操作系统实验');
    expect((course.weekday, course.startSection, course.endSection), (3, 2, 3));
    expect(course.credits, 3.5);
    expect(course.category, '专业课');
    expect(course.groupName, '1班');
    expect(course.note, '带电脑');
  });

  testWidgets('a later start section moves the end section along',
      (tester) async {
    await open(tester);
    await tester.tap(find.text('添加课程'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, '课程名称 *'), '晚课');

    final start = find.byType(DropdownButtonFormField<int>).at(1);
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('第5节').last);
    await tester.pumpAndSettle();
    await save(tester);

    expect(courses().single.startSection, 5);
    expect(courses().single.endSection, 5);
  });

  testWidgets('deletes a course', (tester) async {
    await open(
      tester,
      existing: CourseBlockData(
        id: 'custom_1',
        name: '操作系统',
        weekday: 1,
        startSection: 1,
        endSection: 1,
        weekSpec: WeekSpec.parse('1-16'),
        isCustom: true,
      ),
    );
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(courses(), isEmpty);
    expect(find.text('暂无自定义课程，点击右下角添加'), findsOneWidget);
  });
}
