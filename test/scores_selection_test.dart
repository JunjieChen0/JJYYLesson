import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/course_category_catalog.dart';
import 'package:njust_schedule/models/curriculum_progress.dart';
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/services/curriculum_progress_service.dart';
import 'package:njust_schedule/views/scores_page.dart';
import 'package:njust_schedule/viewmodels/scores_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

ScoreEntry _entry(
  String name, {
  String attribute = '必修',
  String nature = '专业教育课',
  String score = '90',
  String semester = '2025-2026-1',
  bool? included,
}) =>
    ScoreEntry(
      id: 'id_$name',
      semester: semester,
      courseCode: 'code_$name',
      courseName: name,
      scoreText: score,
      credit: 2,
      courseAttribute: attribute,
      courseNature: nature,
      included: included,
    );

final _major = _entry('专业课');
final _elective =
    _entry('公选课', attribute: '任选', nature: '通识教育选修课', score: '60');

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('only general electives start unticked', () {
    // Pairs as shown on the real transcript page.
    const cases = {
      ('任选', '通识教育选修课'): false,
      ('计划外', '通识教育选修课'): false,
      ('任选', '通识选修课'): false,
      ('任选', '公共选修课'): false,
      ('任选', '专业选修课'): true,
      ('任选', '交叉融合课'): true,
      ('限选', '通识教育课'): true,
      ('必修', '通识教育课'): true,
      ('必修', '通识教育基础课'): true,
      ('必修', '学科教育课'): true,
      ('必修', ''): true,
    };
    cases.forEach((labels, ticked) {
      final (attribute, nature) = labels;
      expect(
        _entry('x', attribute: attribute, nature: nature).included,
        ticked,
        reason: '$attribute $nature',
      );
    });
  });

  test('ticks change GPA and average but never credits', () {
    final summary = GpaCalculator.compute([_major, _elective]);
    expect(summary.weightedAverage, 90);
    expect(summary.gpa4Scale, 4);
    expect(summary.passedCredits, 4);
    expect(summary.passedCount, 2);

    final progress = CurriculumProgressService.compute(
      scores: [_major, _elective],
      currentCourses: const [],
      catalog: CourseCategoryCatalog.empty,
      targets: const CurriculumTargetConfig(),
    );
    expect(progress.completedTotalCredits, 4);
  });

  test('ticks made by the user survive a sync in both directions', () {
    final merged = ScoreEntry.carryOverInclusion(
      [_major.copyWith(included: false), _elective.copyWith(included: true)],
      [_major, _elective, _entry('新课')],
    );
    expect(merged.map((s) => s.included), [false, true, true]);
  });

  test('older saved grades get the new default, keeping real exclusions', () {
    ScoreEntry fromOld(ScoreEntry e, bool included) => ScoreEntry.fromJson(
          {...e.toJson(), 'included': included}..remove('userIncluded'),
        );
    expect(fromOld(_elective, true).included, isFalse);
    expect(fromOld(_major, true).included, isTrue);
    expect(fromOld(_major, false).included, isFalse);

    final ticked = _elective.copyWith(included: true);
    expect(ScoreEntry.fromJson(ticked.toJson()).included, isTrue);
  });

  testWidgets('semesters start collapsed and each course can be ticked', (
    tester,
  ) async {
    final controller = await AppController.create(loadAssets: false);
    addTearDown(controller.dispose);
    final vm = controller.scoresViewModel;
    await vm.setScores([
      _major,
      _elective,
      _entry('旧课', semester: '2024-2025-2'),
    ]);
    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: const MaterialApp(home: ScoresPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('模拟'), findsNothing);
    expect(find.text('专业课'), findsNothing);
    expect(find.text('旧课'), findsNothing);

    // The last match is the section header; the first is the filter chip.
    await tester.tap(find.text('2025-2026-1').last);
    await tester.pumpAndSettle();
    expect(find.text('专业课'), findsOneWidget);
    expect(find.text('旧课'), findsNothing);

    final box = find.byKey(const ValueKey('score_include_id_公选课'));
    await tester.scrollUntilVisible(
      box,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(box).value, isFalse);
    await tester.tap(box);
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(box).value, isTrue);
    expect(
      vm.baseScores.firstWhere((s) => s.courseName == '公选课').included,
      isTrue,
    );
  });

  test('search and filters reveal collapsed semesters', () async {
    final controller = await AppController.create(loadAssets: false);
    addTearDown(controller.dispose);
    final vm = controller.scoresViewModel;
    await vm.setScores([_major]);
    expect(vm.isSemesterCollapsed('2025-2026-1'), isTrue);
    vm.setSearchQuery('专业');
    expect(vm.isSemesterCollapsed('2025-2026-1'), isFalse);
    vm.setSearchQuery('');
    vm.setAttributeFilter(ScoreAttributeFilter.requiredCourse);
    expect(vm.isSemesterCollapsed('2025-2026-1'), isFalse);
  });
}
