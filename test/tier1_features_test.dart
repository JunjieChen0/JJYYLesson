import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/course_category_catalog.dart';
import 'package:njust_schedule/models/curriculum_progress.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/models/library_models.dart';
import 'package:njust_schedule/models/reminder_settings.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/models/sync_diff_models.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/repositories/schedule_repository.dart';
import 'package:njust_schedule/repositories/settings_repository.dart';
import 'package:njust_schedule/services/background_sync_service.dart';
import 'package:njust_schedule/services/curriculum_progress_service.dart';
import 'package:njust_schedule/services/library_opac_service.dart';
import 'package:njust_schedule/services/njust_jwc_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/schedule_diff_service.dart';
import 'package:njust_schedule/services/system_integration_service.dart';
import 'package:njust_schedule/views/scores_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

CourseBlockData _course({
  required String id,
  required String name,
  String code = 'CS101',
  String teacher = '张老师',
  String classroom = '四工A203',
  int weekday = 1,
  int start = 1,
  int end = 2,
  String weeks = '1-16周',
  double? credits = 3.0,
  bool isCustom = false,
}) {
  return CourseBlockData(
    id: id,
    name: name,
    courseCode: code,
    teacher: teacher,
    classroom: classroom,
    weekday: weekday,
    startSection: start,
    endSection: end,
    weekSpec: WeekSpec.parse(weeks),
    credits: credits,
    isCustom: isCustom,
  );
}

class _FakeBridge implements BackgroundSyncBridge {
  final List<({String category, String title, String body, String route})>
      notifications = [];
  bool finished = false;
  bool finishSuccess = false;
  String finishSummary = '';
  int widgetRefreshCount = 0;
  String? lastWidgetPayloadJson;

  @override
  Future<({String studentId, String password})> readCredentials() async =>
      (studentId: '923106840001', password: 'secret');

  @override
  Future<void> notify({
    required String category,
    required String title,
    required String body,
    required String route,
  }) async {
    notifications.add((category: category, title: title, body: body, route: route));
  }

  @override
  Future<void> refreshWidgets([String? payloadJson]) async {
    widgetRefreshCount++;
    lastWidgetPayloadJson = payloadJson;
  }

  @override
  Future<void> finish({required bool success, required String summary}) async {
    finished = true;
    finishSuccess = success;
    finishSummary = summary;
  }
}

class _CaptchaFailingJwc extends NjustJwcService {
  _CaptchaFailingJwc() : super(NjustSession());

  @override
  Future<ScheduleResult> fetchSchedule({
    String? semester,
    CourseCategoryCatalog? catalog,
  }) async {
    throw IdsLoginException('触发验证码', needsCaptcha: true);
  }
}

class _StubSuccessJwc extends NjustJwcService {
  _StubSuccessJwc({
    required this.schedule,
    required this.scores,
    required this.exams,
    this.jxzlStartDate,
  }) : super(NjustSession());

  final ScheduleResult schedule;
  final List<ScoreEntry> scores;
  final List<ExamEntry> exams;
  final DateTime? jxzlStartDate;

  @override
  Future<ScheduleResult> fetchSchedule({
    String? semester,
    CourseCategoryCatalog? catalog,
  }) async =>
      schedule;

  @override
  Future<List<ScoreEntry>> fetchScores({String? semester}) async => scores;

  @override
  Future<List<ExamEntry>> fetchExams({String? semester}) async => exams;

