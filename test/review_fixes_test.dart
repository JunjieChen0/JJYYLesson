import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/cet_score_entry.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/course_category_catalog.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/repositories/course_notes_repository.dart';
import 'package:njust_schedule/repositories/exams_repository.dart';
import 'package:njust_schedule/repositories/schedule_repository.dart';
import 'package:njust_schedule/repositories/scores_repository.dart';
import 'package:njust_schedule/repositories/settings_repository.dart';
import 'package:njust_schedule/services/campus_balance_service.dart';
import 'package:njust_schedule/services/diagnostic_log.dart';
import 'package:njust_schedule/services/network_error.dart';
import 'package:njust_schedule/services/njust_jwc_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/session_cookie_jar.dart';
import 'package:njust_schedule/services/system_integration_service.dart';
import 'package:njust_schedule/viewmodels/course_notes_view_model.dart';
import 'package:njust_schedule/viewmodels/exams_view_model.dart';
import 'package:njust_schedule/viewmodels/login_view_model.dart';
import 'package:njust_schedule/viewmodels/schedule_view_model.dart';
import 'package:njust_schedule/viewmodels/scores_view_model.dart';
import 'package:njust_schedule/viewmodels/settings_view_model.dart';
import 'package:njust_schedule/views/exams_page.dart';
import 'package:njust_schedule/views/login_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

