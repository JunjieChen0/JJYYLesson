import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/data/schedule_time_format.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/models/cet_score_entry.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/course_category_catalog.dart';
import 'package:njust_schedule/models/course_note.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/models/reminder_settings.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/models/update_info.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/repositories/course_notes_repository.dart';
import 'package:njust_schedule/repositories/exams_repository.dart';
import 'package:njust_schedule/repositories/schedule_repository.dart';
import 'package:njust_schedule/repositories/scores_repository.dart';
import 'package:njust_schedule/repositories/settings_repository.dart';
import 'package:njust_schedule/services/app_update_service.dart';
import 'package:njust_schedule/services/background_sync_service.dart';
import 'package:njust_schedule/services/backup_service.dart';
import 'package:njust_schedule/services/njust_jwc_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/sync_merge_policy.dart';
import 'package:njust_schedule/services/widget_schedule_evaluator.dart';
import 'package:njust_schedule/utils/native_platform.dart';
import 'package:njust_schedule/viewmodels/exams_view_model.dart';
import 'package:njust_schedule/viewmodels/login_view_model.dart';
import 'package:njust_schedule/viewmodels/schedule_view_model.dart';
import 'package:njust_schedule/viewmodels/scores_view_model.dart';
import 'package:njust_schedule/viewmodels/settings_view_model.dart';
import 'package:njust_schedule/views/backup_page.dart';
import 'package:njust_schedule/views/login_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryCookieVault implements SessionCookieVault {
  String? stored;
  bool shouldFailWrite = false;
  int saveCalls = 0;

  @override
  Future<String?> readCookies() async => stored;

  @override
  Future<bool> saveCookies(String rawJson) async {
    saveCalls++;
    if (shouldFailWrite) return false;
    stored = rawJson;
    return true;
  }

  @override
  Future<void> deleteCookies() async {
    stored = null;
  }
}

class _FlakyLoadNotesRepo extends CourseNotesRepository {
  bool failNextLoad = false;

  @override
  Future<Map<String, CourseNoteData>> loadNotes() async {
    if (failNextLoad) {
      failNextLoad = false;
      throw StateError('transient notes load failure');
    }
    return super.loadNotes();
  }
}

class _RecordingBridge implements BackgroundSyncBridge {
  bool? lastSuccess;
  String? lastSummary;

  @override
  Future<({String studentId, String password})> readCredentials() async =>
      (studentId: '923106840001', password: 'secret');

  @override
  Future<void> notify({
    required String category,
    required String title,
    required String body,
    required String route,
  }) async {}

  @override
  Future<void> refreshWidgets([String? payloadJson]) async {}

  @override
  Future<void> finish({required bool success, required String summary}) async {
    lastSuccess = success;
    lastSummary = summary;
  }
}

class _FailingPage2ScheduleJwc extends NjustJwcService {
  _FailingPage2ScheduleJwc(super.session);

  @override
  Future<ScheduleResult> fetchSchedule({
    String? semester,
    CourseCategoryCatalog? catalog,
  }) async {
    throw const FormatException('课表明细第 2/3 页抓取失败，已保留原课表');
  }

  @override
  Future<List<ScoreEntry>> fetchScores({String? semester}) async => const [];

  @override
  Future<List<CetScoreEntry>> fetchCetScores() async => const [];

  @override
  Future<List<ExamEntry>> fetchExams({String? semester}) async => const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Item 3: Beijing wall-clock ISO & timezone consistency', () {
    test('ScheduleTimeFormat converts explicit offsets cleanly and preserves legacy offsetless strings', () {
      expect(
        ScheduleTimeFormat.formatBeijingIso(DateTime(2026, 6, 20, 9, 5)),
        '2026-06-20T09:05:00+08:00',
      );
      expect(
        ScheduleTimeFormat.formatBeijingDateIso(DateTime(2026, 2, 23, 18, 30)),
        '2026-02-23',
      );

      // -08:00 17:00 == +08:00 next day 09:00
      final fromMinus8 = ScheduleTimeFormat.parseBeijingWallClock(
        '2026-06-19T17:00:00-08:00',
      );
      expect(fromMinus8, DateTime(2026, 6, 20, 9, 0));

      // Z 01:00 == +08:00 09:00
      final fromUtcZ = ScheduleTimeFormat.parseBeijingWallClock(
        '2026-06-20T01:00:00.000Z',
      );
      expect(fromUtcZ, DateTime(2026, 6, 20, 9, 0));

      // Offsetless legacy string keeps literal clock
      final fromLegacy = ScheduleTimeFormat.parseBeijingWallClock(
        '2026-06-20T09:00:00.000',
      );
      expect(fromLegacy, DateTime(2026, 6, 20, 9, 0));

      expect(
        ScheduleTimeFormat.parseBeijingDate('2026-02-22T16:00:00Z'),
        DateTime(2026, 2, 23),
      );
    });