  @override
  Future<DateTime?> fetchSemesterStartDateFromJxzl({String? semester}) async =>
      jxzlStartDate;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ScheduleDiffService', () {
    test('detects added, removed, classroom changed, weeks changed, slot moved, ignores custom', () {
      final prev = ScheduleResult(
        semester: '2025-2026-2',
        source: 'bkjw',
        courses: [
          _course(id: '1', name: '操作系统', classroom: '四工A203', weeks: '1-16周'),
          _course(id: '2', name: '计算机网络', weekday: 2, start: 3, end: 4, weeks: '1-12周'),
          _course(id: '3', name: '编译原理', weekday: 3, start: 5, end: 6),
          _course(id: '4', name: '体育专项', weekday: 4, start: 1, end: 2),
          _course(id: 'c1', name: '自定义晚自习', isCustom: true),
        ],
      );
      final next = ScheduleResult(
        semester: '2025-2026-2',
        source: 'bkjw',
        courses: [
          _course(id: '1n', name: '操作系统', classroom: '二工305', weeks: '1-16周'),
          _course(id: '2n', name: '计算机网络', weekday: 2, start: 3, end: 4, weeks: '1-14周'),
          _course(id: '3n', name: '编译原理', weekday: 5, start: 3, end: 4),
          _course(id: '5n', name: '人工智能导论', weekday: 4, start: 7, end: 8),
        ],
      );

      final diffs = ScheduleDiffService.diffSchedules(previous: prev, next: next);
      expect(diffs.any((d) => d.kind == ScheduleChangeKind.roomChanged && d.courseName == '操作系统'), isTrue);
      expect(diffs.any((d) => d.kind == ScheduleChangeKind.weeksChanged && d.courseName == '计算机网络'), isTrue);
      expect(diffs.any((d) => d.kind == ScheduleChangeKind.slotOrTeacherChanged && d.courseName == '编译原理'), isTrue);
      expect(diffs.any((d) => d.kind == ScheduleChangeKind.removed && d.courseName == '体育专项'), isTrue);
      expect(diffs.any((d) => d.kind == ScheduleChangeKind.added && d.courseName == '人工智能导论'), isTrue);
      expect(diffs.any((d) => d.courseName == '自定义晚自习'), isFalse);
    });

    test('teacher-only diff omits redundant room change and untrusted/empty sources skip diff', () {
      final prevTeacher = ScheduleResult(
        semester: '2025-2026-2',
        source: 'bkjw',
        courses: [
          _course(id: '1', name: '离散数学', teacher: '张老师', classroom: '四工A203'),
        ],
      );
      final nextTeacher = ScheduleResult(
        semester: '2025-2026-2',
        source: 'bkjw',
        courses: [
          _course(id: '1n', name: '离散数学', teacher: '李老师', classroom: '四工A203'),
        ],
      );
      final teacherDiffs = ScheduleDiffService.diffSchedules(
        previous: prevTeacher,
        next: nextTeacher,
      );
      expect(teacherDiffs.length, 1);
      expect(teacherDiffs.first.kind, ScheduleChangeKind.slotOrTeacherChanged);
      expect(teacherDiffs.first.oldRoom, '四工A203');
      expect(teacherDiffs.first.room, '四工A203');
      expect(teacherDiffs.first.detailText.contains('教室：'), isFalse);

      // Untrusted baseline (xls import) or transient empty fetch must not trigger false diffs.
      final xlsPrev = ScheduleResult(
        semester: '2025-2026-2',
        source: 'xls-biff:kb.xls',
        courses: [_course(id: '1', name: '离散数学')],
      );
      expect(
        ScheduleDiffService.diffSchedules(previous: xlsPrev, next: nextTeacher),
        isEmpty,
      );
      expect(
        ScheduleDiffService.diffSchedules(
          previous: prevTeacher,
          next: const ScheduleResult(semester: '2025-2026-2', source: 'bkjw', courses: []),
        ),
        isEmpty,
      );
    });

