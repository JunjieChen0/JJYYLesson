import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/degree_plan.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/repositories/degree_plan_repository.dart';
import 'package:njust_schedule/services/demo_mode_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/views/scores_page.dart';
import 'package:njust_schedule/widgets/degree_plan_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_degree_plan_site.dart';

void main() {
  const repository = DegreePlanRepository();
  late FakeDegreePlanSite site;
  late NjustSession session;
  late AppController controller;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    site = FakeDegreePlanSite();
    session = NjustSession(client: site.client);
  });

  Future<void> open(
    WidgetTester tester, {
    bool signedIn = true,
    Size size = const Size(400, 2400),
    double textScale = 1,
    Widget home = const Scaffold(body: DegreePlanView()),
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    controller = await AppController.create(
      loadAssets: false,
      session: session,
      enableAutoUpdateCheck: false,
      enableOnboardingGate: false,
    );
    addTearDown(controller.dispose);
    await controller.scoresViewModel.replaceAll(cetScores: const [], scores: [
      const ScoreEntry(
        id: '1',
        semester: '2025-2026-1',
        courseCode: 'A1',
        courseName: '甲',
        scoreText: '90',
        credit: 2.5,
      ),
    ]);
    if (signedIn) {
      session.cookieJar.saveFromResponse(
        Uri.parse('https://ids.njust.edu.cn/authserver/login'),
        {'set-cookie': 'OTHER=x; Path=/authserver'},
      );
    }
    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: home,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the tab at the top of the scores page opens the plan', (
    tester,
  ) async {
    await open(tester, signedIn: false, home: const ScoresPage());
    await tester.tap(find.text('培养方案'));
    await tester.pumpAndSettle();
    expect(find.text('登录统一认证后即可查看你的培养方案'), findsOneWidget);
    expect(site.queries, isEmpty);
  });

  testWidgets('shows progress and keeps the plan on the device', (
    tester,
  ) async {
    site.courses = [
      planRow('A1', '甲', nature: '专业核心课'),
      planRow('A2', '乙', nature: '专业核心课'),
      planRow('E1', '丙', nature: '专业选修课', attribute: '任选'),
      planRow('N1', '丁', nature: ''),
    ];
    await open(tester);
    expect(find.text('33.3%'), findsOneWidget);
    expect(find.text('1/3 门 · 2.5/7.5 学分'), findsOneWidget);
    expect(find.text('专业核心课'), findsOneWidget);
    expect(find.text('未分类'), findsOneWidget);
    expect(find.text('学位课平均绩点 3.61（教务数据）'), findsOneWidget);
    // The made-up site counts 113.1 credits.
    expect(find.textContaining('请以教务为准'), findsOneWidget);
    final kept = await repository.loadPlan('');
    expect(kept!.courses, hasLength(4));

    // The next time it needs no network, nor a sign-in.
    site.queries.clear();
    session.cookieJar.clear();
    await tester.pumpWidget(const SizedBox());
    await open(tester, signedIn: false);
    expect(find.text('33.3%'), findsOneWidget);
    expect(site.queries, isEmpty);
  });

  testWidgets('courses can be grouped, filtered and searched', (tester) async {
    site.courses = [
      planRow('A1', '甲课', nature: '专业教育课'),
      planRow('E1', '乙课', nature: '专业选修课', attribute: '任选'),
    ];
    await open(tester);
    expect(find.text('甲课'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('plan_group_2025-2026-1')));
    await tester.pumpAndSettle();
    expect(find.text('甲课'), findsOneWidget);
    // An elective not taken is an offer, not a gap.
    expect(find.text('可选'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, '已通过'));
    await tester.pumpAndSettle();
    expect(find.text('乙课'), findsNothing);
    await tester.tap(find.widgetWithText(FilterChip, '已通过'));
    await tester.enterText(find.byKey(const ValueKey('plan_search')), 'e1');
    await tester.pumpAndSettle();
    expect(find.text('甲课'), findsNothing);
    expect(find.text('乙课'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('plan_search')), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('没有符合条件的课程'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('plan_search')), '');
    await tester.tap(find.widgetWithText(ChoiceChip, '按课程性质'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('plan_group_专业选修课')),
      findsOneWidget,
    );
  });

  testWidgets('required elective credits are entered and kept', (
    tester,
  ) async {
    site.courses = [
      planRow('A1', '甲', nature: '专业选修课', attribute: '任选'),
    ];
    await open(tester);
    expect(find.text('2.5 学分'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('plan_goals')));
    await tester.pumpAndSettle();
    final major = find.byKey(const ValueKey('plan_goal_major'));
    await tester.enterText(major, '999');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(find.text('请填 0 到 200 之间的数'), findsOneWidget);
    await tester.enterText(major, '10');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(find.text('2.5/10 学分 · 还差 7.5'), findsOneWidget);
    expect((await repository.loadGoals('')).major, 10);
  });

  testWidgets('an empty plan is explained', (tester) async {
    site.courses = [];
    await open(tester);
    expect(find.text('教务系统里暂时没有你的培养方案'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows a failure and reads again', (tester) async {
    site.listHtml = '<html><body>dataList</body></html>';
    await open(tester);
    expect(find.text('培养方案读取失败，请稍后重试'), findsOneWidget);
    site.listHtml = null;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('100.0%'), findsOneWidget);
  });

  testWidgets('a failed update keeps what was shown', (tester) async {
    await open(tester);
    site.listHtml = '<html><body>dataList</body></html>';
    await tester.tap(find.byKey(const ValueKey('plan_reload')));
    await tester.pumpAndSettle();
    expect(find.text('培养方案读取失败，请稍后重试'), findsOneWidget);
    expect(find.text('100.0%'), findsOneWidget);
  });

  testWidgets('a new semester reads the plan again', (tester) async {
    await open(tester);
    await repository.savePlan(
      '',
      (await repository.loadPlan(''))!.withSemester('2025-2026-1'),
    );
    site.courses = [planRow('B1', '转专业后', nature: '专业教育课')];
    for (final (semester, code) in [
      ('2025-2026-1', 'A1'),
      ('2025-2026-2', 'B1'),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await controller.scheduleViewModel.setSchedule(
        ScheduleResult(semester: semester, courses: const []),
      );
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(home: Scaffold(body: DegreePlanView())),
        ),
      );
      await tester.pumpAndSettle();
      final kept = (await repository.loadPlan(''))!;
      expect(kept.courses.single.code, code);
      expect(kept.semester, semester);
    }
  });

  testWidgets('logging out and clearing removes the plan', (tester) async {
    await open(tester);
    expect(await repository.loadPlan(''), isNotNull);
    await tester.runAsync(
      () => controller.loginViewModel.logout(clearCachedData: true),
    );
    expect(await repository.loadPlan(''), isNull);
  });

  test('the demo plan fits the demo grades and timetable', () {
    final progress = DegreeProgress.of(
      DemoModeService.demoPlan,
      scores: DemoModeService.buildDemoScores(),
      timetable: DemoModeService.buildDemoSchedule().courses,
    );
    int count(PlanStatus status) =>
        progress.tally((e) => e.status == status).count;
    expect(count(PlanStatus.passed), 10);
    expect(count(PlanStatus.current), 6);
    expect(progress.generalElectives, 2);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    site.courses = [
      planRow('A1', '一门名称特别特别长的专业课程设计与综合实践', nature: '学科前沿领航课'),
      planRow('E1', '乙', nature: '专业选修课', attribute: '限选'),
    ];
    await repository.saveGoals('', const PlanGoals(general: 10, major: 10));
    await open(tester, size: const Size(320, 568), textScale: 1.5);
    for (var i = 0; i < 6; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });
}