    test('ExamEntry, ScheduleResult, AppSettings, and WidgetScheduleEvaluator emit explicit Beijing ISO & epochMs', () {
      final exam = ExamEntry(
        id: 'e_iso',
        courseName: '计算机组成原理',
        startDateTime: ScheduleTimeFormat.beijingWallClock(2026, 6, 20, 9, 0),
        endDateTime: ScheduleTimeFormat.beijingWallClock(2026, 6, 20, 11, 0),
      );
      final examJson = exam.toJson();
      expect(examJson['startDateTime'], '2026-06-20T09:00:00+08:00');
      expect(examJson['endDateTime'], '2026-06-20T11:00:00+08:00');
      final restoredExam = ExamEntry.fromJson({
        ...examJson,
        'startDateTime': '2026-06-20T01:00:00Z',
        'endDateTime': '2026-06-19T19:00:00-08:00',
      });
      expect(restoredExam.startDateTime, DateTime(2026, 6, 20, 9, 0));
      expect(restoredExam.endDateTime, DateTime(2026, 6, 20, 11, 0));

      final schedule = ScheduleResult(
        semester: '2025-2026-2',
        semesterStartDate: DateTime(2026, 2, 23),
        courses: const [],
      );
      final sJson = schedule.toJson();
      expect(sJson['semesterStartDate'], '2026-02-23');
      expect(
        ScheduleResult.fromJson({
          ...sJson,
          'semesterStartDate': '2026-02-22T16:00:00Z',
        }).semesterStartDate,
        DateTime(2026, 2, 23),
      );

      final settings = AppSettings(semesterStartDate: DateTime(2026, 8, 24));
      expect(settings.toJson()['semesterStartDate'], '2026-08-24');
      expect(
        AppSettings.fromJson(settings.toJson()).semesterStartDate,
        DateTime(2026, 8, 24),
      );

      final snapshot = WidgetScheduleEvaluator.buildSnapshotPayload(
        schedule: schedule,
        baseCourses: const [],
        adjustments: const [],
        exams: [exam],
        settings: settings,
        reminderSettings: const ReminderSettings(),
        coursesWithPendingTodos: const {},
        now: DateTime(2026, 6, 19, 10, 0),
      );
      final snapExam =
          (snapshot['exams'] as List<dynamic>).single as Map<String, dynamic>;
      expect(snapExam['startIso'], '2026-06-20T09:00:00+08:00');
      expect(snapExam['endIso'], '2026-06-20T11:00:00+08:00');
      expect(
        snapExam['startEpochMs'],
        DateTime.utc(2026, 6, 20, 1, 0).millisecondsSinceEpoch,
      );
      expect(
        snapExam['endEpochMs'],
        DateTime.utc(2026, 6, 20, 3, 0).millisecondsSinceEpoch,
      );
    });
  });

  group('Item 5 & SyncMergePolicy: schedule pagination & consistent merge rules', () {
    test('fetchSchedule throws when page 2 fails or lacks #dataList, and when total pages exceeds limit', () async {
      const page1TwoPages = '''
      <html><head><title>学期理论课表</title></head><body>
        <form id="Form1">
          <div id="PagingControl1_divOuterClass"><span>共 2 页</span></div>
          <table id="kbtable"><tr><th>节次</th><th>星期一</th></tr></table>
          <table id="dataList">
            <tr><th>课程名称</th><th>教师</th></tr>
            <tr><td>高等数学</td><td>张老师</td></tr>
          </table>
        </form>
      </body></html>
      ''';

      final missingPage2Client = MockClient((req) async {
        if (req.method == 'POST' && req.body.contains('pageIndex=2')) {
          return http.Response('Server Error', 500);
        }
        return http.Response(
          page1TwoPages,
          200,
          headers: {'content-type': 'text/html; charset=utf-8'},
        );
      });
      await expectLater(
        () => NjustJwcService(NjustSession(client: missingPage2Client))
            .fetchSchedule(),
        throwsFormatException,
      );

      final tooManyPagesHtml = page1TwoPages.replaceFirst('共 2 页', '共 25 页');
      final tooManyClient = MockClient((req) async {
        return http.Response(
          tooManyPagesHtml,
          200,
          headers: {'content-type': 'text/html; charset=utf-8'},
        );
      });
      await expectLater(
        () => NjustJwcService(NjustSession(client: tooManyClient))
            .fetchSchedule(),
        throwsFormatException,
      );
    });

    test('partial/failed fetchSchedule preserves saved schedule in both foreground and background sync', () async {
      final keptCourse = CourseBlockData(
        id: 'kept_course',
        name: '编译原理',
        weekday: 1,
        startSection: 1,
        endSection: 2,
        weekSpec: WeekSpec.parse('1-16(周)'),
      );
      await ScheduleRepository().saveSchedule(
        ScheduleResult(semester: '2025-2026-2', courses: [keptCourse]),
      );
      await SettingsRepository().saveIsLoggedIn(true);

      final settingsVm = SettingsViewModel(repository: SettingsRepository());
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
      final loginVm = LoginViewModel(
        session: NjustSession(),
        settingsRepository: SettingsRepository(),
        scheduleViewModel: scheduleVm,
        scoresViewModel: scoresVm,
        examsViewModel: examsVm,
        settingsViewModel: settingsVm,
        jwcFactory: (s) => _FailingPage2ScheduleJwc(s),
      );
      await loginVm.initialize();
      loginVm.setAuthenticatedForTest(true);

      final ok = await loginVm.syncWithExistingSession(
        syncSchedule: true,
        syncScores: false,
        syncExams: false,
      );
      expect(ok, isFalse);
      expect(scheduleVm.schedule.courses.single.name, '编译原理');

      final bgOutcome = await BackgroundSyncService.runSync(
        bridge: _RecordingBridge(),
        jwcOverride: _FailingPage2ScheduleJwc(NjustSession()),
      );
      expect(bgOutcome.success, isFalse);
      final bgSchedule = await ScheduleRepository().loadSchedule();
      expect(bgSchedule?.courses.single.name, '编译原理');
    });

    test('SyncMergePolicy decides identically across incomplete/empty/account-change cases', () {
      const prevSchedule = ScheduleResult(semester: '2025-2026-2', courses: []);
      const incompleteSchedule = ScheduleResult(
        semester: '2025-2026-2',
        courses: [],
        isComplete: false,
      );
      expect(
        SyncMergePolicy.decideSchedule(
          previous: prevSchedule,
          fetched: incompleteSchedule,
          fetchSucceeded: true,
          accountChanged: true,
        ).action,
        SyncWriteAction.keepPrevious,
      );

      final pastExam = ExamEntry(
        id: 'past',
        courseName: '已结束',
        startDateTime: DateTime(2025, 1, 1, 9, 0),
        endDateTime: DateTime(2025, 1, 1, 11, 0),
      );
      final futureExam = ExamEntry(
        id: 'future',
        courseName: '未结束',
        startDateTime: DateTime(2027, 6, 20, 9, 0),
        endDateTime: DateTime(2027, 6, 20, 11, 0),
      );

      // Failed exam fetch must NOT even prune existing list.
      final failedExamDecision = SyncMergePolicy.decideExams(
        previous: [pastExam, futureExam],
        fetched: null,
        fetchSucceeded: false,
        accountChanged: false,
        clearOnConfirmedEmpty: true,
      );
      expect(failedExamDecision.action, SyncWriteAction.keepPrevious);
      expect(failedExamDecision.effectiveValue, hasLength(2));

      // Confirmed empty with clearOnConfirmedEmpty=false prunes finished only.
      final bgEmptyDecision = SyncMergePolicy.decideExams(
        previous: [pastExam, futureExam],
        fetched: const [],
        fetchSucceeded: true,
        accountChanged: false,
        clearOnConfirmedEmpty: false,
        now: DateTime(2026, 6, 1),
      );
      expect(bgEmptyDecision.action, SyncWriteAction.pruneExpiredPrevious);
      expect(bgEmptyDecision.effectiveValue.single.id, 'future');
    });
  });

  group('Remaining review items', () {
    test('BackupPage.applyRestoredPayload commits atomically via native batch and reloads VMs', () async {
      debugOverrideIsAndroidHost = true;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const channel = MethodChannel('com.junjie.jjyylesson/system_integration');
      Map<String, String>? committedBatch;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'commitFlutterPrefsBatch') {
          final raw = Map<String, dynamic>.from(
            call.arguments['entries'] as Map,
          );
          committedBatch = raw.map((k, v) => MapEntry(k, v.toString()));
          // Simulate native Editor.commit writing all keys into FlutterSharedPreferences.
          final prefs = await SharedPreferences.getInstance();
          for (final entry in committedBatch!.entries) {
            await prefs.setString(entry.key, entry.value);
          }
          return true;
        }
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(channel, null);
        debugOverrideIsAndroidHost = null;
      });

      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);

      await controller.settingsViewModel.update(
        const AppSettings(proxyBaseUrl: 'https://proxy.example.com'),
      );

      final payload = BackupPayload(
        schemaVersion: 2,
        exportedAt: DateTime(2026, 6, 10),
        schedule: ScheduleResult(
          semester: '2026-2027-1',
          semesterStartDate: DateTime(2026, 8, 24),
          courses: [
            CourseBlockData(
              id: 'atom_c1',
              name: '分布式系统',
              weekday: 3,
              startSection: 1,
              endSection: 2,
              weekSpec: WeekSpec.parse('1-16(周)'),
            ),
          ],
        ),
        customCourses: const [],
        adjustments: const [],
        scores: const [
          ScoreEntry(
            id: 'atom_s1',
            semester: '2025-2026-2',
            courseName: '计算机网络',
            scoreText: '96',
            credit: 3.5,
          ),
        ],
        cetScores: const [],
        exams: const [],
        settings: const AppSettings(
          totalWeeks: 22,
          proxyBaseUrl: 'https://untrusted-override.example.com',
        ),
        courseNotes: const [
          CourseNoteData(courseKey: '分布式系统', noteText: '重点复习 Raft'),
        ],
        reminderSettings: const ReminderSettings(courseLeadMinutes: 25),
      );

      await BackupPage.applyRestoredPayload(controller, payload);

      expect(committedBatch, isNotNull);
      expect(
        committedBatch!.keys,
        containsAll([
          'njust_settings_v1',
          'njust_schedule_result_v1',
          'custom_courses',
          'course_adjustments',
          'njust_scores_v1',
          'njust_cet_scores_v1',
          'exam_entries',
          'custom_exams',
          'njust_course_notes_v1',
          'njust_reminder_settings_v1',
        ]),
      );
      expect(controller.settingsViewModel.settings.totalWeeks, 22);
      expect(
        controller.settingsViewModel.settings.proxyBaseUrl,
        'https://proxy.example.com',
      );
      expect(controller.scheduleViewModel.schedule.courses.single.name, '分布式系统');
      expect(controller.scoresViewModel.baseScores.single.courseName, '计算机网络');
      expect(controller.courseNotesViewModel.allNotes.single.noteText, '重点复习 Raft');
      expect(controller.systemIntegrationService.reminderSettings.courseLeadMinutes, 25);
    });

    test('reloadFromDiskAfterBackgroundSync retries after a transient failure instead of advancing _appliedBgVersion', () async {
      final notesRepo = _FlakyLoadNotesRepo();
      final controller = await AppController.create(
        loadAssets: false,
        courseNotesRepository: notesRepo,
      );
      addTearDown(controller.dispose);

      await CourseNotesRepository().saveNotes(const {
        '线性代数': CourseNoteData(courseKey: '线性代数', noteText: '后台更新后笔记'),
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(BackgroundSyncService.dataVersionKey, 999);

      notesRepo.failNextLoad = true;
      await expectLater(
        () => controller.reloadFromDiskAfterBackgroundSync(),
        throwsStateError,
      );

      // Next call must NOT short-circuit as already applied; it reloads cleanly.
      await controller.reloadFromDiskAfterBackgroundSync();
      expect(
        controller.courseNotesViewModel.allNotes.single.noteText,
        '后台更新后笔记',
      );
    });

    test('fetchSemesterStartDateFromJxzl rethrows IdsLoginException instead of returning null', () async {
      final client = MockClient((req) async {
        return http.Response(
          '<html><title>统一身份认证</title><body><form id="pwdFromId"></form></body></html>',
          200,
          headers: {'content-type': 'text/html; charset=utf-8'},
        );
      });
      final jwc = NjustJwcService(NjustSession(client: client));
      await expectLater(
        () => jwc.fetchSemesterStartDateFromJxzl(semester: '2026-2027-1'),
        throwsA(isA<IdsLoginException>()),
      );
    });

    test('SettingsRepository stores cookies in encrypted vault, migrates legacy plaintext, and removes legacy key', () async {
      final vault = _MemoryCookieVault();
      final repo = SettingsRepository(cookieVault: vault);

      await repo.saveSessionCookies('[{"name":"CASTGC","value":"t1"}]');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('njust_session_cookies'), isFalse);
      expect(vault.stored, '[{"name":"CASTGC","value":"t1"}]');
      expect(await repo.loadSessionCookies(), '[{"name":"CASTGC","value":"t1"}]');

      // Simulate legacy plaintext migration on upgrade.
      vault.stored = null;
      await prefs.setString('njust_session_cookies', '[{"name":"legacy","value":"1"}]');
      expect(await repo.loadSessionCookies(), '[{"name":"legacy","value":"1"}]');
      expect(vault.stored, '[{"name":"legacy","value":"1"}]');
      expect(prefs.containsKey('njust_session_cookies'), isFalse);
    });

    test('AppUpdateService.downloadApk rejects missing sha256 on first-party URLs with zero requests', () async {
      var requests = 0;
      final service = AppUpdateService(
        client: MockClient((_) async {
          requests++;
          return http.Response('ok', 200);
        }),
      );
      addTearDown(service.dispose);

      final info = UpdateInfo(
        tagName: 'v1.9.6',
        version: AppVersion.parse('1.9.6'),
        title: 'v1.9.6',
        releaseNotes: '',
        htmlUrl: AppUpdateService.cnbDistPageUrl,
        publishedAt: null,
        apkAsset: const ReleaseAsset(
          name: 'app-arm64-v8a-release.apk',
          downloadUrl:
              'https://cnb.cool/CJJJYY/JJYYLesson/-/git/raw/dist/app-arm64-v8a-release.apk',
          sizeBytes: 1000,
        ),
        expectedSha256: null,
      );

      await expectLater(
        () => service.downloadApk(info, onProgress: (_, _) {}),
        throwsFormatException,
      );
      expect(requests, 0);
    });

    test('NjustSession.checkNeedCaptcha fails closed on HTTP error, malformed payload, or exception', () async {
      final http500 = MockClient((_) async => http.Response('error', 500));
      expect(
        await NjustSession(client: http500).checkNeedCaptcha('923106840001'),
        isTrue,
      );

      final htmlBody =
          MockClient((_) async => http.Response('<html>error</html>', 200));
      expect(
        await NjustSession(client: htmlBody).checkNeedCaptcha('923106840001'),
        isTrue,
      );

      final netErr = MockClient((_) async => throw Exception('timeout'));
      expect(
        await NjustSession(client: netErr).checkNeedCaptcha('923106840001'),
        isTrue,
      );
    });

    test('LoginPage defaults isGate=true and AppSettings.defaultSemesterStart tracks current year dynamically', () {
      const page = LoginPage();
      expect(page.isGate, isTrue);
      expect(
        AppSettings.defaultSemesterStart,
        ScheduleResult.fallbackStartForDate(ScheduleTimeFormat.todayBeijing()),
      );
    });
  });
}
