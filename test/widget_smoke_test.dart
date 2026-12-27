import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/data/course_color_sets.dart';
import 'package:njust_schedule/data/schedule_time_format.dart';
import 'package:njust_schedule/models/cet_score_entry.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/services/app_update_service.dart';
import 'package:njust_schedule/services/feedback_service.dart';
import 'package:njust_schedule/viewmodels/schedule_view_model.dart';
import 'package:njust_schedule/views/schedule_page.dart';
import 'package:njust_schedule/views/scores_page.dart';
import 'package:njust_schedule/views/settings_page.dart';
import 'package:njust_schedule/widgets/schedule_grid.dart';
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
    final now = ScheduleTimeFormat.nowBeijing();
    await controller.scheduleViewModel.addCustomCourse(
      CourseBlockData(
        id: 'test_c1',
        name: '编译原理',
        weekday: now.weekday,
        startSection: 1,
        endSection: 2,
        weekSpec: WeekSpec.parse('1-20(周)'),
        classroom: '第四教学楼 201',
        isCustom: true,
      ),
    );
    await controller.examsViewModel.addCustomExam(
      ExamEntry(
        id: 'test_e1',
        courseName: '计算机网络考试',
        startDateTime: DateTime(now.year, now.month, now.day, 19, 0),
        endDateTime: DateTime(now.year, now.month, now.day, 23, 59),
        room: '致远楼 102',
        seat: '8',
      ),
    );
    await controller.scoresViewModel.setCetScores(const [
      CetScoreEntry(
        id: 'cet4_1',
        examName: '大学英语四级',
        scoreText: '568',
        writtenScore: '568',
        totalScore: '568',
        examDate: '2024-12-14',
      ),
      CetScoreEntry(
        id: 'cet6_1',
        examName: '大学英语六级',
        scoreText: '492',
        writtenScore: '492',
        totalScore: '492',
        examDate: '2025-06-14',
      ),
    ]);

    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    await tester.pumpAndSettle();

    expect(controller.scheduleViewModel.isWeekView, isTrue);
    expect(controller.scheduleViewModel.isDayView, isFalse);
    expect(find.text('课表'), findsOneWidget);
    expect(find.text('编译原理'), findsWidgets);
    expect(find.text('[考试] 计算机网络考试'), findsOneWidget);

    // Default is weekly view; single tap switcher cycles week -> semester -> day -> week,
    // and long press picks a mode directly from the menu.
    final switcherBtn = find.byKey(const ValueKey('schedule_view_switch_btn'));
    await tester.tap(switcherBtn);
    await tester.pumpAndSettle();
    expect(controller.scheduleViewModel.viewMode, ScheduleViewMode.semester);
    expect(find.text('学期课表'), findsOneWidget);
    expect(find.text('全学期'), findsOneWidget);

    await tester.tap(switcherBtn);
    await tester.pumpAndSettle();
    expect(controller.scheduleViewModel.viewMode, ScheduleViewMode.day);
    expect(find.text('今天'), findsOneWidget);
    expect(find.text('计算机网络考试'), findsOneWidget);

    await tester.tap(switcherBtn);
    await tester.pumpAndSettle();
    expect(controller.scheduleViewModel.viewMode, ScheduleViewMode.week);

    await tester.longPress(switcherBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.text('当日课程').last);
    await tester.pumpAndSettle();
    expect(controller.scheduleViewModel.isDayView, isTrue);

    await tester.tap(find.text('成绩'));
    await tester.pumpAndSettle();
    expect(find.text('成绩与绩点'), findsOneWidget);
    expect(find.text('课程成绩'), findsOneWidget);
    expect(find.text('四六级 / 考级 (2)'), findsOneWidget);
    await tester.tap(find.text('四六级 / 考级 (2)'));
    await tester.pumpAndSettle();
    expect(find.text('四六级与等级考试'), findsOneWidget);
    expect(find.text('568'), findsWidgets);
    expect(find.text('492'), findsWidgets);
    await tester.tap(find.text('课程成绩'));
    await tester.pumpAndSettle();
    expect(find.text('绩点 (满4.00)'), findsOneWidget);

    await tester.tap(find.text('功能'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('exam_overview_card')));
    await tester.pumpAndSettle();
    expect(find.text('考试倒计时'), findsOneWidget);
    await tester.tap(find.byType(BackButton).last);
    await tester.pumpAndSettle();
    expect(find.text('校园功能'), findsOneWidget);
    expect(find.text('校园地图'), findsOneWidget);
    expect(find.text('校历查询'), findsOneWidget);
    expect(find.text('空教室查询'), findsOneWidget);
    expect(find.text('失物招领'), findsOneWidget);
    expect(find.text('好友空闲对比'), findsOneWidget);
    expect(find.text('服务导航黄页'), findsOneWidget);
    expect(find.text('作息与班车'), findsNothing);

    await tester.ensureVisible(find.text('校园地图'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('校园地图'));
    await tester.pumpAndSettle();
    expect(find.text('南京校区'), findsOneWidget);
    expect(find.text('江阴校区'), findsOneWidget);
    await tester.tap(find.byType(BackButton).last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('校历查询'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('校历查询'));
    await tester.pumpAndSettle();
    expect(find.text('月历视图'), findsOneWidget);
    expect(find.text('学期周历'), findsOneWidget);
    await tester.tap(find.text('学期周历'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton).last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    expect(find.text('退出登录'), findsOneWidget);
    expect(find.text('查看诊断日志'), findsNothing);
    expect(find.text('课表展示细节'), findsNothing);
    expect(find.text('行高密度'), findsNothing);
    expect(find.text('iOS 风格悬浮导航栏'), findsNothing);
    expect(find.byIcon(Icons.camera_alt_rounded), findsOneWidget);

    expect(find.text('教务同步与本地备份'), findsOneWidget);
    await tester.tap(find.text('教务同步与本地备份'));
    await tester.pumpAndSettle();
    expect(find.text('教务同步与本地备份'), findsOneWidget);
    expect(find.text('导入课表'), findsOneWidget);
    expect(find.text('教务 XLS / HTML'), findsOneWidget);
    expect(find.text('强智 XLS / HTML'), findsNothing);
    expect(find.text('导出日历'), findsOneWidget);
    expect(find.text('导出备份'), findsOneWidget);
    expect(find.text('恢复备份'), findsOneWidget);
    expect(find.text('诊断日志'), findsNothing);
    await tester.tap(find.byType(BackButton).last);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('意见反馈'),
      250,
      scrollable: find.descendant(
        of: find.byType(ListView).last,
        matching: find.byType(Scrollable),
      ).first,
    );
    expect(find.text('检查更新'), findsOneWidget);
    expect(
      find.text('当前版本 v${AppUpdateService.fallbackVersionName}'),
      findsOneWidget,
    );
    expect(find.text('自动检查并拉取新版'), findsNothing);
    expect(find.text('意见反馈'), findsOneWidget);
    expect(find.text('提建议或反馈问题'), findsOneWidget);
    expect(find.text('直达开发者微信'), findsNothing);

    await tester.tap(find.text('课表'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('编译原理').first);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.event_busy_outlined), findsOneWidget);
  });

  testWidgets('ScheduleGrid renders noon section 14 without colliding with evening slot 11-13', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final courses = [
      CourseBlockData(
        id: 'c_se',
        name: '软件工程',
        weekday: 2,
        startSection: 2,
        endSection: 3,
        weekSpec: WeekSpec.parse('11-18(周)'),
        classroom: 'Ⅳ-A303',
      ),
      CourseBlockData(
        id: 'c_noon',
        name: '形势与政策（Ⅴ）',
        weekday: 2,
        startSection: 14,
        endSection: 14,
        weekSpec: WeekSpec.parse('13-16(周)'),
        classroom: '线上',
      ),
      CourseBlockData(
        id: 'c_art',
        name: '中国美术的历史与鉴赏',
        weekday: 2,
        startSection: 11,
        endSection: 13,
        weekSpec: WeekSpec.parse('4-6,8-15(周)'),
        classroom: 'Ⅳ-B312',
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScheduleGrid(
            courses: courses,
            selectedWeek: 15,
            semesterStartDate: DateTime(2026, 8, 31),
            slotHeight: 56.0,
            showWeekend: true,
            showNonCurrentWeek: false,
            showEndTime: true,
            colorSetId: 'morandi',
            colorOverrides: const {},
            onTapCourses: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('软件工程'), findsOneWidget);
    expect(find.text('形势与政策（Ⅴ）'), findsOneWidget);
    expect(find.text('中国美术的历史与鉴赏'), findsOneWidget);
    expect(find.text('+1'), findsNothing);
    expect(find.text('12:15'), findsWidgets);
    expect(find.text('14:00'), findsWidgets);
  });

  testWidgets('SettingsPage opens feedback sheet and submits it', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    Map<String, dynamic>? capturedPayload;
    final mockFeedback = FeedbackService(
      client: MockClient((req) async {
        capturedPayload =
            jsonDecode(utf8.decode(req.bodyBytes)) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({'ok': true}),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final controller = await AppController.create(
      loadAssets: false,
      feedbackService: mockFeedback,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: const MaterialApp(home: SettingsPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('意见反馈'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('意见反馈'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('意见反馈'));
    await tester.pumpAndSettle();

    expect(find.text('发送反馈'), findsOneWidget);
    expect(find.text(AppUpdateService.cnbRepoUrl), findsOneWidget);
    await tester.tap(find.text('功能建议'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '希望能支持导出课表长图保存到相册');
    await tester.enterText(fields.at(1), 'QQ 987654');
    await tester.pump();

    await tester.ensureVisible(find.text('发送反馈'));
    await tester.tap(find.text('发送反馈'));
    await tester.pumpAndSettle();

    expect(capturedPayload, isNotNull);
    expect(capturedPayload!['content'], contains('功能建议'));
    expect(capturedPayload!['content'], contains('希望能支持导出课表长图保存到相册'));
    expect(capturedPayload!['content'], contains('QQ 987654'));
    expect(find.text('反馈已发送，感谢你的建议！'), findsOneWidget);
  });

  testWidgets('SchedulePage semester view displays all semester courses across weeks', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final controller = await AppController.create(loadAssets: false);
    addTearDown(controller.dispose);

    await controller.scheduleViewModel.setSchedule(
      ScheduleResult(
        semester: '2026-2027-1',
        semesterStartDate: DateTime(2026, 8, 31),
        courses: [
          CourseBlockData(
            id: 'c_w1',
            name: '软件课程设计（Ⅰ）',
            weekday: 1,
            startSection: 2,
            endSection: 3,
            weekSpec: WeekSpec.parse('1(周)'),
            classroom: 'Ⅳ-B406',
          ),
          CourseBlockData(
            id: 'c_hci_mon',
            name: '人机交互技术',
            weekday: 4,
            startSection: 2,
            endSection: 3,
            weekSpec: WeekSpec.parse('2-5,7-10(周)'),
            classroom: 'Ⅳ-A203',
          ),
          CourseBlockData(
            id: 'c_ml_thu',
            name: '机器学习',
            weekday: 4,
            startSection: 2,
            endSection: 3,
            weekSpec: WeekSpec.parse('11-18(周)'),
            classroom: 'Ⅳ-A301',
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: const MaterialApp(home: SchedulePage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.longPress(find.byKey(const ValueKey('schedule_view_switch_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('学期课表').last);
    await tester.pumpAndSettle();

    expect(find.text('学期课表'), findsOneWidget);
    expect(find.text('全学期'), findsOneWidget);
    expect(find.text('2026-2027-1 · 3 门课程'), findsOneWidget);
    expect(find.text('软件课程设计（Ⅰ）'), findsOneWidget);
    expect(find.text('1周'), findsOneWidget);
    expect(find.text('+1'), findsOneWidget);
    expect(find.textContaining('[非本周]'), findsNothing);
    expect(find.text('第1周'), findsNothing);
  });

  testWidgets('tapping blank schedule space cycles views; course taps do not', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final controller = await AppController.create(loadAssets: false);
    addTearDown(controller.dispose);
    await controller.scheduleViewModel.setSchedule(
      ScheduleResult(
        semester: '2026-2027-1',
        semesterStartDate: DateTime(2026, 8, 31),
        courses: [
          CourseBlockData(
            id: 'c_ml',
            name: '机器学习',
            weekday: 1,
            startSection: 1,
            endSection: 2,
            weekSpec: WeekSpec.parse('1-20(周)'),
            classroom: 'Ⅳ-A301',
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: const MaterialApp(home: SchedulePage()),
      ),
    );
    await tester.pumpAndSettle();

    final vm = controller.scheduleViewModel;
    final area = find.byKey(const ValueKey('schedule_blank_tap_area'));
    Future<void> tapBlank() async {
      await tester.tapAt(tester.getBottomRight(area) - const Offset(8, 8));
      await tester.pumpAndSettle();
    }

    expect(vm.viewMode, ScheduleViewMode.week);
    await tester.tap(find.text('机器学习').first);
    await tester.pumpAndSettle();
    expect(vm.viewMode, ScheduleViewMode.week);
    await tester.tapAt(const Offset(5, 5)); // dismiss the detail sheet
    await tester.pumpAndSettle();

    await tapBlank();
    expect(vm.viewMode, ScheduleViewMode.semester);
    await tapBlank();
    expect(vm.viewMode, ScheduleViewMode.day);
    await tapBlank();
    expect(vm.viewMode, ScheduleViewMode.week);
  });

  testWidgets('Liquid Glass toggle, 10 palettes, and ScheduleGrid glass mode work cleanly', (
    tester,
  ) async {
    expect(CourseColorSets.all.length, greaterThanOrEqualTo(10));
    for (final palette in CourseColorSets.all) {
      expect(palette.colors.length, greaterThanOrEqualTo(8));
    }

    SharedPreferences.setMockInitialValues({});
    final controller = await AppController.create(loadAssets: false);
    addTearDown(controller.dispose);
    controller.loginViewModel.setAuthenticatedForTest(true);
    await controller.scheduleViewModel.addCustomCourse(
      CourseBlockData(
        id: 'glass_c1',
        name: '编译原理',
        weekday: ScheduleTimeFormat.nowBeijing().weekday,
        startSection: 2,
        endSection: 3,
        weekSpec: WeekSpec.parse('1-20(周)'),
        classroom: 'Ⅳ-A303',
        isCustom: true,
      ),
    );

    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();

    final settingsScroll = find.descendant(
      of: find.byType(ListView).last,
      matching: find.byType(Scrollable),
    ).first;
    await tester.scrollUntilVisible(
      find.text('液态玻璃效果'),
      200,
      scrollable: settingsScroll,
    );
    await tester.pumpAndSettle();
    expect(controller.settingsViewModel.settings.liquidGlass, isTrue);
    await tester.tap(find.text('液态玻璃效果'));
    await tester.pumpAndSettle();
    expect(controller.settingsViewModel.settings.liquidGlass, isFalse);
    await tester.tap(find.text('液态玻璃效果'));
    await tester.pumpAndSettle();
    expect(controller.settingsViewModel.settings.liquidGlass, isTrue);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('color_set_dropdown')),
      -200,
      scrollable: settingsScroll,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('color_set_dropdown')), findsOneWidget);
    expect(find.text('樱花粉雾'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('color_set_dropdown')));
    await tester.pumpAndSettle();
    expect(find.text('樱花粉雾'), findsOneWidget);
    expect(find.text('日落琥珀'), findsOneWidget);

    await tester.tap(find.text('樱花粉雾'));
    await tester.pumpAndSettle();
    expect(controller.settingsViewModel.settings.colorSetId, 'sakura_mist');
    expect(find.text('樱花粉雾'), findsOneWidget);
    expect(find.text('日落琥珀'), findsNothing);

    await tester.tap(find.text('课表'));
    await tester.pumpAndSettle();
    expect(controller.scheduleViewModel.viewMode, ScheduleViewMode.week);
    expect(find.text('编译原理'), findsOneWidget);

    final switcherBtn = find.byKey(const ValueKey('schedule_view_switch_btn'));
    await tester.tap(switcherBtn);
    await tester.pumpAndSettle();
    expect(controller.scheduleViewModel.viewMode, ScheduleViewMode.semester);
    expect(find.text('全学期'), findsOneWidget);

    await tester.tap(switcherBtn);
    await tester.pumpAndSettle();
    expect(controller.scheduleViewModel.viewMode, ScheduleViewMode.day);
    expect(find.text('编译原理'), findsWidgets);

    await tester.tap(find.text('成绩'));
    await tester.pumpAndSettle();
    expect(find.text('成绩与绩点'), findsOneWidget);

    await tester.tap(find.text('功能'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('exam_overview_card')));
    await tester.pumpAndSettle();
    expect(find.text('考试倒计时'), findsOneWidget);
    await tester.tap(find.byType(BackButton).last);
    await tester.pumpAndSettle();
    expect(find.text('校园功能'), findsOneWidget);
    expect(find.text('校园地图'), findsOneWidget);
    expect(find.text('失物招领'), findsOneWidget);

    await tester.ensureVisible(find.text('空教室查询'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('空教室查询'));
    await tester.pumpAndSettle();
    expect(find.text('孝陵卫'), findsOneWidget);
    expect(find.text('江阴校区'), findsOneWidget);
    expect(find.text('现在'), findsOneWidget);
    expect(find.text('今天'), findsOneWidget);
    expect(find.text('明天'), findsOneWidget);
    await tester.tap(find.byType(BackButton).last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('失物招领'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('失物招领'));
    await tester.pumpAndSettle();
    expect(find.text('招领（捡到）'), findsOneWidget);
    expect(find.text('失物（寻物）'), findsOneWidget);
    await tester.tap(find.byType(BackButton).last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('校历查询'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('校历查询'));
    await tester.pumpAndSettle();
    expect(find.text('月历视图'), findsOneWidget);
    expect(find.text('学期周历'), findsOneWidget);
    await tester.tap(find.byType(BackButton).last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('校园地图'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('校园地图'));
    await tester.pumpAndSettle();
    expect(find.text('南京校区'), findsOneWidget);
    expect(find.text('江阴校区'), findsOneWidget);
    await tester.tap(find.byType(BackButton).last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('教务同步与本地备份'),
      -250,
      scrollable: settingsScroll,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('教务同步与本地备份'));
    await tester.pumpAndSettle();
    expect(find.text('导入课表'), findsOneWidget);
  });

  testWidgets(
    'ScoresPage groups semesters, shows NJUST grade scale sheet, and opens detail sheet',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);

      await controller.scoresViewModel.setScores(const [
        ScoreEntry(
          id: 's1',
          semester: '2025-2026-2',
          courseCode: 'CS201',
          courseName: '计算机组成原理',
          scoreText: '92',
          credit: 4.0,
          courseAttribute: '必修',
          courseNature: '专业核心课',
          examType: '正常考试',
        ),
        ScoreEntry(
          id: 's2',
          semester: '2025-2026-1',
          courseCode: 'EE105',
          courseName: '电子工艺实习',
          scoreText: '良',
          credit: 2.0,
          courseAttribute: '必修',
          examType: '正常考试',
        ),
        ScoreEntry(
          id: 's3',
          semester: '2025-2026-1',
          courseCode: 'PE001',
          courseName: '体育俱乐部',
          scoreText: '通过',
          credit: 1.0,
          courseAttribute: '选修',
        ),
      ]);

      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(home: ScoresPage()),
        ),
      );
      await tester.pumpAndSettle();

      controller.scoresViewModel
        ..toggleSemesterCollapsed('2025-2026-2')
        ..toggleSemesterCollapsed('2025-2026-1');
      await tester.pumpAndSettle();

      // Verifies semester grouping headers and single non-duplicated score display.
      expect(find.text('成绩与绩点'), findsOneWidget);
      expect(find.text('2025-2026-2'), findsWidgets);
      expect(find.text('计算机组成原理'), findsOneWidget);
      expect(find.text('通过门数'), findsOneWidget);
      expect(find.text('3/3'), findsOneWidget);

      final listScroll = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('计学分·不计均分'),
        200,
        scrollable: listScroll,
      );
      await tester.pumpAndSettle();
      expect(find.text('2025-2026-1'), findsWidgets);
      expect(find.text('折合 80分'), findsOneWidget);
      expect(find.text('计学分·不计均分'), findsOneWidget);

      // Search filters to matching course only.
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('scores_search_field')),
        -250,
        scrollable: listScroll,
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('scores_search_field')),
        '组成',
      );
      await tester.pumpAndSettle();
      expect(find.text('计算机组成原理'), findsOneWidget);
      expect(find.text('电子工艺实习'), findsNothing);

      // Clear filter via reset chip.
      await tester.tap(find.text('重置筛选'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('电子工艺实习'),
        200,
        scrollable: listScroll,
      );
      await tester.pumpAndSettle();
      expect(find.text('电子工艺实习'), findsOneWidget);

      // Scroll back up to open course detail bottom sheet.
      await tester.scrollUntilVisible(
        find.text('计算机组成原理'),
        -200,
        scrollable: listScroll,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('计算机组成原理'));
      await tester.pumpAndSettle();
      expect(find.text('课程学分绩点'), findsOneWidget);
      expect(find.text('16.00（学分 × 绩点）'), findsOneWidget);
      await tester.tap(find.text('查看南理工换算标准'));
      await tester.pumpAndSettle();

      // NJUST grade conversion sheet opens.
      expect(find.text('南理工成绩等级与绩点换算'), findsOneWidget);
      expect(find.text('优 / 优秀 (A)'), findsOneWidget);
      expect(find.text('五级中位 (优95/良85)'), findsNothing);
    },
  );

  testWidgets(
    'SettingsPage account & sync subtitles and student id stay on a single line at 360px width',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'njust_student_id': '924106840313',
      });
      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(home: SettingsPage()),
        ),
      );
      await tester.pumpAndSettle();

      const singleLineLabels = [
        '学号：924106840313',
        '点击上传自定义头像',
        '同步教务数据、导入导出备份',
        '桌面课程卡片、课前与考前提醒',
      ];
      for (final label in singleLineLabels) {
        final finder = find.text(label);
        expect(finder, findsOneWidget);
        final renderObj = tester.renderObject<RenderParagraph>(finder);
        expect(
          renderObj.didExceedMaxLines,
          isFalse,
          reason: '$label should fit on 1 line without ellipsis',
        );
        final boxes = renderObj.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: label.length),
        );
        final distinctLines = boxes.map((b) => b.top.round()).toSet();
        expect(
          distinctLines.length,
          1,
          reason: '$label wrapped into ${distinctLines.length} lines',
        );
      }
    },
  );
}
