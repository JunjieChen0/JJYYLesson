import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/data/schedule_time_format.dart';
import 'package:njust_schedule/l10n/l10n.dart';
import 'package:njust_schedule/models/account_type.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/models/cet_score_entry.dart';
import 'package:njust_schedule/models/course_adjustment.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/course_category_catalog.dart';
import 'package:njust_schedule/models/course_note.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/models/reminder_settings.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/models/sync_diff_models.dart';
import 'package:njust_schedule/models/update_info.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/repositories/course_notes_repository.dart';
import 'package:njust_schedule/repositories/exams_repository.dart';
import 'package:njust_schedule/repositories/schedule_repository.dart';
import 'package:njust_schedule/repositories/scores_repository.dart';
import 'package:njust_schedule/repositories/settings_repository.dart';
import 'package:njust_schedule/repositories/sync_diff_repository.dart';
import 'package:njust_schedule/services/app_update_service.dart';
import 'package:njust_schedule/services/background_sync_service.dart';
import 'package:njust_schedule/services/backup_service.dart';
import 'package:njust_schedule/services/campus_balance_service.dart';
import 'package:njust_schedule/services/njust_jwc_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/sync_merge_policy.dart';
import 'package:njust_schedule/services/system_integration_service.dart';
import 'package:njust_schedule/services/widget_schedule_evaluator.dart';
import 'package:njust_schedule/utils/native_platform.dart';
import 'package:njust_schedule/viewmodels/course_notes_view_model.dart';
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

class _ConfigurableSyncJwc extends NjustJwcService {
  _ConfigurableSyncJwc(super.session);

  ScheduleResult Function()? onFetchSchedule;
  Future<DateTime?> Function(String? semester)? onFetchJxzl;
  Future<List<ScoreEntry>> Function()? onFetchScores;
  Future<List<CetScoreEntry>> Function()? onFetchCetScores;
  Future<List<ExamEntry>> Function(String? semester)? onFetchExams;

  @override
  Future<ScheduleResult> fetchSchedule({
    String? semester,
    CourseCategoryCatalog? catalog,
  }) async {
    if (onFetchSchedule != null) return onFetchSchedule!();
    return const ScheduleResult(semester: '2026-2027-1', courses: []);
  }

  @override
  Future<DateTime?> fetchSemesterStartDateFromJxzl({String? semester}) async {
    if (onFetchJxzl != null) return onFetchJxzl!(semester);
    return null;
  }

  @override
  Future<List<ScoreEntry>> fetchScores({String? semester}) async {
    if (onFetchScores != null) return onFetchScores!();
    return const [];
  }

  @override
  Future<List<CetScoreEntry>> fetchCetScores() async {
    if (onFetchCetScores != null) return onFetchCetScores!();
    return const [];
  }

  @override
  Future<List<ExamEntry>> fetchExams({String? semester}) async {
    if (onFetchExams != null) return onFetchExams!(semester);
    return const [];
  }
}