ScoreEntry _score(
  String id,
  String code,
  String text, {
  String semester = '2025-2026-1',
  bool included = true,
  String examType = '正常考试',
}) =>
    ScoreEntry(
      id: id,
      semester: semester,
      courseName: '课程$code',
      courseCode: code,
      scoreText: text,
      credit: 2,
      examType: examType,
      included: included,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ScoreEntry.carryOverInclusion', () {
    test('keeps an excluded course excluded even when its row id shifts', () {
      final previous = [
        _score('score_a_0', 'A', '90'),
        _score('score_b_1', 'B', '60', included: false),
      ];
      // A new grade was inserted above, so jwc row indices (ids) changed.
      final next = [
        _score('score_c_0', 'C', '85'),
        _score('score_a_1', 'A', '90'),
        _score('score_b_2', 'B', '60'),
      ];
      final merged = ScoreEntry.carryOverInclusion(previous, next);
      expect(
        {for (final s in merged) s.courseCode: s.included},
        {'C': true, 'A': true, 'B': false},
      );
    });
  });

  group('GpaCalculator bestAttemptOnly', () {
    test('counts only the best attempt of a retaken course', () {
      final entries = [
        _score('1', 'A', '50', semester: '2024-2025-1'),
        _score('2', 'A', '85', semester: '2024-2025-2', examType: '重修'),
        _score('3', 'B', '90'),
      ];
      final all = GpaCalculator.compute(entries);
      final best = GpaCalculator.compute(entries, bestAttemptOnly: true);
      expect(all.courseCount, 3);
      expect(best.courseCount, 2);
      expect(best.gpa4Scale, greaterThan(all.gpa4Scale));
    });

    test('two-level pass retake beats an earlier failed numeric score', () {
      final entries = [
        _score('1', 'A', '50', semester: '2024-2025-1'),
        _score('2', 'A', '合格', semester: '2024-2025-2', examType: '补考'),
      ];
      final best = GpaCalculator.compute(entries, bestAttemptOnly: true);
      expect(best.courseCount, 1);
      expect(best.passedCount, 1);
      expect(best.failedCount, 0);
      expect(best.passedCredits, 2);
    });

    test('two-level pass beats a later deferred attempt', () {
      final entries = [
        _score('1', 'A', '合格', semester: '2024-2025-1'),
        _score('2', 'A', '缓考', semester: '2024-2025-2'),
      ];
      final best = GpaCalculator.compute(entries, bestAttemptOnly: true);
      expect(best.courseCount, 1);
      expect(best.passedCount, 1);
      expect(best.passedCredits, 2);
    });

    test('higher numeric score wins when 4.0 GPA ties', () {
      final entries = [
        _score('1', 'A', '90', semester: '2024-2025-1'),
        _score('2', 'A', '95', semester: '2024-2025-2', examType: '重修'),
      ];
      final best = GpaCalculator.compute(entries, bestAttemptOnly: true);
      expect(best.courseCount, 1);
      expect(best.weightedAverage, 95);
    });
  });

  test('SessionCookieJar.removeForHost drops IDS cookies only', () {
    final jar = SessionCookieJar()
      ..importRawCookieHeader('CASTGC=t; route=1', domain: 'ids.njust.edu.cn')
      ..importRawCookieHeader('JSESSIONID=j', domain: 'bkjw.njust.edu.cn');
    jar.removeForHost('ids.njust.edu.cn');
    expect(jar.cookies.map((c) => c.name), ['JSESSIONID']);
  });

  test('DiagnosticLog.sanitize redacts CAS tickets', () {
    final out = DiagnosticLog.sanitize(
      'GET http://bkjw.njust.edu.cn/x?ticket=ST-123-abc&a=1',
    );
    expect(out, isNot(contains('ST-123')));
  });

  test('isNetworkUnreachableError uses types, not runtimeType names', () {
    expect(isNetworkUnreachableError(http.ClientException('x')), isTrue);
    expect(isNetworkUnreachableError(const SocketException('x')), isTrue);
    expect(isNetworkUnreachableError(const HandshakeException('x')), isTrue);
    expect(isNetworkUnreachableError(const FileSystemException('disk')), isFalse);
    expect(isNetworkUnreachableError(const FormatException('x')), isFalse);
    expect(isNetworkUnreachableError(TimeoutException('x')), isFalse);
  });

  group('Account switch & remember-password flows', () {
    const sysChannel = MethodChannel('com.junjie.jjyylesson/system_integration');

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      final vault = <String, String>{};
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(sysChannel, (call) async {
        final args = call.arguments as Map<dynamic, dynamic>? ?? const {};
        switch (call.method) {
          case 'vaultSave':
            vault['${args['key']}'] = '${args['value']}';
            return true;
          case 'vaultRead':
            return vault['${args['key']}'];
          case 'vaultDelete':
            vault.remove('${args['key']}');
            return null;
          case 'vaultHas':
            return (vault['${args['key']}'] ?? '').isNotEmpty;
          case 'syncSnapshot':
          case 'refreshWidgets':
            return true;
          default:
            return null;
        }
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(sysChannel, null);
    });

    test('switching accounts clears custom courses, notes, simulations, and balance cache (but preserves on failed login)', () async {
      final session = _StubSession();
      final sys = SystemIntegrationService();
      await sys.initialize();
      final settingsRepo = SettingsRepository();
      final settingsVm = SettingsViewModel(repository: settingsRepo);
      await settingsVm.initialize();
      final scheduleVm = ScheduleViewModel(
        repository: ScheduleRepository(),
        catalog: CourseCategoryCatalog.empty,
      );
      await scheduleVm.initialize();
      final scoresVm = ScoresViewModel(repository: ScoresRepository());
      await scoresVm.initialize();
      final examsVm = ExamsViewModel(repository: ExamsRepository());
      await examsVm.initialize();
      final notesVm = CourseNotesViewModel(repository: CourseNotesRepository());
      await notesVm.initialize();

      final loginVm = LoginViewModel(
        session: session,
        settingsRepository: settingsRepo,
        scheduleViewModel: scheduleVm,
        scoresViewModel: scoresVm,
        examsViewModel: examsVm,
        settingsViewModel: settingsVm,
        courseNotesViewModel: notesVm,
        systemIntegrationService: sys,
        jwcFactory: _StubJwc.new,
      );
      await loginVm.initialize();

      // Log in as student A and add user-owned local data.
      expect(
        await loginVm.loginAndSyncAll(studentId: '1001', password: 'pwA'),
        isTrue,
      );
      await sys.saveVaultSecret('ids_student_id', '1001');
      await sys.saveVaultSecret('ids_password', 'pwA');
      await loginVm.saveCachedBalances(
        const CampusBalances(card: BalanceItem(amount: 42)),
      );
      await scheduleVm.addCustomCourse(
        CourseBlockData(
          id: 'c1',
          name: '自定义课',
          weekday: 1,
          startSection: 1,
          endSection: 2,
          weekSpec: WeekSpec.parse('1-8周'),
          isCustom: true,
        ),
      );
      await scoresVm.addSimulatedScore(_score('sim1', 'SIM', '88'));
      await examsVm.addCustomExam(
        ExamEntry(
          id: 'ex1',
          courseName: '自定义考试',
          startDateTime: DateTime(2027, 6, 20, 9),
          endDateTime: DateTime(2027, 6, 20, 11),
          isCustom: true,
        ),
      );
      await notesVm.saveNoteMetadata(
        '离散数学',
        noteText: 'A同学笔记',
        teacherContact: '',
        groupNumber: '',
      );

      // Failed login as student B must NOT wipe student A's local data.
      session.shouldFailLogin = true;
      expect(
        await loginVm.loginAndSyncAll(studentId: '1002', password: 'wrong'),
        isFalse,
      );
      expect(scheduleVm.customCourses, isNotEmpty);
      expect(scoresVm.simulatedEntries, isNotEmpty);
      expect(examsVm.allExams.any((e) => e.isCustom), isTrue);
      expect(notesVm.noteFor('离散数学').noteText, 'A同学笔记');
      expect(await settingsRepo.loadCampusBalancesCache('1001'), isNotNull);

      // Successful login as student B clears student A's data & credentials.
      session.shouldFailLogin = false;
      expect(
        await loginVm.loginAndSyncAll(studentId: '1002', password: 'pwB'),
        isTrue,
      );
      expect(scheduleVm.customCourses, isEmpty);
      expect(scoresVm.simulatedEntries, isEmpty);
      expect(examsVm.allExams.any((e) => e.isCustom), isFalse);
      expect(notesVm.allNotes, isEmpty);
      expect(await settingsRepo.loadCampusBalancesCache('1001'), isNull);
      expect(await sys.readVaultSecret('ids_password'), isNull);
    });

    testWidgets(
      'remember-password pre-fills LoginPage, supports one-tap login, flushes proxy, and respects logout',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final session = _StubSession();
        final controller = await AppController.create(
          loadAssets: false,
          enableAutoUpdateCheck: false,
          enableOnboardingGate: false,
          session: session,
          jwcFactory: _StubJwc.new,
        );
        addTearDown(controller.dispose);

        Future<void> pumpLoginGate() async {
          await tester.pumpWidget(
            AppScope(
              controller: controller,
              child: MaterialApp(home: LoginPage(key: UniqueKey(), isGate: true)),
            ),
          );
          await tester.pumpAndSettle();
        }

        await pumpLoginGate();

        // Enter credentials and sign in for the first time.
        final textFields = find.byType(TextField);
        await tester.enterText(textFields.at(0), '92200001');
        await tester.enterText(textFields.at(1), 'secret123');
        await tester.pump();

        final submitBtn = find.byKey(const ValueKey('login_submit_btn'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(controller.loginViewModel.isAuthenticated, isTrue);
        expect(
          await controller.systemIntegrationService.readVaultSecret('ids_password'),
          'secret123',
        );

        // Normal logout keeps remembered credentials.
        await controller.loginViewModel.logout(clearCachedData: false);
        await pumpLoginGate();

        expect(
          tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text,
          '92200001',
        );
        expect(
          tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
          'secret123',
        );
        expect(find.text('一键登录并同步'), findsOneWidget);

        // Also type into proxy field & tap login immediately (<600ms debounce).
        // The first sign-in's snack bar would cover the tile.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        final advTile = find.text('高级选项');
        await tester.ensureVisible(advTile);
        await tester.pump();
        await tester.tap(advTile);
        await tester.pumpAndSettle();
        final proxyField = find.byType(TextField).last;
        await tester.ensureVisible(proxyField);
        await tester.enterText(proxyField, 'https://proxy.example.com');
        await tester.pump();

        // Direct tap on one-tap login button signs in and flushes proxy before login().
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(controller.loginViewModel.isAuthenticated, isTrue);
        expect(
          controller.settingsViewModel.settings.proxyBaseUrl,
          'https://proxy.example.com',
        );
        expect(session.lastProxyBaseUrl, 'https://proxy.example.com');

        // Changing student ID clears the autofilled password so it isn't leaked.
        await controller.loginViewModel.logout(clearCachedData: false);
        await pumpLoginGate();
        await tester.enterText(find.byType(TextField).at(0), '92200002');
        await tester.pump();
        expect(
          tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
          isEmpty,
        );

        // Logout with clearCachedData wipes remembered credentials too.
        await controller.loginViewModel.logout(clearCachedData: true);
        expect(
          await controller.systemIntegrationService.readVaultSecret('ids_password'),
          isNull,
        );
      },
    );
  });

  group('Exams detail sheet & auto-deletion of past exams', () {
    const sysChannel = MethodChannel('com.junjie.jjyylesson/system_integration');

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(sysChannel, (call) async => null);
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(sysChannel, null);
    });

    test('ExamsViewModel prunes past exams on initialize and setSyncedExams while keeping upcoming & TBD', () async {
      final repo = ExamsRepository();
      final pastSynced = ExamEntry(
        id: 'past_s',
        courseName: '已结束统考',
        startDateTime: DateTime(2020, 1, 1, 9),
        endDateTime: DateTime(2020, 1, 1, 11),
      );
      final futureSynced = ExamEntry(
        id: 'future_s',
        courseName: '未来统考',
        startDateTime: DateTime(2099, 6, 20, 9),
        endDateTime: DateTime(2099, 6, 20, 11),
      );
      const tbdSynced = ExamEntry(
        id: 'tbd_s',
        courseName: '待定统考',
        startDateTime: null,
        endDateTime: null,
      );
      final pastCustom = ExamEntry(
        id: 'past_c',
        courseName: '已结束自建',
        startDateTime: DateTime(2020, 2, 1, 9),
        endDateTime: DateTime(2020, 2, 1, 11),
        isCustom: true,
      );
      final futureCustom = ExamEntry(
        id: 'future_c',
        courseName: '未来自建',
        startDateTime: DateTime(2099, 6, 21, 9),
        endDateTime: DateTime(2099, 6, 21, 11),
        isCustom: true,
      );

      await repo.saveSyncedExams([pastSynced, futureSynced, tbdSynced]);
      await repo.saveCustomExams([pastCustom, futureCustom]);

      final vm = ExamsViewModel(repository: repo);
      await vm.initialize();

      expect(vm.allExams.map((e) => e.id), ['future_s', 'future_c', 'tbd_s']);
      expect(
        (await repo.loadSyncedExams()).map((e) => e.id),
        ['future_s', 'tbd_s'],
      );
      expect(
        (await repo.loadCustomExams()).map((e) => e.id),
        ['future_c'],
      );

      await vm.setSyncedExams([pastSynced, futureSynced]);
      expect(
        (await repo.loadSyncedExams()).map((e) => e.id),
        ['future_s'],
      );
    });

    testWidgets(
      'tapping synced or custom exam cards on ExamsPage opens ExamDetailSheet with details and actions',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final controller = await AppController.create(
          loadAssets: false,
          enableAutoUpdateCheck: false,
          enableOnboardingGate: false,
          session: _StubSession(),
          jwcFactory: _StubJwc.new,
        );
        addTearDown(controller.dispose);

        await controller.examsViewModel.replaceAll(
          synced: [
            ExamEntry(
              id: 'sync_1',
              courseName: '编译原理',
              courseCode: 'CS401',
              startDateTime: DateTime(2099, 6, 20, 9),
              endDateTime: DateTime(2099, 6, 20, 11),
              room: '四工B201',
              seat: '23',
              campus: '孝陵卫校区',
              note: '闭卷考试',
            ),
          ],
          custom: [
            ExamEntry(
              id: 'custom_1',
              courseName: '机器学习加试',
              startDateTime: DateTime(2099, 6, 22, 14),
              endDateTime: DateTime(2099, 6, 22, 16),
              room: '二工101',
              isCustom: true,
            ),
          ],
        );

        await tester.pumpWidget(
          AppScope(
            controller: controller,
            child: const MaterialApp(home: ExamsPage()),
          ),
        );
        await tester.pumpAndSettle();

        // Tap synced exam card -> opens detail sheet with full metadata + delete only.
        await tester.tap(find.text('编译原理'));
        await tester.pumpAndSettle();
        expect(find.textContaining('CS401'), findsOneWidget);
        expect(find.textContaining('孝陵卫校区'), findsOneWidget);
        expect(find.textContaining('四工B201'), findsWidgets);
        expect(find.textContaining('23'), findsWidgets);
        expect(find.textContaining('闭卷考试'), findsOneWidget);
        expect(find.byKey(const ValueKey('exam_detail_delete_btn')), findsOneWidget);
        expect(find.byKey(const ValueKey('exam_detail_edit_btn')), findsNothing);

        // Dismiss sheet.
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        // Tap custom exam card -> opens detail sheet with both edit & delete buttons.
        await tester.tap(find.text('机器学习加试'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('exam_detail_edit_btn')), findsOneWidget);
        expect(find.byKey(const ValueKey('exam_detail_delete_btn')), findsOneWidget);
      },
    );
  });
}

class _StubSession extends NjustSession {
  bool shouldFailLogin = false;
  String? lastProxyBaseUrl;

  @override
  Future<void> login({
    required String username,
    required String password,
    String? captcha,
    bool forceIdsLogin = false,
    bool verifyCredentials = false,
  }) async {
    lastProxyBaseUrl = proxyBaseUrl;
    if (shouldFailLogin) {
      throw const IdsLoginException('密码错误');
    }
    currentStudentId = username.trim();
    lastLoginVerifiedCredentials = true;
  }
}

class _StubJwc extends NjustJwcService {
  _StubJwc(super.session);

  @override
  Future<ScheduleResult> fetchSchedule({
    String? semester,
    CourseCategoryCatalog? catalog,
  }) async =>
      const ScheduleResult(semester: '2025-2026-2', courses: []);

  @override
  Future<List<ScoreEntry>> fetchScores({String? semester}) async => const [];

  @override
  Future<List<CetScoreEntry>> fetchCetScores() async => const [];

  @override
  Future<List<ExamEntry>> fetchExams({String? semester}) async => const [];

  @override
  Future<DateTime?> fetchSemesterStartDateFromJxzl({String? semester}) async =>
      DateTime(2026, 2, 23);
}