    test('skips diff on initial import or cross-semester switch', () {
      final a = ScheduleResult(
        semester: '2025-2026-1',
        source: 'bkjw',
        courses: [_course(id: '1', name: '高等数学')],
      );
      final b = ScheduleResult(
        semester: '2025-2026-2',
        source: 'bkjw',
        courses: [_course(id: '2', name: '线性代数')],
      );

      expect(
        ScheduleDiffService.diffSchedules(
          previous: const ScheduleResult(semester: '', source: 'bkjw', courses: []),
          next: b,
        ),
        isEmpty,
      );
      expect(ScheduleDiffService.diffSchedules(previous: a, next: b), isEmpty);
    });
  });

  group('BackgroundSyncService', () {
    test('aborts immediately and notifies user when CAPTCHA is required', () async {
      await SettingsRepository().saveIsLoggedIn(true);
      final bridge = _FakeBridge();

      final outcome = await BackgroundSyncService.runSync(
        bridge: bridge,
        jwcOverride: _CaptchaFailingJwc(),
      );

      expect(outcome.needsCaptcha, isTrue);
      expect(outcome.success, isFalse);
      expect(bridge.finished, isTrue);
      expect(bridge.notifications.length, 1);
      expect(bridge.notifications.first.route, '/login');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(BackgroundSyncService.dataVersionKey), isNull);
    });

    test('pushes notifications when new scores and exams appear', () async {
      await SettingsRepository().saveIsLoggedIn(true);
      final bridge = _FakeBridge();

      final outcome = await BackgroundSyncService.runSync(
        bridge: bridge,
        jwcOverride: _StubSuccessJwc(
          schedule: ScheduleResult(
            semester: '2025-2026-2',
            courses: [_course(id: '1', name: '软件工程')],
          ),
          scores: const [
            ScoreEntry(
              id: 's1',
              semester: '2025-2026-2',
              courseCode: 'CS301',
              courseName: '软件工程',
              scoreText: '92',
              credit: 3.0,
            ),
          ],
          exams: [
            ExamEntry(
              id: 'e1',
              courseName: '软件工程',
              startDateTime: DateTime(2027, 6, 20, 9, 0),
              endDateTime: DateTime(2027, 6, 20, 11, 0),
              room: '四工A101',
              seat: '12',
            ),
          ],
        ),
      );

      expect(outcome.success, isTrue);
      expect(outcome.newScoresCount, 1);
      expect(outcome.newExamsCount, 1);
      expect(bridge.notifications.any((n) => n.category == 'score' && n.route == '/scores'), isTrue);
      expect(bridge.notifications.any((n) => n.category == 'exam' && n.route == '/exams'), isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(BackgroundSyncService.dataVersionKey), greaterThan(0));
    });

    test('honors reminder settings saved from the settings page', () async {
      await SettingsRepository().saveIsLoggedIn(true);
      // Save exactly the way the settings page does.
      await SystemIntegrationService().updateReminderSettings(
        const ReminderSettings().copyWith(notifyNewScores: false),
      );
      final bridge = _FakeBridge();

      final outcome = await BackgroundSyncService.runSync(
        bridge: bridge,
        jwcOverride: _StubSuccessJwc(
          schedule: ScheduleResult(
            semester: '2025-2026-2',
            courses: [_course(id: '1', name: '软件工程')],
          ),
          scores: const [
            ScoreEntry(
              id: 's1',
              semester: '2025-2026-2',
              courseName: '软件工程',
              scoreText: '92',
              credit: 3.0,
            ),
          ],
          exams: const [],
        ),
      );

      expect(outcome.success, isTrue);
      expect(bridge.notifications.where((n) => n.category == 'score'), isEmpty);
    });

    test('preserves or updates semesterStartDate and includes saved libraryLoans in widget snapshot', () async {
      final settingsRepo = SettingsRepository();
      final scheduleRepo = ScheduleRepository();
      await settingsRepo.saveIsLoggedIn(true);
      final prevStart = DateTime(2026, 2, 23);
      await settingsRepo.saveSettings(AppSettings(semesterStartDate: prevStart));
      await scheduleRepo.saveSchedule(
        ScheduleResult(
          semester: '2025-2026-2',
          source: 'bkjw',
          semesterStartDate: prevStart,
          courses: [_course(id: '1', name: '操作系统')],
        ),
      );
      final upcomingDue = DateTime.now().add(const Duration(days: 3));
      await LibraryOpacService.saveLoans([
        LibraryLoanRecord(
          id: 'loan-1',
          title: '深入理解计算机系统',
          dueDate: DateTime(upcomingDue.year, upcomingDue.month, upcomingDue.day),
        ),
      ]);

      // 1) When jxzl returns null, previous schedule semesterStartDate is preserved.
      final bridgePreserve = _FakeBridge();
      final preserveOutcome = await BackgroundSyncService.runSync(
        bridge: bridgePreserve,
        jwcOverride: _StubSuccessJwc(
          schedule: ScheduleResult(
            semester: '2025-2026-2',
            source: 'bkjw',
            courses: [_course(id: '1', name: '操作系统')],
          ),
          scores: const [],
          exams: const [],
          jxzlStartDate: null,
        ),
      );
      expect(preserveOutcome.success, isTrue);
      expect(
        (await scheduleRepo.loadSchedule())?.semesterStartDate,
        DateTime(2026, 2, 23),
      );
      expect(bridgePreserve.lastWidgetPayloadJson, isNotNull);
      final decoded =
          jsonDecode(bridgePreserve.lastWidgetPayloadJson!) as Map<String, dynamic>;
      final reminders = (decoded['reminders'] as List<dynamic>? ?? const []);
      expect(reminders.any((e) => e.toString().contains('深入理解计算机系统')), isTrue);

      // 2) When jxzl returns a date, schedule semesterStartDate updates cleanly.
      final bridgeUpdate = _FakeBridge();
      final updateOutcome = await BackgroundSyncService.runSync(
        bridge: bridgeUpdate,
        jwcOverride: _StubSuccessJwc(
          schedule: ScheduleResult(
            semester: '2025-2026-2',
            source: 'bkjw',
            courses: [_course(id: '1', name: '操作系统')],
          ),
          scores: const [],
          exams: const [],
          jxzlStartDate: DateTime(2026, 3, 2),
        ),
      );
      expect(updateOutcome.success, isTrue);
      expect(
        (await scheduleRepo.loadSchedule())?.semesterStartDate,
        DateTime(2026, 3, 2),
      );
    });
  });

  group('CurriculumProgressService', () {
    test('deduplicates retakes and computes 7-category and in-progress credits', () {
      const scores = [
        ScoreEntry(
          id: '1',
          semester: '2024-2025-1',
          courseCode: 'M101',
          courseName: '高等数学A(上)',
          scoreText: '52',
          credit: 5.0,
          courseAttribute: '必修',
        ),
        ScoreEntry(
          id: '2',
          semester: '2024-2025-2',
          courseCode: 'M101',
          courseName: '高等数学A(上)',
          scoreText: '85',
          credit: 5.0,
          courseAttribute: '必修',
        ),
        ScoreEntry(
          id: '3',
          semester: '2024-2025-2',
          courseCode: 'PE01',
          courseName: '大学体育(二)',
          scoreText: '良',
          credit: 1.0,
          courseAttribute: '必修',
        ),
        ScoreEntry(
          id: '4',
          semester: '2024-2025-2',
          courseCode: 'GEN01',
          courseName: '现代艺术鉴赏',
          scoreText: '优',
          credit: 2.0,
          courseAttribute: '选修',
        ),
      ];

      final currentCourses = [
        _course(id: 'c1', name: '高等数学A(上)', code: 'M101', credits: 5.0),
        _course(id: 'c2', name: '编译原理', code: 'CS302', credits: 3.5),
        _course(id: 'c3', name: '自定义旁听', code: 'CUST', credits: 2.0, isCustom: true),
      ];

      final summary = CurriculumProgressService.compute(
        scores: scores,
        currentCourses: currentCourses,
        catalog: CourseCategoryCatalog.empty,
        targets: const CurriculumTargetConfig(),
      );

      expect(summary.completedTotalCredits, 8.0);
      expect(summary.inProgressTotalCredits, 3.5);
      expect(summary.completedRequiredCredits, 6.0);
      expect(summary.completedElectiveCredits, 2.0);
      expect(summary.uniquePassedCourseCount, 3);
      expect(summary.inProgressCourseCount, 1);

      final mathCat = summary.categories.firstWhere((c) => c.category == '数理基础');
      final peCat = summary.categories.firstWhere((c) => c.category == '体育');
      final csCat = summary.categories.firstWhere((c) => c.category == '专业课');
      expect(mathCat.completedCredits, 5.0);
      expect(peCat.completedCredits, 1.0);
      expect(csCat.inProgressCredits, 3.5);
    });

    test('parses QiangZhi pyfa_query table credits', () {
      const html = '''
        <table>
          <tr><th>课程模块</th><th>最低要求学分</th></tr>
          <tr><td>通识教育课程</td><td>18</td></tr>
          <tr><td>数理与自然科学基础</td><td>30</td></tr>
          <tr><td>专业必修课程</td><td>68</td></tr>
          <tr><td>实验与实践教学</td><td>24</td></tr>
          <tr><td>专业选修课程</td><td>18</td></tr>
          <tr><td>总计</td><td>166</td></tr>
        </table>
      ''';
      final parsed = NjustJwcService.parseCurriculumPlanHtml(html);
      expect(parsed, isNotNull);
      expect(parsed!.totalRequiredCredits, 166.0);
      expect(parsed.categoryTargets['数理基础'], 30.0);
      expect(parsed.categoryTargets['实验实践'], 24.0);
      expect(parsed.categoryTargets['专业课'], 86.0);
      expect(parsed.syncedFromJwc, isTrue);
    });
  });

  group('ScoresPage 3-segment UI on 360x800', () {
    testWidgets('preserves CET label and switches to 学分进度 tab without overflow', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final controller = await AppController.create(
        loadAssets: false,
        enableAutoUpdateCheck: false,
        enableOnboardingGate: false,
      );

      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(home: ScoresPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('课程成绩'), findsOneWidget);
      expect(find.text('四六级 / 考级'), findsOneWidget);
      expect(find.text('学分进度'), findsOneWidget);

      await tester.tap(find.text('学分进度'));
      await tester.pumpAndSettle();

      expect(find.text('学分完成度与毕业进度'), findsOneWidget);
      expect(find.text('编辑学分目标'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
