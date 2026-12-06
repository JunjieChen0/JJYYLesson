import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/course_category_catalog.dart';
import 'package:njust_schedule/models/course_note.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/models/reminder_settings.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/repositories/course_notes_repository.dart';
import 'package:njust_schedule/repositories/exams_repository.dart';
import 'package:njust_schedule/repositories/schedule_repository.dart';
import 'package:njust_schedule/repositories/scores_repository.dart';
import 'package:njust_schedule/services/background_sync_service.dart';
import 'package:njust_schedule/services/curriculum_progress_service.dart';
import 'package:njust_schedule/services/demo_mode_service.dart';
import 'package:njust_schedule/services/semester_report_service.dart';
import 'package:njust_schedule/services/widget_schedule_evaluator.dart';
import 'package:njust_schedule/views/backup_page.dart';
import 'package:njust_schedule/views/login_page.dart';
import 'package:njust_schedule/views/scores_page.dart';
import 'package:njust_schedule/views/semester_report_page.dart';
import 'package:njust_schedule/widgets/credit_progress_view.dart';
import 'package:njust_schedule/widgets/webdav_backup_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    const sysChannel = MethodChannel('com.junjie.jjyylesson/system_integration');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(sysChannel, (call) async => null);
  });

  group('DemoModeService & LoginPage gate integration', () {
    testWidgets('enters demo mode without credentials and exits cleanly', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final controller = await AppController.create(
        loadAssets: false,
        enableAutoUpdateCheck: false,
        enableOnboardingGate: false,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(home: LoginPage(isGate: true)),
        ),
      );
      await tester.pumpAndSettle();

      final demoBtn = find.byKey(const ValueKey('enter_demo_mode_btn'));
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(demoBtn, findsOneWidget);
      await tester.tap(demoBtn);
      await tester.pumpAndSettle();

      expect(controller.loginViewModel.isAuthenticated, isTrue);
      expect(controller.loginViewModel.isDemoMode, isTrue);
      expect(controller.scheduleViewModel.schedule.courses, isNotEmpty);
      expect(controller.scoresViewModel.baseScores, isNotEmpty);
      expect(controller.scoresViewModel.cetScores, isNotEmpty);
      expect(controller.examsViewModel.allExams, isNotEmpty);

      await controller.loginViewModel.logout(clearCachedData: true);
      expect(controller.loginViewModel.isAuthenticated, isFalse);
      expect(controller.loginViewModel.isDemoMode, isFalse);
      expect(controller.loginViewModel.lastStudentId, isEmpty);
      expect(controller.scheduleViewModel.schedule.courses, isEmpty);
    });

    test('demo mode stays in-memory and preserves existing custom courses and notes on disk', () async {
      final scheduleRepo = ScheduleRepository();
      final notesRepo = CourseNotesRepository();
      await scheduleRepo.saveCustomCourses([
        CourseBlockData(
          id: 'custom_1',
          name: '个人科研讨论',
          weekday: 5,
          startSection: 8,
          endSection: 9,
          weekSpec: WeekSpec.parse('1-16周'),
          isCustom: true,
        ),
      ]);
      await notesRepo.saveNotes({
        '操作系统': const CourseNoteData(
          courseKey: '操作系统',
          noteText: '周四带实验报告',
        ),
      });

      final controller = await AppController.create(
        loadAssets: false,
        enableAutoUpdateCheck: false,
        enableOnboardingGate: false,
      );
      addTearDown(controller.dispose);

      await controller.loginViewModel.enterDemoMode();
      expect(controller.loginViewModel.isDemoMode, isTrue);

      await controller.loginViewModel.logout(clearCachedData: false);
      expect(controller.loginViewModel.isDemoMode, isFalse);

      final persistedCustom = await scheduleRepo.loadCustomCourses();
      final persistedNotes = await notesRepo.loadNotes();
      expect(persistedCustom.length, 1);
      expect(persistedCustom.first.name, '个人科研讨论');
      expect(persistedNotes['操作系统']?.noteText, '周四带实验报告');
    });

    test('edits made while in demo mode never overwrite real data on disk', () async {
      final scheduleRepo = ScheduleRepository();
      final notesRepo = CourseNotesRepository();
      final examsRepo = ExamsRepository();
      final scoresRepo = ScoresRepository();
      final realCustom = CourseBlockData(
        id: 'custom_1',
        name: '个人科研讨论',
        weekday: 5,
        startSection: 8,
        endSection: 9,
        weekSpec: WeekSpec.parse('1-16周'),
        isCustom: true,
      );
      await scheduleRepo.saveCustomCourses([realCustom]);
      await notesRepo.saveNotes({
        '操作系统': const CourseNoteData(
          courseKey: '操作系统',
          noteText: '周四带实验报告',
        ),
      });
      await examsRepo.saveCustomExams([
        ExamEntry(
          id: 'real_exam',
          courseName: '真实自定义考试',
          startDateTime: DateTime(2027, 6, 20, 9),
          endDateTime: DateTime(2027, 6, 20, 11),
          isCustom: true,
        ),
      ]);

      final controller = await AppController.create(
        loadAssets: false,
        enableAutoUpdateCheck: false,
        enableOnboardingGate: false,
      );
      addTearDown(controller.dispose);

      await controller.loginViewModel.enterDemoMode();
      expect(controller.loginViewModel.isDemoMode, isTrue);

      await controller.scheduleViewModel.addCustomCourse(
        realCustom.copyWith(id: 'demo_added', name: '演示新增课程'),
      );
      await controller.courseNotesViewModel.addTodo('高等数学', '演示待办');
      await controller.examsViewModel.addCustomExam(
        ExamEntry(
          id: 'demo_exam',
          courseName: '演示考试',
          startDateTime: DateTime(2027, 6, 21, 9),
          endDateTime: DateTime(2027, 6, 21, 11),
        ),
      );
      await controller.scoresViewModel.addSimulatedScore(
        const ScoreEntry(
          id: 'demo_sim',
          semester: '2025-2026-2',
          courseName: '演示模拟课程',
          scoreText: '95',
          credit: 2.0,
        ),
      );

      // In-memory state reflects the edits during the demo...
      expect(
        controller.scheduleViewModel.customCourses.map((c) => c.name),
        contains('演示新增课程'),
      );

      // ...but nothing reaches disk.
      final diskCustom = await scheduleRepo.loadCustomCourses();
      expect(diskCustom.map((c) => c.name).toList(), ['个人科研讨论']);
      final diskNotes = await notesRepo.loadNotes();
      expect(diskNotes.keys.toList(), ['操作系统']);
      expect(diskNotes['操作系统']?.noteText, '周四带实验报告');
      final diskExams = await examsRepo.loadCustomExams();
      expect(diskExams.map((e) => e.id).toList(), ['real_exam']);
      expect(await scoresRepo.loadSimulatedOverrides(), isEmpty);

      // After leaving the demo, real data is back and persistence resumes.
      await controller.loginViewModel.logout(clearCachedData: false);
      expect(
        controller.scheduleViewModel.customCourses.map((c) => c.name).toList(),
        ['个人科研讨论'],
      );
      await controller.scheduleViewModel.deleteCustomCourse('custom_1');
      expect(await scheduleRepo.loadCustomCourses(), isEmpty);
    });

    testWidgets('backup page blocks import, restore and cloud upload in demo mode', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final controller = await AppController.create(
        loadAssets: false,
        enableAutoUpdateCheck: false,
        enableOnboardingGate: false,
      );
      addTearDown(controller.dispose);

      Future<void> pumpBackup() async {
        await tester.pumpWidget(
          AppScope(
            controller: controller,
            child: const MaterialApp(home: BackupPage()),
          ),
        );
        await tester.pumpAndSettle();
      }

      await controller.loginViewModel.enterDemoMode();
      await pumpBackup();
      expect(find.byKey(const ValueKey('backup_demo_notice')), findsOneWidget);
      expect(find.byType(WebDavBackupCard), findsNothing);

      await controller.loginViewModel.logout();
      await pumpBackup();
      expect(find.byKey(const ValueKey('backup_demo_notice')), findsNothing);
      expect(find.byType(WebDavBackupCard), findsOneWidget);
    });

    testWidgets('editing credit targets in demo mode does not touch saved targets', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final controller = await AppController.create(
        loadAssets: false,
        enableAutoUpdateCheck: false,
        enableOnboardingGate: false,
      );
      addTearDown(controller.dispose);
      await controller.loginViewModel.enterDemoMode();

      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(home: ScoresPage()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('学分进度'));
      await tester.pumpAndSettle();

      tester
          .widget<CreditProgressView>(find.byType(CreditProgressView))
          .onEditTargets();
      await tester.pumpAndSettle();
      await tester.enterText(
        find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextField),
            )
            .first,
        '999',
      );
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();

      final saved = await CurriculumProgressService.loadTargets();
      expect(saved.totalRequiredCredits, isNot(999));
    });

    test('demo data is never pushed to native widgets or reminders', () async {
      var snapshotPushes = 0;
      const sysChannel = MethodChannel('com.junjie.jjyylesson/system_integration');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(sysChannel, (call) async {
        if (call.method == 'syncSnapshot') snapshotPushes++;
        return null;
      });

      final controller = await AppController.create(
        loadAssets: false,
        enableAutoUpdateCheck: false,
        enableOnboardingGate: false,
      );
      addTearDown(controller.dispose);
      await Future<void>.delayed(const Duration(milliseconds: 300));

      await controller.loginViewModel.enterDemoMode();
      snapshotPushes = 0;
      await controller.courseNotesViewModel.addTodo('高等数学', '演示待办');
      await controller.syncNativeWidgetsAndReminders();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(snapshotPushes, 0);

      await controller.loginViewModel.logout(clearCachedData: false);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(snapshotPushes, greaterThan(0));
    });
  });

  group('Foreground reload after headless background sync', () {
    CourseBlockData course(String id, String name) => CourseBlockData(
          id: id,
          name: name,
          weekday: 1,
          startSection: 1,
          endSection: 2,
          weekSpec: WeekSpec.parse('1-16周'),
        );

    test('resume without a new background sync keeps state and selected week', () async {
      final scheduleRepo = ScheduleRepository();
      await scheduleRepo.saveSchedule(
        ScheduleResult(semester: '2025-2026-2', courses: [course('a', '原课程')]),
      );
      final controller = await AppController.create(
        loadAssets: false,
        enableAutoUpdateCheck: false,
        enableOnboardingGate: false,
      );
      addTearDown(controller.dispose);

      controller.scheduleViewModel.selectWeek(12);
      // Disk changes without a background-sync version bump (e.g. foreground write).
      await scheduleRepo.saveSchedule(
        ScheduleResult(semester: '2025-2026-2', courses: [course('b', '磁盘新课程')]),
      );

      await controller.reloadFromDiskAfterBackgroundSync();

      expect(controller.scheduleViewModel.selectedWeek, 12);
      expect(
        controller.scheduleViewModel.schedule.courses.map((c) => c.name),
        ['原课程'],
      );
    });

    test('resume after a background sync reloads data but keeps selected week', () async {
      final scheduleRepo = ScheduleRepository();
      await scheduleRepo.saveSchedule(
        ScheduleResult(semester: '2025-2026-2', courses: [course('a', '原课程')]),
      );
      final controller = await AppController.create(
        loadAssets: false,
        enableAutoUpdateCheck: false,
        enableOnboardingGate: false,
      );
      addTearDown(controller.dispose);

      controller.scheduleViewModel.selectWeek(12);
      controller.scheduleViewModel.selectWeekday(3);
      await scheduleRepo.saveSchedule(
        ScheduleResult(semester: '2025-2026-2', courses: [course('b', '后台同步课程')]),
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        BackgroundSyncService.dataVersionKey,
        DateTime.now().millisecondsSinceEpoch,
      );

      await controller.reloadFromDiskAfterBackgroundSync();

      expect(
        controller.scheduleViewModel.schedule.courses.map((c) => c.name),
        ['后台同步课程'],
      );
      expect(controller.scheduleViewModel.selectedWeek, 12);
      expect(controller.scheduleViewModel.selectedWeekday, 3);
    });
  });

  group('SemesterReportService & 9:16 poster UI', () {
    test('computes hours, 8AM count, latest end time, buildings, busiest day, and GPA', () {
      final schedule = DemoModeService.buildDemoSchedule(now: DateTime(2026, 4, 1));
      final report = SemesterReportService.generate(
        schedule: schedule,
        baseCourses: schedule.courses,
        adjustments: const [],
        totalWeeks: 16,
        scores: const [
          ScoreEntry(
            id: '1',
            semester: '2025-2026-1',
            courseName: '操作系统',
            scoreText: '92',
            credit: 4.0,
            gpa: 4.2,
          ),
        ],
        catalog: CourseCategoryCatalog.empty,
      );

      expect(report.uniqueCourseCount, 8);
      expect(report.earlyEightCount, 32);
      expect(report.latestEndSection, 12);
      expect(report.topBuildings, isNotEmpty);
      expect(report.gpaSummary.gpa4Scale, closeTo(4.0, 0.25));
      expect(report.isSemesterGpa, isFalse);
    });

    test('formats Sunday busiest weekday as 周日 and marks matching semester GPA', () {
      final schedule = ScheduleResult(
        semester: '2025-2026-2',
        courses: [
          CourseBlockData(
            id: 'sun-1',
            name: '深度学习讨论',
            weekday: 7,
            startSection: 3,
            endSection: 4,
            weekSpec: WeekSpec.parse('1-8周'),
          ),
        ],
      );
      final report = SemesterReportService.generate(
        schedule: schedule,
        baseCourses: schedule.courses,
        adjustments: const [],
        totalWeeks: 16,
        scores: const [
          ScoreEntry(
            id: 's1',
            semester: '2025-2026-2',
            courseName: '深度学习讨论',
            scoreText: '95',
            credit: 2.0,
            gpa: 4.5,
          ),
        ],
        catalog: CourseCategoryCatalog.empty,
      );

      expect(report.busiestWeekday, 7);
      expect(report.busiestWeekdayLabel, '周日');
      expect(report.isSemesterGpa, isTrue);
    });

    testWidgets('SemesterReportPage renders 9:16 poster cleanly on 360x800 without overflow', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final controller = await AppController.create(
        loadAssets: false,
        enableAutoUpdateCheck: false,
        enableOnboardingGate: false,
      );
      addTearDown(controller.dispose);
      await controller.scheduleViewModel.setSchedule(
        ScheduleResult(
          semester: '2025-2026-2',
          courses: [
            CourseBlockData(
              id: 'c1',
              name: '机器学习',
              classroom: '四工A101',
              weekday: 1,
              startSection: 1,
              endSection: 2,
              weekSpec: WeekSpec.parse('1-16周'),
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(home: SemesterReportPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('学期总结报告海报'), findsOneWidget);
      expect(find.text('保存高清 9:16 分享长图'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Android 16 live course notification settings', () {
    test('serializes liveCourseNotificationEnabled in ReminderSettings and snapshot payload', () {
      const settings = ReminderSettings(liveCourseNotificationEnabled: true);
      final restored = ReminderSettings.fromJson(settings.toJson());
      expect(restored.liveCourseNotificationEnabled, isTrue);

      final payload = WidgetScheduleEvaluator.buildSnapshotPayload(
        schedule: const ScheduleResult(semester: '2025-2026-2', courses: []),
        baseCourses: const [],
        adjustments: const [],
        exams: const [],
        settings: const AppSettings(),
        reminderSettings: restored,
        coursesWithPendingTodos: const {},
      );
      expect(payload['semester'], '2025-2026-2');
    });
  });
}
