import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/campus_vector_map.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/views/campus_map_page.dart';
import 'package:njust_schedule/widgets/campus_vector_map_canvas.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<CampusVectorBundle> _loadRealVectorBundle(WidgetTester tester) async {
  final parsed = await tester.runAsync(() async {
    final data = await rootBundle.load('assets/maps/campus_vector_data.json');
    final raw = utf8.decode(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    return CampusVectorBundle.fromJsonString(raw);
  });
  return parsed!;
}

void main() {
  testWidgets(
    'Campus vector JSON loads Nanjing & Jiangyin maps with shorthand search and classroom matching',
    (tester) async {
      final bundle = await _loadRealVectorBundle(tester);
      expect(bundle.campuses.length, 2);

      final nj = bundle.campuses.firstWhere((c) => c.id == 'nanjing');
      final jy = bundle.campuses.firstWhere((c) => c.id == 'jiangyin');

      expect(nj.boundaries, isNotEmpty);
      expect(nj.roads, isNotEmpty);
      expect(nj.roads.any((r) => r.kind == 'trail'), isTrue);
      expect(nj.buildings.length, greaterThan(100));
      expect(nj.pois.length, 175);

      expect(jy.boundaries, isNotEmpty);
      expect(jy.roads, isNotEmpty);
      expect(jy.buildings.length, greaterThan(50));
      expect(jy.pois.length, 80);

      // Both maps share the official images' pixel space; every landmark and
      // building link must be valid within it.
      for (final campus in [nj, jy]) {
        final ids = campus.pois.map((p) => p.id).toSet();
        expect(ids.length, campus.pois.length, reason: '${campus.id} poi ids unique');
        for (final poi in campus.pois) {
          expect(poi.position.dx, inInclusiveRange(0, campus.width), reason: poi.id);
          expect(poi.position.dy, inInclusiveRange(0, campus.height), reason: poi.id);
          expect(poi.aliases.contains(poi.name), isFalse, reason: '${poi.id} self alias');
        }
        for (final b in campus.buildings) {
          if (b.poiId != null) {
            expect(campus.poiById(b.poiId), isNotNull, reason: b.id);
          }
        }
      }
      final linkedNjPoiIds = {
        for (final b in nj.buildings)
          if (b.poiId != null) b.poiId!,
      };
      for (final cutPid in [
        'nj_dianguang',
        'nj_physics',
        'nj_auto',
        'nj_cs',
        'nj_zhizhen',
        'nj_keji_hall',
        'nj_pool',
        'nj_substation',
        'nj_dorm_8',
      ]) {
        expect(linkedNjPoiIds.contains(cutPid), isTrue, reason: cutPid);
      }
      expect(nj.areas.any((a) => a.kind == 'road'), isTrue);
      for (final name in ['明苑美食广场', '星苑美食广场', '二十九舍', '6号门', '计算机科学与工程学院']) {
        expect(nj.searchPois(name), isNotEmpty, reason: name);
      }
      for (final name in ['学生宿舍10A', '芙蓉苑食堂', '诚意楼', '教师公寓03', '东北门']) {
        expect(jy.searchPois(name), isNotEmpty, reason: name);
      }

      final sgMatches = nj.searchPois('四工');
      expect(sgMatches.any((p) => p.name.contains('第四教学楼')), isTrue);

      final gwMatches = jy.searchPois('格物');
      expect(gwMatches.any((p) => p.name.contains('格物楼')), isTrue);

      final njCourses = [
          CourseBlockData(
            id: 'c1',
            name: '编译原理',
            weekday: 1,
            startSection: 1,
            endSection: 2,
            weekSpec: WeekSpec.parse('1-16(周)'),
            classroom: 'Ⅳ-A303',
          ),
          CourseBlockData(
            id: 'c_intl',
            name: '学术写作',
            weekday: 2,
            startSection: 3,
            endSection: 4,
            weekSpec: WeekSpec.parse('1-16(周)'),
            classroom: '国际教育学院201',
          ),
          CourseBlockData(
            id: 'c_qxs',
            name: '荣誉研讨',
            weekday: 3,
            startSection: 5,
            endSection: 6,
            weekSpec: WeekSpec.parse('1-16(周)'),
            classroom: '钱学森学院101',
          ),
      ];
      final njMatched = nj.matchCoursesByPoi(njCourses);
      expect(njMatched['nj_sigong']?.single.name, '编译原理');
      expect(njMatched['nj_intl_edu']?.single.name, '学术写作');
      expect(njMatched['nj_qianxuesen']?.single.name, '荣誉研讨');

      final jyCourses = [
        CourseBlockData(
          id: 'c2',
          name: '线性代数',
          weekday: 2,
          startSection: 3,
          endSection: 4,
          weekSpec: WeekSpec.parse('1-16(周)'),
          classroom: '格物楼A201',
        ),
      ];
      final jyMatched = jy.matchCoursesByPoi(jyCourses);
      expect(jyMatched['jy_gewu']?.single.name, '线性代数');
    },
  );

  testWidgets(
    'CampusMapPage supports vector search, schedule linkage, Jiangyin switch, and raster toggle at 360px',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);

      await controller.scheduleViewModel.setSchedule(
        ScheduleResult(
          semester: '2026-2027-1',
          courses: [
            CourseBlockData(
              id: 'c1',
              name: '编译原理',
              weekday: 1,
              startSection: 1,
              endSection: 2,
              weekSpec: WeekSpec.parse('1-16(周)'),
              classroom: 'Ⅳ-A303',
            ),
          ],
        ),
      );

      final bundle = await _loadRealVectorBundle(tester);

      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: MaterialApp(home: CampusMapPage(initialBundle: bundle)),
        ),
      );
      await tester.pumpAndSettle();

      // Nanjing vector map renders with '我的教室 (1)' chip and search field.
      expect(find.text('南京校区'), findsOneWidget);
      expect(find.text('我的教室 (1)'), findsOneWidget);

      // Verify initial mount fitted map cleanly (zoom badge hidden) and passed real canvasScale < 0.5.
      expect(find.text('1.0x'), findsNothing);
      final customPaint = tester.widgetList<CustomPaint>(find.byType(CustomPaint))
          .firstWhere((cp) => cp.painter is CampusVectorMapPainter);
      final initialPainter = customPaint.painter! as CampusVectorMapPainter;
      expect(initialPainter.canvasScale, lessThan(0.5));
      expect(initialPainter.zoomScale, closeTo(1.0, 0.1));
      expect(initialPainter.labelScaleMultiplier, 1.0);

      // Toggle large-label button ('Aa') and verify multiplier increases to 1.22 cleanly.
      await tester.tap(find.byKey(const ValueKey('campus_map_font_btn')));
      await tester.pumpAndSettle();
      final enlargedPaint = tester.widgetList<CustomPaint>(find.byType(CustomPaint))
          .firstWhere((cp) => cp.painter is CampusVectorMapPainter);
      expect(
        (enlargedPaint.painter! as CampusVectorMapPainter).labelScaleMultiplier,
        closeTo(1.22, 0.01),
      );

      // Search '四工' and tap result to open floating landmark card with matched course.
      await tester.tap(find.byKey(const ValueKey('campus_map_search_field')));
      await tester.enterText(
        find.byKey(const ValueKey('campus_map_search_field')),
        '四工',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('第四教学楼').last);
      await tester.pumpAndSettle();

      expect(find.textContaining('本学期在此上课：编译原理'), findsOneWidget);
      expect(find.text('查空教室'), findsOneWidget);

      // Switch to Jiangyin campus and select 格物楼.
      await tester.tap(find.text('江阴校区'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('campus_map_search_field')));
      await tester.enterText(
        find.byKey(const ValueKey('campus_map_search_field')),
        '格物',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('格物楼 (A/B/C座)').last);
      await tester.pumpAndSettle();

      expect(find.textContaining('格物楼 A/B/C 座'), findsOneWidget);

      // Tap directly on another Jiangyin POI marker in viewport coordinates via InteractiveViewer.
      final viewerBox = tester.renderObject<RenderBox>(
        find.byType(InteractiveViewer),
      );
      final viewer = tester.widget<InteractiveViewer>(
        find.byType(InteractiveViewer),
      );
      final jyLibrary = bundle.campuses
          .firstWhere((c) => c.id == 'jiangyin')
          .pois
          .firstWhere((p) => p.name.contains('图书馆'));
      final matrix = viewer.transformationController!.value;
      final localTap = MatrixUtils.transformPoint(matrix, jyLibrary.position);
      await tester.tapAt(viewerBox.localToGlobal(localTap));
      await tester.pumpAndSettle();
      expect(find.textContaining(jyLibrary.name), findsWidgets);

      // Toggle raster fallback mode cleanly without errors.
      await tester.tap(find.byKey(const ValueKey('campus_map_mode_btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('原版导览图'), findsOneWidget);
    },
  );

  group('opened for a classroom', () {
    Future<void> open(
      WidgetTester tester,
      String classroom, {
      bool inJiangyin = false,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final bundle = await _loadRealVectorBundle(tester);
      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: MaterialApp(
            home: CampusMapPage(
              initialBundle: bundle,
              classroom: classroom,
              classroomInJiangyin: inJiangyin,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    for (final (room, inJiangyin, building) in [
      ('IV-B205', false, '第四教学楼'),
      ('I-106', false, '第一教学楼'),
      ('江阴致理A108', true, '致理楼'),
    ]) {
      testWidgets('$room is found in $building', (tester) async {
        await open(tester, room, inJiangyin: inJiangyin);
        expect(find.text(building), findsWidgets);
        expect(find.byTooltip('关闭详情'), findsOneWidget);
      });
    }

    testWidgets('a room it does not know is reported', (tester) async {
      await open(tester, '专业教室9');
      expect(find.text('地图上没有标出专业教室9'), findsOneWidget);
      expect(find.byTooltip('关闭详情'), findsNothing);
    });
  });

  group('opened from a sports course', () {
    Future<void> open(
      WidgetTester tester, {
      required String venue,
      String otherClassroom = '',
    }) async {
      SharedPreferences.setMockInitialValues({});
      final bundle = await _loadRealVectorBundle(tester);
      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);
      await controller.scheduleViewModel.setSchedule(
        ScheduleResult(
          semester: '2026-2027-1',
          courses: [
            CourseBlockData(
              id: 'other',
              name: '编译原理',
              weekday: 1,
              startSection: 1,
              endSection: 2,
              weekSpec: WeekSpec.parse('1-16(周)'),
              classroom: otherClassroom,
            ),
          ],
        ),
      );
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: MaterialApp(
            home: CampusMapPage(initialBundle: bundle, sportsVenue: venue),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    CampusVectorMapPainter painter(WidgetTester tester) => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<CampusVectorMapPainter>()
        .first;

    testWidgets('it zooms in on the venue', (tester) async {
      await open(tester, venue: '体育中心二楼');
      expect(find.textContaining('承办室内体育课'), findsOneWidget);
      expect(painter(tester).zoomScale, greaterThan(2));
    });

    testWidgets('it does so too when the map still has to load', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(home: CampusMapPage(sportsVenue: '体育中心')),
        ),
      );
      for (var i = 0; i < 40 && find.byType(SegmentedButton<int>).evaluate().isNotEmpty && find.textContaining('承办室内体育课').evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();
      expect(find.textContaining('承办室内体育课'), findsOneWidget);
      expect(painter(tester).zoomScale, greaterThan(2));
    });

    testWidgets('it picks the campus of the other courses', (tester) async {
      await open(tester, venue: '游泳馆', otherClassroom: '格物楼A101');
      expect(find.textContaining('体育馆南侧'), findsOneWidget);
    });

    testWidgets('an unknown venue shows all sports grounds', (tester) async {
      await open(tester, venue: '');
      final sports = tester
          .widgetList<FilterChip>(find.byType(FilterChip))
          .where((chip) => chip.selected);
      expect(sports, hasLength(1));
      expect(tester.takeException(), isNull);
    });
  });
}
