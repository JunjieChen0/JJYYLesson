import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/degree_plan.dart';
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/repositories/degree_plan_repository.dart';
import 'package:njust_schedule/services/degree_plan_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_degree_plan_site.dart';

ScoreEntry _score(
  String code,
  String name, {
  String text = '90',
  double credit = 2,
}) =>
    ScoreEntry(
      id: '$code$text',
      semester: '2025-2026-1',
      courseCode: code,
      courseName: name,
      scoreText: text,
      credit: credit,
    );

CourseBlockData _lesson(String code, String name, {bool isCustom = false}) =>
    CourseBlockData(
      id: code,
      name: name,
      courseCode: code,
      weekday: 1,
      startSection: 1,
      endSection: 2,
      weekSpec: WeekSpec.parse('1-16周'),
      isCustom: isCustom,
    );

PlanCourse _course(
  String code,
  String name, {
  String attribute = '必修',
  String nature = '专业教育课',
  double credits = 2,
}) =>
    PlanCourse(
      term: '2025-2026-1',
      code: code,
      name: name,
      credits: credits,
      attribute: attribute,
      nature: nature,
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('reading', () {
    late FakeDegreePlanSite site;
    late DegreePlanService service;

    setUp(() {
      site = FakeDegreePlanSite();
      service = DegreePlanService(NjustSession(client: site.client));
    });

    test('gives each course the nature under which JWC lists it', () async {
      site.courses = [
        planRow('A1', '甲', nature: '专业核心课'),
        planRow('B1', '乙', nature: '学科前沿领航课', attribute: '任选'),
      ];
      final plan = await service.fetch();
      expect(
        [for (final c in plan.courses) (c.code, c.nature, c.attribute)],
        [('A1', '专业核心课', '必修'), ('B1', '学科前沿领航课', '任选')],
      );
      expect(plan.courses.first.credits, 2.5);
      expect(plan.courses.first.term, '2025-2026-1');
    });

    test('reads all pages of a long list', () async {
      site.courses = [
        for (var i = 0; i < 45; i++) planRow('C$i', '课程$i', nature: '通识教育课'),
      ];
      final plan = await service.fetch();
      expect(plan.courses, hasLength(45));
      expect({for (final c in plan.courses) c.code}, hasLength(45));
    });

    test('keeps courses that JWC lists under no nature', () async {
      site.courses = [
        planRow('A1', '甲', nature: '专业教育课'),
        for (var i = 0; i < 25; i++) planRow('N$i', '无性质$i', nature: ''),
      ];
      final plan = await service.fetch();
      expect(plan.courses, hasLength(26));
      expect(plan.courses.where((c) => c.nature.isEmpty), hasLength(25));
    });

    test('asks for everything only if something is missing', () async {
      site.courses = [
        for (var i = 0; i < 45; i++) planRow('C$i', '课程$i', nature: '通识教育课'),
      ];
      await service.fetch();
      expect(
        site.queries.where((q) => q['kctx']!.isEmpty),
        hasLength(1),
      );
    });

    test('an empty plan is no error', () async {
      site.courses = [];
      expect((await service.fetch()).courses, isEmpty);
    });

    test('a page of another shape is an error', () async {
      site.listHtml = '<html><body><table id="dataList"><tr><th>别的</th></tr>'
          '</table></body></html>';
      await expectLater(service.fetch(), throwsFormatException);
    });

    test('takes only credits and GPA from the audit page', () async {
      final plan = await service.fetch();
      expect(plan.earnedCredits, 113.1);
      expect(plan.degreeGpa, '3.61');
      expect('${plan.toJson()}', isNot(contains('处分')));
      expect('${plan.toJson()}', isNot(contains('测试学生')));
    });

    test('does without the audit page', () async {
      site.auditStatus = 500;
      site.courses = [planRow('A1', '甲', nature: '专业教育课')];
      final plan = await service.fetch();
      expect(plan.courses, hasLength(1));
      expect(plan.earnedCredits, isNull);
    });

    test('an expired session asks to sign in', () async {
      site.isSignedIn = false;
      await expectLater(service.fetch(), throwsA(isA<IdsLoginException>()));
    });
  });

  group('progress', () {
    DegreeProgress progress(
      List<PlanCourse> courses, {
      List<ScoreEntry> scores = const [],
      List<CourseBlockData> timetable = const [],
    }) =>
        DegreeProgress.of(
          DegreePlan(courses: courses),
          scores: scores,
          timetable: timetable,
        );

    PlanStatus status(
      List<ScoreEntry> scores, [
      List<CourseBlockData> timetable = const [],
    ]) =>
        progress([_course('A1', '甲')], scores: scores, timetable: timetable)
            .entries
            .single
            .status;

    test('tells how far a course is', () {
      expect(status([]), PlanStatus.open);
      expect(status([_score('A1', '甲')]), PlanStatus.passed);
      expect(status([_score('A1', '甲', text: '40')]), PlanStatus.failed);
      expect(status([_score('A1', '甲', text: '请评教')]), PlanStatus.current);
      expect(status([_score('A1', '甲', text: '缓考')]), PlanStatus.current);
      expect(status([], [_lesson('A1', '甲')]), PlanStatus.current);
      expect(
        status([], [_lesson('A1', '甲', isCustom: true)]),
        PlanStatus.open,
      );
    });

    test('a course taken again counts once, by its best result', () {
      final failed = _score('A1', '甲', text: '40');
      expect(status([failed, _score('A1', '甲')]), PlanStatus.passed);
      expect(status([failed], [_lesson('A1', '甲')]), PlanStatus.current);
      final outside = progress(const [], scores: [
        _score('X1', '公选', credit: 1),
        _score('X1', '公选', text: '95', credit: 1),
      ]).outside;
      expect((outside.count, outside.credits), (1, 1));
    });

    test('goes by name where the course number differs', () {
      final result = progress(
        [_course('11123301', '高等数学（Ⅰ）', credits: 5)],
        scores: [_score('11123302', '高等数学 (Ⅰ)', credit: 5)],
      );
      expect(result.entries.single.status, PlanStatus.passed);
      expect(result.outside.count, 0);
      expect(result.earnedCredits, 5);
    });

    test('does not guess between two courses of one name', () {
      final result = progress(
        [_course('A1', '专题'), _course('A2', '专题')],
        scores: [_score('A3', '专题')],
      );
      expect(result.entries.map((e) => e.status).toSet(), {PlanStatus.open});
      expect(result.outside.count, 1);
    });

    test('separates required, limited, major and general electives', () {
      final result = progress(
        [
          _course('R1', '必修一', credits: 3),
          _course('R2', '必修二', credits: 4),
          _course('L1', '英语', attribute: '限选', nature: '通识教育课'),
          _course('L2', '英语二', attribute: '限选', nature: '通识教育课'),
          _course('E1', '专选', attribute: '任选', nature: '专业选修课'),
          _course('E2', '交叉', attribute: '任选', nature: '交叉融合课'),
          _course('G1', '通选', attribute: '任选', nature: '通识选修课'),
          _course('J1', '进阶', attribute: '进阶', nature: '进阶课程'),
        ],
        scores: [
          for (final code in ['R1', 'L1', 'E1', 'E2', 'G1', 'J1'])
            _score(code, code),
          _score('X1', '公选', credit: 1),
        ],
      );
      expect(result.ofKind(PlanKind.required).credits, 7);
      expect(result.ofKind(PlanKind.required, PlanStatus.passed).credits, 3);
      expect(result.ofKind(PlanKind.limited, PlanStatus.passed).count, 1);
      expect(result.majorElectives, 4);
      expect(result.generalElectives, 3);
      expect(result.earnedCredits, 14);
    });
  });

  group('on the device', () {
    const repository = DegreePlanRepository();
    final plan = DegreePlan(
      courses: [_course('A1', '甲', credits: 2.5)],
      earnedCredits: 12.5,
      degreeGpa: '3.5',
      semester: '2025-2026-1',
    );

    test('plan and goals are kept for each account', () async {
      await repository.savePlan('1', plan);
      await repository.saveGoals('1', const PlanGoals(general: 10, major: 8.5));
      final kept = await repository.loadPlan('1');
      expect(kept?.toJson(), plan.toJson());
      expect((await repository.loadGoals('1')).major, 8.5);
      expect(await repository.loadPlan('2'), isNull);
      expect((await repository.loadGoals('2')).general, isNull);
    });

    test('clearing removes both', () async {
      await repository.savePlan('1', plan);
      await repository.saveGoals('1', const PlanGoals(general: 10));
      await repository.clear('1');
      expect(await repository.loadPlan('1'), isNull);
      expect((await repository.loadGoals('1')).general, isNull);
    });

    test('damaged data counts as none', () async {
      SharedPreferences.setMockInitialValues({
        'njust_degree_plan_v1_1': '{"courses":',
        'njust_degree_goals_v1_1': '[]',
      });
      expect(await repository.loadPlan('1'), isNull);
      expect((await repository.loadGoals('1')).general, isNull);
    });
  });
}
