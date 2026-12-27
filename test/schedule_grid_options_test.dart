import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/repositories/settings_repository.dart';
import 'package:njust_schedule/viewmodels/settings_view_model.dart';
import 'package:njust_schedule/widgets/schedule_grid.dart';
import 'package:shared_preferences/shared_preferences.dart';

CourseBlockData _course(String name, {int start = 1, String weeks = '1-16周'}) =>
    CourseBlockData(
      id: name,
      name: name,
      weekday: 1,
      startSection: start,
      endSection: start + 1,
      weekSpec: WeekSpec.parse(weeks),
    );

void main() {
  Future<void> show(
    WidgetTester tester, {
    required List<CourseBlockData> courses,
    Set<String> pinned = const {},
    bool fitsScreen = false,
    bool semester = false,
    bool inactive = false,
    Size size = const Size(390, 760),
    double textScale = 1,
    void Function(List<CourseBlockData>)? onTap,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(
            body: ScheduleGrid(
              courses: courses,
              selectedWeek: 1,
              semesterStartDate: DateTime(2026, 12, 7),
              slotHeight: AppSettings.defaultRowHeightMode.slotHeight,
              showWeekend: true,
              showNonCurrentWeek: inactive,
              showEndTime: true,
              colorSetId: 'default',
              colorOverrides: const {},
              isSemesterOverview: semester,
              pinnedCourses: pinned,
              fitsScreen: fitsScreen,
              onTapCourses: onTap ?? (_) {},
            ),
          ),
        ),
      ),
    );
  }

  group('courses in the same slot', () {
    final first = _course('先上的课');
    final second = _course('后上的课');

    testWidgets('keep their order until one is pinned', (tester) async {
      await show(tester, courses: [first, second]);
      expect(find.text('先上的课'), findsOneWidget);
      expect(find.text('后上的课'), findsNothing);

      late List<CourseBlockData> tapped;
      await show(
        tester,
        courses: [first, second],
        pinned: {second.slotKey},
        onTap: (group) => tapped = group,
      );
      expect(find.text('后上的课'), findsOneWidget);
      expect(find.text('先上的课'), findsNothing);
      expect(find.text('+1'), findsOneWidget);
      await tester.tap(find.text('后上的课'));
      expect(tapped, [second, first]);
    });

    testWidgets('a pinned course not held this week stays below', (
      tester,
    ) async {
      final later = _course('以后的课', weeks: '9-16周');
      await show(
        tester,
        courses: [first, later],
        pinned: {later.slotKey},
        inactive: true,
      );
      expect(find.text('先上的课'), findsOneWidget);
    });

    test('the same course in two rooms, and the last choice wins', () {
      final odd = _course('甲', weeks: '1-8周');
      final even = _course('甲', weeks: '9-16周');
      expect(odd.slotKey, isNot(even.slotKey));
      expect(
        CourseBlockData.pinnedAmong([odd, even], {odd.slotKey, even.slotKey}),
        same(even),
      );
    });

    test('only one of them is pinned at a time, and it is saved', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = SettingsRepository();
      final vm = SettingsViewModel(repository: repository);
      final elsewhere = _course('别处的课', start: 6);
      final slot = [first, second];
      await vm.pinCourse(elsewhere, slot: [elsewhere]);
      await vm.pinCourse(first, slot: slot);
      await vm.pinCourse(second, slot: slot);
      expect(
        (await repository.loadSettings()).pinnedCourses,
        {elsewhere.slotKey, second.slotKey},
      );
      await vm.pinCourse(null, slot: slot);
      expect(
        (await repository.loadSettings()).pinnedCourses,
        {elsewhere.slotKey},
      );
    });
  });

  group('row height', () {
    test('stays compact unless chosen, and the choice is saved', () {
      expect(const AppSettings().rowHeightMode, ScheduleRowHeightMode.compact);
      // Old versions saved values that they did not apply.
      expect(
        AppSettings.fromJson(const {'rowHeightMode': 'standard'}).rowHeightMode,
        ScheduleRowHeightMode.compact,
      );
      for (final mode in ScheduleRowHeightMode.values) {
        final saved = const AppSettings().copyWith(rowHeightMode: mode);
        expect(AppSettings.fromJson(saved.toJson()).rowHeightMode, mode);
      }
    });

    for (final (size, scale) in const [
      (Size(360, 560), 1.0),
      (Size(390, 760), 1.0),
      (Size(390, 760), 1.3),
      (Size(900, 1200), 1.0),
    ]) {
      testWidgets('fits $size at text x$scale', (tester) async {
        await show(
          tester,
          courses: [_course('早课'), _course('晚课', start: 12)],
          fitsScreen: true,
          size: size,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        final scrollable = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        final isTooSmall = size.height < 600 || scale > 1;
        if (!isTooSmall) expect(scrollable.position.maxScrollExtent, 0);
        expect(find.text('晚课'), findsOneWidget);
      });
    }

    testWidgets('fits with a course at noon', (tester) async {
      await show(
        tester,
        courses: [_course('早课'), _course('午课', start: 14)],
        fitsScreen: true,
      );
      expect(tester.takeException(), isNull);
      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(scrollable.position.maxScrollExtent, 0);
    });
  });
}