MockClient _casSwitchMockClient({String castgcValue = 'cookieB'}) {
  return MockClient((req) async {
    if (req.url.host == 'ids.njust.edu.cn' &&
        req.url.path == '/authserver/login' &&
        req.method == 'GET') {
      return http.Response(
        '''
        <html><body>
          <form id="pwdFromId" action="/authserver/login" method="post">
            <input type="hidden" name="lt" value="LT1"/>
            <input type="hidden" name="execution" value="e1s1"/>
            <input type="hidden" id="pwdEncryptSalt" value="1234567890123456"/>
          </form>
        </body></html>
        ''',
        200,
        headers: {
          'content-type': 'text/html; charset=utf-8',
          'set-cookie': 'JSESSIONID=casB; Path=/; HttpOnly',
        },
      );
    }
    if (req.url.host == 'ids.njust.edu.cn' &&
        req.url.path == '/authserver/checkNeedCaptcha.htl') {
      return http.Response('false', 200);
    }
    if (req.url.host == 'ids.njust.edu.cn' &&
        req.url.path == '/authserver/login' &&
        req.method == 'POST') {
      return http.Response(
        '',
        302,
        headers: {
          'set-cookie': 'CASTGC=$castgcValue; Path=/; HttpOnly',
          'location': 'http://bkjw.njust.edu.cn/njlgdx/framework/xsMain.jsp',
        },
      );
    }
    if (req.url.host == 'bkjw.njust.edu.cn' &&
        req.url.path == '/njlgdx/framework/xsMain.jsp') {
      return http.Response(
        '<html><head><title>学生个人中心</title></head><body>欢迎进入教务系统</body></html>',
        200,
        headers: {
          'content-type': 'text/html; charset=utf-8',
          'set-cookie': 'JSESSIONID=jwcB; Path=/; HttpOnly',
        },
      );
    }
    return http.Response('Not found', 404);
  });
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

  group('1.9.6 NO-GO review defect fixes', () {
    test('Foreground sync & SyncMergePolicy preserve semesterStartDate on null/error jxzl, warn, propagate IdsLoginException, and replace on new date', () async {
      final course = CourseBlockData(
        id: 'jxzl_c1',
        name: '操作系统',
        weekday: 1,
        startSection: 1,
        endSection: 2,
        weekSpec: WeekSpec.parse('1-16(周)'),
      );
      final savedStart = DateTime(2026, 8, 31);
      final prevSchedule = ScheduleResult(
        semester: '2026-2027-1',
        semesterStartDate: savedStart,
        courses: [course],
      );
      const fetchedWithoutDate = ScheduleResult(
        semester: '2026-2027-1',
        courses: [],
      );

      // Direct SyncMergePolicy checks: same semester preserves, account change does not.
      expect(
        SyncMergePolicy.applySemesterStartDate(
          previous: prevSchedule,
          fetched: fetchedWithoutDate,
          jxzlStart: null,
          accountChanged: false,
        ).semesterStartDate,
        savedStart,
      );
      expect(
        SyncMergePolicy.applySemesterStartDate(
          previous: prevSchedule,
          fetched: fetchedWithoutDate,
          jxzlStart: null,
          accountChanged: true,
        ).semesterStartDate,
        isNull,
      );
      expect(
        SyncMergePolicy.applySemesterStartDate(
          previous: prevSchedule,
          fetched: fetchedWithoutDate,
          jxzlStart: DateTime(2026, 9, 7),
          accountChanged: false,
        ).semesterStartDate,
        DateTime(2026, 9, 7),
      );

      await ScheduleRepository().saveSchedule(prevSchedule);
      await SettingsRepository().saveSettings(const AppSettings());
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

      Future<DateTime?> Function(String? semester) jxzlHandler =
          (_) async => null;
      final loginVm = LoginViewModel(
        session: NjustSession(),
        settingsRepository: SettingsRepository(),
        scheduleViewModel: scheduleVm,
        scoresViewModel: scoresVm,
        examsViewModel: examsVm,
        settingsViewModel: settingsVm,
        jwcFactory: (s) => _ConfigurableSyncJwc(s)
          ..onFetchSchedule = (() => ScheduleResult(
                semester: '2026-2027-1',
                courses: [course],
              ))
          ..onFetchJxzl = ((semester) => jxzlHandler(semester)),
      );
      await loginVm.initialize();
      loginVm.setAuthenticatedForTest(true);

      // 1) jxzl returns null -> keeps 2026-08-31 and emits warning.
      final okNull = await loginVm.syncWithExistingSession(
        syncSchedule: true,
        syncScores: false,
        syncExams: false,
      );
      expect(okNull, isTrue);
      expect(scheduleVm.schedule.semesterStartDate, savedStart);
      expect(
        (await ScheduleRepository().loadSchedule())?.semesterStartDate,
        savedStart,
      );
      expect(loginVm.statusMessage, contains(appL10n.loginVmJxzlNotSynced));

      // 2) jxzl throws non-IdsLoginException -> still keeps 2026-08-31 and warns.
      jxzlHandler = (_) async => throw Exception('calendar HTML changed');
      final okErr = await loginVm.syncWithExistingSession(
        syncSchedule: true,
        syncScores: false,
        syncExams: false,
      );
      expect(okErr, isTrue);
      expect(scheduleVm.schedule.semesterStartDate, savedStart);
      expect(loginVm.statusMessage, contains(appL10n.loginVmJxzlNotSynced));

      // 3) jxzl throws IdsLoginException -> propagates and marks session expired.
      jxzlHandler = (_) async =>
          throw const IdsLoginException('需要重新登录', needsCaptcha: true);
      final okIds = await loginVm.syncWithExistingSession(
        syncSchedule: true,
        syncScores: false,
        syncExams: false,
      );
      expect(okIds, isFalse);
      expect(loginVm.sessionExpired, isTrue);
      expect(scheduleVm.schedule.semesterStartDate, savedStart);

      // 4) jxzl returns a fresh official date -> replaces saved start date without warning.
      final newOfficialStart = DateTime(2026, 9, 7);
      jxzlHandler = (_) async => newOfficialStart;
      final okNew = await loginVm.syncWithExistingSession(
        syncSchedule: true,
        syncScores: false,
        syncExams: false,
      );
      expect(okNew, isTrue);
      expect(scheduleVm.schedule.semesterStartDate, newOfficialStart);
      expect(
        (await ScheduleRepository().loadSchedule())?.semesterStartDate,
        newOfficialStart,
      );
      expect(
        loginVm.statusMessage,
        isNot(contains(appL10n.loginVmJxzlNotSynced)),
      );
    });

    Future<({
      LoginViewModel loginVm,
      ScheduleViewModel scheduleVm,
      ScoresViewModel scoresVm,
      ExamsViewModel examsVm,
      CourseNotesViewModel notesVm,
      SettingsRepository settingsRepo,
      SyncDiffRepository diffRepo,
      SystemIntegrationService sysIntegration,
      _MemoryCookieVault cookieVault,
      _FlakySaveNotesRepository notesRepo,
    })> seedAccountA({required NjustSession session}) async {
      final cookieVault = _MemoryCookieVault()
        ..stored =
            '[{"name":"CASTGC","value":"cookieA","domain":"ids.njust.edu.cn","path":"/"}]';
      final settingsRepo = SettingsRepository(cookieVault: cookieVault);
      await settingsRepo.saveLastStudentId('923106840001');
      await settingsRepo.saveIsLoggedIn(true);
      await settingsRepo.saveCampusBalancesCache(
        '923106840001',
        const CampusBalances(card: BalanceItem(amount: 88.5)),
      );

      final courseA = CourseBlockData(
        id: 'a_c1',
        name: '信号与系统',
        weekday: 2,
        startSection: 3,
        endSection: 4,
        weekSpec: WeekSpec.parse('1-16(周)'),
      );
      final customA = CourseBlockData(
        id: 'a_custom1',
        name: 'A自选研讨',
        weekday: 5,
        startSection: 7,
        endSection: 8,
        weekSpec: WeekSpec.parse('1-8(周)'),
        isCustom: true,
      );
      await ScheduleRepository().saveSchedule(
        ScheduleResult(
          semester: '2026-2027-1',
          semesterStartDate: DateTime(2026, 8, 31),
          courses: [courseA],
        ),
      );
      await ScheduleRepository().saveCustomCourses([customA]);
      await ScheduleRepository().saveAdjustments(const [
        CourseAdjustment(
          id: 'adjA',
          courseId: 'a_c1',
          courseName: '信号与系统',
          kind: CourseAdjustmentKind.cancel,
          fromWeek: 2,
        ),
      ]);

      await ScoresRepository().saveScores(const [
        ScoreEntry(
          id: 'a_s1',
          semester: '2025-2026-2',
          courseName: '信号与系统',
          scoreText: '91',
          credit: 4.0,
        ),
      ]);
      await ScoresRepository().saveCetScores(const [
        CetScoreEntry(id: 'a_cet1', examName: '大学英语六级', scoreText: '580'),
      ]);

      await ExamsRepository().saveSyncedExams([
        ExamEntry(
          id: 'a_e1',
          courseName: '信号期末',
          startDateTime: DateTime(2028, 1, 10, 9, 0),
          endDateTime: DateTime(2028, 1, 10, 11, 0),
        ),
      ]);
      await ExamsRepository().saveCustomExams([
        ExamEntry(
          id: 'a_ce1',
          courseName: 'A自定考试',
          isCustom: true,
          startDateTime: DateTime(2028, 1, 12, 14, 0),
          endDateTime: DateTime(2028, 1, 12, 16, 0),
        ),
      ]);

      final notesRepo = _FlakySaveNotesRepository();
      await notesRepo.saveNotes(const {
        '信号与系统': CourseNoteData(courseKey: '信号与系统', noteText: 'A重点笔记'),
      });
      final diffRepo = SyncDiffRepository();
      await diffRepo.appendSnapshot(
        SyncDiffSnapshot(
          id: 'diff_A',
          detectedAt: DateTime(2026, 9, 1, 8, 0),
          semester: '2026-2027-1',
          source: 'foreground',
          newScores: const [
            ScoreEntry(
              id: 'a_s1',
              semester: '2025-2026-2',
              courseName: '信号与系统',
              scoreText: '91',
              credit: 4.0,
            ),
          ],
        ),
      );

      final sysIntegration = SystemIntegrationService();
      await sysIntegration.saveVaultSecret('ids_student_id', '923106840001');
      await sysIntegration.saveVaultSecret('ids_password', 'pwdA');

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
      final notesVm = CourseNotesViewModel(repository: notesRepo);
      await notesVm.initialize();

      final loginVm = LoginViewModel(
        session: session,
        settingsRepository: settingsRepo,
        scheduleViewModel: scheduleVm,
        scoresViewModel: scoresVm,
        examsViewModel: examsVm,
        settingsViewModel: settingsVm,
        courseNotesViewModel: notesVm,
        syncDiffRepository: diffRepo,
        systemIntegrationService: sysIntegration,
        jwcFactory: (s) => _ConfigurableSyncJwc(s),
      );
      await loginVm.initialize();
      loginVm.setAuthenticatedForTest(true);

      return (
        loginVm: loginVm,
        scheduleVm: scheduleVm,
        scoresVm: scoresVm,
        examsVm: examsVm,
        notesVm: notesVm,
        settingsRepo: settingsRepo,
        diffRepo: diffRepo,
        sysIntegration: sysIntegration,
        cookieVault: cookieVault,
        notesRepo: notesRepo,
      );
    }

    Future<void> expectAccountAIntact({
      required LoginViewModel loginVm,
      required ScheduleViewModel scheduleVm,
      required ScoresViewModel scoresVm,
      required ExamsViewModel examsVm,
      required CourseNotesViewModel notesVm,
      required SettingsRepository settingsRepo,
      required SyncDiffRepository diffRepo,
      required SystemIntegrationService sysIntegration,
      required _MemoryCookieVault cookieVault,
      required NjustSession session,
    }) async {
      expect(loginVm.isAuthenticated, isTrue);
      expect(loginVm.lastStudentId, '923106840001');
      expect(await settingsRepo.loadLastStudentId(), '923106840001');
      expect(await settingsRepo.loadIsLoggedIn(), isTrue);
      expect(cookieVault.stored, contains('cookieA'));
      expect(session.cookieJar.toJsonString(), contains('cookieA'));
      expect(await sysIntegration.readVaultSecret('ids_student_id'), '923106840001');
      expect(await sysIntegration.readVaultSecret('ids_password'), 'pwdA');
      expect(
        (await settingsRepo.loadCampusBalancesCache('923106840001'))
            ?.balances
            .card
            ?.amount,
        88.5,
      );

      expect(scheduleVm.schedule.courses.single.name, '信号与系统');
      expect(scheduleVm.customCourses.single.name, 'A自选研讨');
      expect(scheduleVm.adjustments.single.id, 'adjA');
      expect(
        (await ScheduleRepository().loadSchedule())?.courses.single.name,
        '信号与系统',
      );
      expect(scoresVm.baseScores.single.courseName, '信号与系统');
      expect(scoresVm.cetScores.single.scoreText, '580');
      expect(
        (await ScoresRepository().loadScores()).single.courseName,
        '信号与系统',
      );
      expect(examsVm.syncedExams.single.courseName, '信号期末');
      expect(examsVm.customExams.single.courseName, 'A自定考试');
      expect(notesVm.noteFor('信号与系统').noteText, 'A重点笔记');
      expect((await diffRepo.loadHistory()).single.id, 'diff_A');
    }

    test('Account switch A -> B preserves all of A when schedule fails (even if scores succeed) or scores fail, and rolls back on mid-commit disk error', () async {
      // 1) Schedule throws while scores succeed for B -> must fail & keep all of A.
      final session1 = NjustSession(client: _casSwitchMockClient());
      final rig1 = await seedAccountA(session: session1);
      final settings1 = SettingsViewModel(repository: rig1.settingsRepo);
      await settings1.initialize();
      final login1 = LoginViewModel(
        session: session1,
        settingsRepository: rig1.settingsRepo,
        scheduleViewModel: rig1.scheduleVm,
        scoresViewModel: rig1.scoresVm,
        examsViewModel: rig1.examsVm,
        settingsViewModel: settings1,
        courseNotesViewModel: rig1.notesVm,
        syncDiffRepository: rig1.diffRepo,
        systemIntegrationService: rig1.sysIntegration,
        jwcFactory: (s) => _ConfigurableSyncJwc(s)
          ..onFetchSchedule = (() => throw const FormatException('课表页失败'))
          ..onFetchScores = (() async => const [
                ScoreEntry(
                  id: 'b_s1',
                  semester: '2026-2027-1',
                  courseName: 'B新课程',
                  scoreText: '99',
                  credit: 2.0,
                ),
              ]),
      );
      await login1.initialize();
      login1.setAuthenticatedForTest(true);

      final switchSchedFail = await login1.loginAndSyncAll(
        studentId: '924106840002',
        password: 'pwdB',
      );
      expect(switchSchedFail, isFalse);
      await expectAccountAIntact(
        loginVm: login1,
        scheduleVm: rig1.scheduleVm,
        scoresVm: rig1.scoresVm,
        examsVm: rig1.examsVm,
        notesVm: rig1.notesVm,
        settingsRepo: rig1.settingsRepo,
        diffRepo: rig1.diffRepo,
        sysIntegration: rig1.sysIntegration,
        cookieVault: rig1.cookieVault,
        session: session1,
      );

      // 2) Scores throw while schedule succeeds for B -> must fail & keep all of A.
      SharedPreferences.setMockInitialValues({});
      final session2 = NjustSession(client: _casSwitchMockClient());
      final rig2 = await seedAccountA(session: session2);
      final settings2 = SettingsViewModel(repository: rig2.settingsRepo);
      await settings2.initialize();
      final login2 = LoginViewModel(
        session: session2,
        settingsRepository: rig2.settingsRepo,
        scheduleViewModel: rig2.scheduleVm,
        scoresViewModel: rig2.scoresVm,
        examsViewModel: rig2.examsVm,
        settingsViewModel: settings2,
        courseNotesViewModel: rig2.notesVm,
        syncDiffRepository: rig2.diffRepo,
        systemIntegrationService: rig2.sysIntegration,
        jwcFactory: (s) => _ConfigurableSyncJwc(s)
          ..onFetchSchedule = (() => ScheduleResult(
                semester: '2026-2027-1',
                courses: [
                  CourseBlockData(
                    id: 'b_c1',
                    name: 'B编译原理',
                    weekday: 3,
                    startSection: 1,
                    endSection: 2,
                    weekSpec: WeekSpec.parse('1-16(周)'),
                  ),
                ],
              ))
          ..onFetchScores = (() async => throw const FormatException('成绩页失败')),
      );
      await login2.initialize();
      login2.setAuthenticatedForTest(true);

      final switchScoreFail = await login2.loginAndSyncAll(
        studentId: '924106840002',
        password: 'pwdB',
      );
      expect(switchScoreFail, isFalse);
      await expectAccountAIntact(
        loginVm: login2,
        scheduleVm: rig2.scheduleVm,
        scoresVm: rig2.scoresVm,
        examsVm: rig2.examsVm,
        notesVm: rig2.notesVm,
        settingsRepo: rig2.settingsRepo,
        diffRepo: rig2.diffRepo,
        sysIntegration: rig2.sysIntegration,
        cookieVault: rig2.cookieVault,
        session: session2,
      );

      // 3) Both succeed, then disk write fails mid-commit -> rolls back cleanly to A.
      SharedPreferences.setMockInitialValues({});
      final session3 = NjustSession(client: _casSwitchMockClient());
      final rig3 = await seedAccountA(session: session3);
      rig3.notesRepo.shouldFailOnSaveOnce = true;
      final settings3 = SettingsViewModel(repository: rig3.settingsRepo);
      await settings3.initialize();
      final login3 = LoginViewModel(
        session: session3,
        settingsRepository: rig3.settingsRepo,
        scheduleViewModel: rig3.scheduleVm,
        scoresViewModel: rig3.scoresVm,
        examsViewModel: rig3.examsVm,
        settingsViewModel: settings3,
        courseNotesViewModel: rig3.notesVm,
        syncDiffRepository: rig3.diffRepo,
        systemIntegrationService: rig3.sysIntegration,
        jwcFactory: (s) => _ConfigurableSyncJwc(s)
          ..onFetchSchedule = (() => ScheduleResult(
                semester: '2026-2027-1',
                courses: [
                  CourseBlockData(
                    id: 'b_c1',
                    name: 'B新课表',
                    weekday: 3,
                    startSection: 1,
                    endSection: 2,
                    weekSpec: WeekSpec.parse('1-16(周)'),
                  ),
                ],
              ))
          ..onFetchScores = (() async => const [
                ScoreEntry(
                  id: 'b_s1',
                  semester: '2026-2027-1',
                  courseName: 'B新成绩',
                  scoreText: '95',
                  credit: 3.0,
                ),
              ]),
      );
      await login3.initialize();
      login3.setAuthenticatedForTest(true);

      final midCommitFail = await login3.loginAndSyncAll(
        studentId: '924106840002',
        password: 'pwdB',
      );
      expect(midCommitFail, isFalse);
      await expectAccountAIntact(
        loginVm: login3,
        scheduleVm: rig3.scheduleVm,
        scoresVm: rig3.scoresVm,
        examsVm: rig3.examsVm,
        notesVm: rig3.notesVm,
        settingsRepo: rig3.settingsRepo,
        diffRepo: rig3.diffRepo,
        sysIntegration: rig3.sysIntegration,
        cookieVault: rig3.cookieVault,
        session: session3,
      );

      // 4) Clean A -> B switch clears A's notes/custom items and saves B's data.
      SharedPreferences.setMockInitialValues({});
      final session4 = NjustSession(client: _casSwitchMockClient());
      final rig4 = await seedAccountA(session: session4);
      final settings4 = SettingsViewModel(repository: rig4.settingsRepo);
      await settings4.initialize();
      final login4 = LoginViewModel(
        session: session4,
        settingsRepository: rig4.settingsRepo,
        scheduleViewModel: rig4.scheduleVm,
        scoresViewModel: rig4.scoresVm,
        examsViewModel: rig4.examsVm,
        settingsViewModel: settings4,
        courseNotesViewModel: rig4.notesVm,
        syncDiffRepository: rig4.diffRepo,
        systemIntegrationService: rig4.sysIntegration,
        jwcFactory: (s) => _ConfigurableSyncJwc(s)
          ..onFetchSchedule = (() => ScheduleResult(
                semester: '2026-2027-1',
                courses: [
                  CourseBlockData(
                    id: 'b_c1',
                    name: 'B离散数学',
                    weekday: 4,
                    startSection: 1,
                    endSection: 2,
                    weekSpec: WeekSpec.parse('1-16(周)'),
                  ),
                ],
              ))
          ..onFetchScores = (() async => const [
                ScoreEntry(
                  id: 'b_s1',
                  semester: '2026-2027-1',
                  courseName: 'B离散数学',
                  scoreText: '98',
                  credit: 4.0,
                ),
              ]),
      );
      await login4.initialize();
      login4.setAuthenticatedForTest(true);

      final switchOk = await login4.loginAndSyncAll(
        studentId: '924106840002',
        password: 'pwdB',
      );
      expect(switchOk, isTrue);
      expect(login4.lastStudentId, '924106840002');
      expect(await rig4.settingsRepo.loadLastStudentId(), '924106840002');
      expect(rig4.cookieVault.stored, contains('cookieB'));
      expect(rig4.scheduleVm.schedule.courses.single.name, 'B离散数学');
      expect(rig4.scheduleVm.customCourses, isEmpty);
      expect(rig4.scheduleVm.adjustments, isEmpty);
      expect(rig4.scoresVm.baseScores.single.courseName, 'B离散数学');
      expect(rig4.scoresVm.cetScores, isEmpty);
      expect(rig4.examsVm.syncedExams, isEmpty);
      expect(rig4.examsVm.customExams, isEmpty);
      expect(rig4.notesVm.allNotes, isEmpty);
      expect(await rig4.diffRepo.loadHistory(), isEmpty);
    });

    test('Graduate copy aligns with loginAndSyncAll rejecting AccountType.graduate', () async {
      final zh = lookupAppLocalizations(const Locale('zh'));
      final en = lookupAppLocalizations(const Locale('en'));

      expect(zh.onboard4, isNot(contains('研究生')));
      expect(zh.onboard5, contains('暂未支持'));
      expect(en.onboard4.toLowerCase(), contains('undergraduate'));
      expect(
        RegExp(r'\bgraduate\b', caseSensitive: false).hasMatch(en.onboard4),
        isFalse,
      );
      expect(en.onboard5.toLowerCase(), contains('not yet supported'));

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

      final loginVm = LoginViewModel(
        session: NjustSession(),
        settingsRepository: settingsRepo,
        scheduleViewModel: scheduleVm,
        scoresViewModel: scoresVm,
        examsViewModel: examsVm,
        settingsViewModel: settingsVm,
      );
      await loginVm.initialize();
      loginVm.setAccountType(AccountType.graduate);
      final ok = await loginVm.loginAndSyncAll(
        studentId: '124106840001',
        password: 'pwd',
      );
      expect(ok, isFalse);
      expect(loginVm.errorMessage, zh.loginVmGraduateUnsupported);
    });
  });
}

class _FlakySaveNotesRepository extends CourseNotesRepository {
  bool shouldFailOnSaveOnce = false;

  @override
  Future<void> saveNotes(Map<String, CourseNoteData> notes) async {
    if (shouldFailOnSaveOnce) {
      shouldFailOnSaveOnce = false;
      throw StateError('simulated mid-commit failure');
    }
    await super.saveNotes(notes);
  }
}
