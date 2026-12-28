import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/l10n/l10n.dart';
import 'package:njust_schedule/models/course_adjustment.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/services/peer_schedule_codec.dart';
import 'package:njust_schedule/views/campus_portal_page.dart';
import 'package:njust_schedule/views/features_page.dart';
import 'package:njust_schedule/views/peer_schedule_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final scale in [1.0, 1.5]) {
    testWidgets('the text on every card is shown in full (font ×$scale)', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(375, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: MaterialApp(
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: const [Locale('zh', 'CN')],
            home: MediaQuery.withClampedTextScaling(
              minScaleFactor: scale,
              maxScaleFactor: scale,
              child: const FeaturesPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final text in ['二维码扫码或口令查共同空闲', 'WebVPN链接转换与双校区黄页']) {
        final paragraph =
            tester.renderObject<RenderParagraph>(find.text(text));
        expect(
          paragraph.size.height,
          greaterThanOrEqualTo(
            paragraph.getMaxIntrinsicHeight(paragraph.size.width),
          ),
          reason: text,
        );
      }
    });
  }

  testWidgets(
    'FeaturesPage displays all 9 toolbox cards with strictly identical dimensions in Material and Liquid Glass modes',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(home: FeaturesPage()),
        ),
      );
      await tester.pumpAndSettle();

      const cardKeys = [
        ValueKey('feature_card_map'),
        ValueKey('feature_card_calendar'),
        ValueKey('feature_card_classroom'),
        ValueKey('feature_card_lost_found'),
        ValueKey('feature_card_peer_schedule'),
        ValueKey('feature_card_xg'),
        ValueKey('feature_card_pan'),
        ValueKey('feature_card_campus_portal'),
        ValueKey('feature_card_teacher_course'),
        ValueKey('feature_card_library'),
        ValueKey('feature_card_jobs'),
        ValueKey('feature_card_consulting'),
        ValueKey('feature_card_notices'),
        ValueKey('feature_card_tutors'),
        ValueKey('feature_card_evaluation'),
        ValueKey('feature_card_agenda'),
        ValueKey('feature_card_widgets'),
      ];

      final materialSizes = <Size>[
        for (final key in cardKeys) tester.getSize(find.byKey(key)),
      ];
      final firstMatSize = materialSizes.first;
      expect(firstMatSize.width, greaterThan(140));
      expect(firstMatSize.height, closeTo(122.0, 0.01));
      for (final sz in materialSizes) {
        expect(sz.width, closeTo(firstMatSize.width, 0.01));
        expect(sz.height, closeTo(firstMatSize.height, 0.01));
      }

      // Toggle Liquid Glass ON and re-verify uniform sizes without overflow.
      await controller.settingsViewModel.update(
        controller.settingsViewModel.settings.copyWith(liquidGlass: true),
      );
      await tester.pumpAndSettle();

      final glassSizes = <Size>[
        for (final key in cardKeys) tester.getSize(find.byKey(key)),
      ];
      for (final sz in glassSizes) {
        expect(sz.width, closeTo(firstMatSize.width, 0.01));
        expect(sz.height, closeTo(firstMatSize.height, 0.01));
      }
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'PeerScheduleCodec encodes/decodes tokens with adjustments, privacy stripping, and free big sections',
    () {
      final courses = [
        CourseBlockData(
          id: 'c1',
          name: '计算机组成原理',
          classroom: 'Ⅳ-A201',
          weekday: 1,
          startSection: 1,
          endSection: 3,
          weekSpec: WeekSpec.parse('1-8(周)'),
        ),
      ];
      final adjustments = [
        const CourseAdjustment(
          id: 'adj1',
          courseId: 'c1',
          courseName: '计算机组成原理',
          kind: CourseAdjustmentKind.cancel,
          fromWeek: 3,
        ),
        const CourseAdjustment(
          id: 'adj2',
          courseId: 'c1',
          courseName: '计算机组成原理',
          kind: CourseAdjustmentKind.move,
          fromWeek: 4,
          toWeek: 4,
          newWeekday: 2,
          newStartSection: 4,
          newEndSection: 5,
          newClassroom: 'Ⅱ-B102',
        ),
      ];

      // Full share token embedded in noisy WeChat text.
      final fullToken = PeerScheduleCodec.encodeFromSchedule(
        nickname: '张三',
        semester: '2026-2027-1',
        baseCourses: courses,
        adjustments: adjustments,
        totalWeeks: 10,
        privacyOnly: false,
      );
      final chatText = PeerScheduleCodec.formatShareMessage(
        nickname: '张三',
        token: fullToken,
        privacyOnly: false,
      );
      final decodedFull = PeerScheduleCodec.decode(chatText);
      expect(decodedFull.nickname, '张三');
      expect(decodedFull.privacyOnly, isFalse);
      // Week 2: Mon 1-3 busy. Week 3: cancelled -> free. Week 4: moved to Tue 4-5.
      expect(decodedFull.busyAt(week: 2, weekday: 1, section: 2).single.courseName, '计算机组成原理');
      expect(decodedFull.busyAt(week: 3, weekday: 1, section: 2), isEmpty);
      expect(decodedFull.busyAt(week: 4, weekday: 1, section: 2), isEmpty);
      expect(decodedFull.busyAt(week: 4, weekday: 2, section: 4).single.classroom, 'Ⅱ-B102');

      // Privacy mode hides course name & classroom while keeping busy slots exact.
      final privToken = PeerScheduleCodec.encodeFromSchedule(
        nickname: '李四',
        semester: '2026-2027-1',
        baseCourses: courses,
        totalWeeks: 10,
        privacyOnly: true,
      );
      final decodedPriv = PeerScheduleCodec.decode(privToken);
      expect(decodedPriv.privacyOnly, isTrue);
      final privBusy = decodedPriv.busyAt(week: 2, weekday: 1, section: 1);
      expect(privBusy, hasLength(1));
      expect(privBusy.single.courseName, isEmpty);
      expect(privBusy.single.classroom, isEmpty);

      final freeMonWeek2 = PeerScheduleCodec.findAllFreeBigSections(
        week: 2,
        activeProfiles: [decodedFull, decodedPriv],
        weekdays: const [1],
      );
      // Period 1 (sections 1-3) is busy; periods 2..5 (indices 2..5) are free.
      expect(freeMonWeek2.map((e) => e.period.index).toList(), [2, 3, 4, 5]);
    },
  );

  testWidgets(
    'PeerSchedulePage and CampusPortalPage interactive flows work cleanly at 360px',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);

      // Set self schedule: Monday 1-2 busy.
      await controller.scheduleViewModel.setSchedule(
        ScheduleResult(
          semester: '2026-2027-1',
          courses: [
            CourseBlockData(
              id: 'self1',
              name: '高等数学',
              classroom: 'Ⅰ-101',
              weekday: 1,
              startSection: 1,
              endSection: 2,
              weekSpec: WeekSpec.parse('1-20(周)'),
            ),
          ],
        ),
      );

      // Build friend token: Tuesday 1-2 busy.
      final friendToken = PeerScheduleCodec.encodeFromSchedule(
        nickname: '王五',
        semester: '2026-2027-1',
        baseCourses: [
          CourseBlockData(
            id: 'f1',
            name: '大学英语',
            classroom: '外语楼302',
            weekday: 2,
            startSection: 1,
            endSection: 2,
            weekSpec: WeekSpec.parse('1-20(周)'),
          ),
        ],
        totalWeeks: 20,
      );

      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(home: PeerSchedulePage()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('peer_add_chip')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('peer_import_text_field')),
        friendToken,
      );
      await tester.tap(find.byKey(const ValueKey('peer_import_confirm_btn')));
      await tester.pumpAndSettle();

      expect(find.text('王五'), findsOneWidget);
      expect(find.text('对比成员 (2人已参与)'), findsOneWidget);

      // Monday sec 1 has 1 free out of 2 -> '1/2'.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('peer_cell_1_1')),
          matching: find.text('1/2'),
        ),
        findsOneWidget,
      );

      // Tap Monday sec 1 cell to open free/busy detail sheet.
      await tester.tap(find.byKey(const ValueKey('peer_cell_1_1')));
      await tester.pumpAndSettle();
      expect(find.text('空闲成员 (1/2)'), findsOneWidget);
      expect(find.textContaining('高等数学'), findsOneWidget);

      // Dismiss bottom sheet before switching to CampusPortalPage.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Switch to CampusPortalPage and verify WebVPN converter + phone directory.
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(
            key: ValueKey('portal_test_app'),
            home: CampusPortalPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('portal_webvpn_input')),
        'bkjw.njust.edu.cn',
      );
      await tester.pumpAndSettle();
      final forward = CampusPortalPage.convertCampusUrl('bkjw.njust.edu.cn');
      expect(forward, isNotNull);
      expect(forward!.outputUrl, startsWith('https://webvpn.njust.edu.cn/https/'));
      expect(find.text('已生成校外免客户端 WebVPN 链接'), findsOneWidget);

      final reversed = CampusPortalPage.convertCampusUrl(forward.outputUrl);
      expect(reversed?.isUnwrapped, isTrue);
      expect(reversed?.outputUrl, startsWith('https://bkjw.njust.edu.cn'));

      // Switch to phone directory segment and search 保卫 & 江阴.
      await tester.tap(find.text('双校区电话黄页'));
      await tester.pumpAndSettle();
      expect(find.textContaining('025-84315110'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('portal_phone_search')),
        '江阴',
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('0510-82185233'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
