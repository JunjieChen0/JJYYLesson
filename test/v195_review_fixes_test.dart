import 'dart:convert';
import 'dart:typed_data';

import 'package:charset/charset.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/l10n/app_localizations.dart';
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
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/repositories/course_notes_repository.dart';
import 'package:njust_schedule/repositories/exams_repository.dart';
import 'package:njust_schedule/repositories/schedule_repository.dart';
import 'package:njust_schedule/repositories/scores_repository.dart';
import 'package:njust_schedule/repositories/settings_repository.dart';
import 'package:njust_schedule/services/background_sync_service.dart';
import 'package:njust_schedule/services/backup_service.dart';
import 'package:njust_schedule/services/njust_jwc_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/viewmodels/exams_view_model.dart';
import 'package:njust_schedule/viewmodels/login_view_model.dart';
import 'package:njust_schedule/viewmodels/schedule_view_model.dart';
import 'package:njust_schedule/viewmodels/scores_view_model.dart';
import 'package:njust_schedule/viewmodels/settings_view_model.dart';
import 'package:njust_schedule/views/backup_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FailingCourseNotesRepository extends CourseNotesRepository {
  bool shouldFailOnSave = false;

  @override
  Future<void> saveNotes(Map<String, CourseNoteData> notes) async {
    if (shouldFailOnSave) {
      throw StateError('simulated disk write failure');
    }
    await super.saveNotes(notes);
  }
}

class _MutableSyncJwc extends NjustJwcService {
  _MutableSyncJwc(super.session);

  List<ScoreEntry> scores = const [
    ScoreEntry(
      id: 's1',
      semester: '2025-2026-2',
      courseName: '软件工程',
      scoreText: '92',
      credit: 3.0,
    ),
  ];
  List<CetScoreEntry> cetScores = const [];
  List<ExamEntry> exams = const [];
  Object? examError;
  Object? cetError;

  @override
  Future<ScheduleResult> fetchSchedule({
    String? semester,
    CourseCategoryCatalog? catalog,
  }) async =>
      ScheduleResult(
        semester: '2025-2026-2',
        courses: [
          CourseBlockData(
            id: 'c1',
            name: '软件工程',
            weekday: 1,
            startSection: 1,
            endSection: 2,
            weekSpec: WeekSpec.parse('1-16(周)'),
          ),
        ],
      );

  @override
  Future<DateTime?> fetchSemesterStartDateFromJxzl({String? semester}) async =>
      null;

  @override
  Future<List<ScoreEntry>> fetchScores({String? semester}) async => scores;

  @override
  Future<List<CetScoreEntry>> fetchCetScores() async {
    if (cetError != null) throw cetError!;
    return cetScores;
  }

  @override
  Future<List<ExamEntry>> fetchExams({String? semester}) async {
    if (examError != null) throw examError!;
    return exams;
  }
}

class _RecordingBgBridge implements BackgroundSyncBridge {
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
    notifications.add(
      (category: category, title: title, body: body, route: route),
    );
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

Map<String, dynamic> _validBackupMap({
  int schemaVersion = 2,
  Object? schedule,
}) =>
    <String, dynamic>{
      'app': BackupService.appId,
      'schemaVersion': schemaVersion,
      'exportedAt': DateTime(2026, 6, 1, 10).toIso8601String(),
      'schedule': schedule,
      'customCourses': <dynamic>[],
      'adjustments': <dynamic>[],
      'scores': <dynamic>[],
      if (schemaVersion >= 2) 'cetScores': <dynamic>[],
      'exams': <dynamic>[],
      'settings': const AppSettings().toJson(),
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('BackupService strict validation', () {
    test('rejects empty object, wrong app id, and unknown schemaVersion', () {
      expect(
        () => BackupService.decodeBackup('{}'),
        throwsFormatException,
      );
      expect(
        () => BackupService.decodeBackup('[]'),
        throwsFormatException,
      );

      final wrongApp = _validBackupMap()..['app'] = 'other_app';
      expect(
        () => BackupService.decodeBackup(jsonEncode(wrongApp)),
        throwsFormatException,
      );

      final unknownVersion = _validBackupMap()..['schemaVersion'] = 99;
      expect(
        () => BackupService.decodeBackup(jsonEncode(unknownVersion)),
        throwsFormatException,
      );

      final nonIntVersion = _validBackupMap()..['schemaVersion'] = '2';
      expect(
        () => BackupService.decodeBackup(jsonEncode(nonIntVersion)),
        throwsFormatException,
      );
    });

    test('rejects missing required keys and malformed list elements', () {
      const requiredV2Keys = [
        'schedule',
        'customCourses',
        'adjustments',
        'scores',
        'cetScores',
        'exams',
        'settings',
      ];
      for (final key in requiredV2Keys) {
        final partial = _validBackupMap()..remove(key);
        expect(
          () => BackupService.decodeBackup(jsonEncode(partial)),
          throwsFormatException,
          reason: 'missing required key "$key" must fail',
        );
      }

      final malformedItem = _validBackupMap()
        ..['scores'] = ['not-a-map'];
      expect(
        () => BackupService.decodeBackup(jsonEncode(malformedItem)),
        throwsFormatException,
      );
    });

    test('accepts valid v1 backup without cetScores and v2 backup with null schedule and empty lists', () {
      final v1 = _validBackupMap(schemaVersion: 1);
      final decodedV1 = BackupService.decodeBackup(jsonEncode(v1));
      expect(decodedV1.schemaVersion, 1);
      expect(decodedV1.cetScores, isEmpty);

      final v2 = _validBackupMap(schemaVersion: 2, schedule: null);
      final decodedV2 = BackupService.decodeBackup(jsonEncode(v2));
      expect(decodedV2.schemaVersion, 2);
      expect(decodedV2.schedule, isNull);
      expect(decodedV2.scores, isEmpty);
      expect(decodedV2.exams, isEmpty);
    });
  });

  group('BackupPage import confirmation and rollback', () {
    testWidgets('invalid JSON rejects before showing confirmation dialog', (
      tester,
    ) async {
      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);
      await controller.scoresViewModel.setScores(const [
        ScoreEntry(
          id: 'orig',
          semester: '2025-2026-1',
          courseName: '高等数学',
          scoreText: '95',
          credit: 5,
        ),
      ]);

      late BuildContext capturedContext;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
          locale: const Locale('zh', 'CN'),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                capturedContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      await tester.pump();

      await expectLater(
        () => BackupPage.importBackupBytes(
          capturedContext,
          controller,
          Uint8List.fromList(utf8.encode('{}')),
        ),
        throwsFormatException,
      );
      expect(find.byType(AlertDialog), findsNothing);
      expect(controller.scoresViewModel.baseScores.single.courseName, '高等数学');
    });

    testWidgets('shows confirmation dialog and respects cancel vs confirm', (
      tester,
    ) async {
      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);
      await controller.scoresViewModel.setScores(const [
        ScoreEntry(
          id: 'orig',
          semester: '2025-2026-1',
          courseName: '保留原成绩',
          scoreText: '90',
          credit: 4,
        ),
      ]);

      final incomingBytes = BackupService.encodeBackupBytes(
        BackupPayload(
          schemaVersion: BackupService.currentSchemaVersion,
          exportedAt: DateTime(2026, 6, 1),
          schedule: const ScheduleResult(semester: '2025-2026-2', courses: []),
          customCourses: const [],
          adjustments: const [],
          scores: const [
            ScoreEntry(
              id: 'restored',
              semester: '2025-2026-2',
              courseName: '新导入成绩',
              scoreText: '99',
              credit: 2,
            ),
          ],
          cetScores: const [],
          exams: const [],
          settings: const AppSettings(),
        ),
      );

      late BuildContext capturedContext;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
          locale: const Locale('zh', 'CN'),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                capturedContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      await tester.pump();

      // Cancel keeps existing data.
      final cancelFuture = BackupPage.importBackupBytes(
        capturedContext,
        controller,
        incomingBytes,
      );
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(await cancelFuture, isFalse);
      expect(controller.scoresViewModel.baseScores.single.courseName, '保留原成绩');

      // Confirm applies restored data.
      final confirmFuture = BackupPage.importBackupBytes(
        capturedContext,
        controller,
        incomingBytes,
      );
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('确认覆盖恢复'));
      await tester.pumpAndSettle();
      expect(await confirmFuture, isTrue);
      expect(controller.scoresViewModel.baseScores.single.courseName, '新导入成绩');
    });

    test('partial write failure rolls back all restored state cleanly', () async {
      final notesRepo = _FailingCourseNotesRepository();
      final controller = await AppController.create(
        loadAssets: false,
        courseNotesRepository: notesRepo,
      );
      addTearDown(controller.dispose);

      await controller.settingsViewModel.update(
        const AppSettings(totalWeeks: 18, colorSetId: 'forest_dew'),
      );
      await controller.scheduleViewModel.replaceAll(
        schedule: ScheduleResult(
          semester: '2025-2026-1',
          courses: [
            CourseBlockData(
              id: 'keep_c1',
              name: '原课程',
              weekday: 2,
              startSection: 3,
              endSection: 4,
              weekSpec: WeekSpec.parse('1-16(周)'),
            ),
          ],
        ),
        customCourses: [
          CourseBlockData(
            id: 'keep_custom',
            name: '原自定义',
            weekday: 4,
            startSection: 1,
            endSection: 2,
            weekSpec: WeekSpec.parse('1-8(周)'),
            isCustom: true,
          ),
        ],
        adjustments: const [
          CourseAdjustment(
            id: 'keep_adj',
            courseId: 'keep_c1',
            courseName: '原课程',
            kind: CourseAdjustmentKind.cancel,
            fromWeek: 3,
          ),
        ],
      );
      await controller.scoresViewModel.setScores(const [
        ScoreEntry(
          id: 'keep_s1',
          semester: '2025-2026-1',
          courseName: '原成绩',
          scoreText: '88',
          credit: 3,
        ),
      ]);
      await controller.scoresViewModel.setCetScores(const [
        CetScoreEntry(
          id: 'keep_cet1',
          examName: '大学英语四级',
          scoreText: '560',
        ),
      ]);
      await controller.examsViewModel.replaceAll(
        synced: [
          ExamEntry(
            id: 'keep_exam1',
            courseName: '原考试',
            startDateTime: DateTime(2027, 6, 20, 9, 0),
            endDateTime: DateTime(2027, 6, 20, 11, 0),
          ),
        ],
        custom: const [],
      );
      await controller.courseNotesViewModel.replaceAll(const [
        CourseNoteData(courseKey: 'orig_note', noteText: '保留笔记'),
      ]);

      notesRepo.shouldFailOnSave = true;

      final payload = BackupPayload(
        schemaVersion: 2,
        exportedAt: DateTime(2026, 6, 2),
        schedule: const ScheduleResult(semester: '2026-2027-1', courses: []),
        customCourses: const [],
        adjustments: const [],
        scores: const [],
        cetScores: const [],
        exams: const [],
        settings: const AppSettings(totalWeeks: 25, colorSetId: 'sakura_mist'),
        courseNotes: const [
          CourseNoteData(courseKey: 'new_note', noteText: '新笔记'),
        ],
        reminderSettings: const ReminderSettings(courseLeadMinutes: 30),
      );

      await expectLater(
        () => BackupPage.applyRestoredPayload(controller, payload),
        throwsStateError,
      );

      expect(controller.settingsViewModel.settings.totalWeeks, 18);
      expect(controller.settingsViewModel.settings.colorSetId, 'forest_dew');
      expect(controller.scheduleViewModel.schedule.courses.single.name, '原课程');
      expect(controller.scheduleViewModel.customCourses.single.name, '原自定义');
      expect(controller.scheduleViewModel.adjustments.single.id, 'keep_adj');
      expect(controller.scoresViewModel.baseScores.single.courseName, '原成绩');
      expect(controller.scoresViewModel.cetScores.single.examName, '大学英语四级');
      expect(controller.examsViewModel.allExams.single.courseName, '原考试');
      expect(
        controller.courseNotesViewModel.allNotes.single.courseKey,
        'orig_note',
      );
    });
  });

  group('JWC CET & Exam table structural guards', () {
    test('parseCetScoresHtml throws when table/headers missing and returns empty on valid empty table', () {
      expect(
        () => NjustJwcService.parseCetScoresHtml(
          '<html><body><div>维护中</div></body></html>',
        ),
        throwsFormatException,
      );
      expect(
        () => NjustJwcService.parseCetScoresHtml(
          '<table><tr><th>学年学期</th><th>操作</th></tr></table>',
        ),
        throwsFormatException,
      );

      const validEmpty = '''
      <table id="dataList">
        <tr><th>序号</th><th>考级课程</th><th>总成绩</th><th>考试日期</th></tr>
        <tr><td colspan="4">未查询到数据</td></tr>
      </table>
      ''';
      expect(NjustJwcService.parseCetScoresHtml(validEmpty), isEmpty);
    });

    test('parseExamsHtml rejects missing/unrelated/score tables and accepts valid empty exam table', () {
      expect(
        () => NjustJwcService.parseExamsHtml(
          '<html><body><div>loading</div></body></html>',
        ),
        throwsFormatException,
      );
      expect(
        () => NjustJwcService.parseExamsHtml(
          '<table id="filter"><tr><th>学年学期</th><th>校区</th></tr><tr><td>2025-2026-2</td><td>南京</td></tr></table>',
        ),
        throwsFormatException,
      );
      expect(
        () => NjustJwcService.parseExamsHtml(
          '<table id="dataList"><tr><th>开课学期</th><th>课程名称</th><th>成绩</th><th>学分</th></tr></table>',
        ),
        throwsFormatException,
      );

      const validEmptyExam = '''
      <table id="dataList">
        <tr><th>课程编号</th><th>课程名称</th><th>考试时间</th><th>考场</th><th>座位号</th><th>校区</th></tr>
        <tr><td colspan="6">未查询到数据</td></tr>
      </table>
      ''';
      expect(NjustJwcService.parseExamsHtml(validEmptyExam), isEmpty);
    });

    test('fetchCetScores and fetchExams throw FormatException on persistent invalid HTML and fetchExams retries GET when filter table only', () async {
      final brokenClient = MockClient((req) async {
        return http.Response.bytes(
          gbk.encode('<html><head><title>提示</title></head><body><table id="filter"><tr><th>查询条件</th></tr></table></body></html>'),
          200,
          headers: {'content-type': 'text/html;charset=GBK'},
        );
      });
      final brokenJwc = NjustJwcService(NjustSession(client: brokenClient));
      await expectLater(brokenJwc.fetchCetScores(), throwsFormatException);
      await expectLater(brokenJwc.fetchExams(), throwsFormatException);

      var getFallbackCalled = false;
      final fallbackClient = MockClient((req) async {
        if (req.url.path == '/njlgdx/xsks/xsksap_list' &&
            req.method == 'POST') {
          return http.Response.bytes(
            gbk.encode('<html><body><table><tr><th>学年学期</th></tr></table></body></html>'),
            200,
            headers: {'content-type': 'text/html;charset=GBK'},
          );
        }
        if (req.url.path == '/njlgdx/xsks/xsksap_list' &&
            req.method == 'GET') {
          getFallbackCalled = true;
          return http.Response.bytes(
            gbk.encode('''
              <html><body><table id="dataList">
                <tr><th>课程编号</th><th>课程名称</th><th>考试时间</th><th>考场</th><th>座位号</th></tr>
                <tr><td>CS101</td><td>编译原理</td><td>2027-06-18 09:00-11:00</td><td>四工 A101</td><td>7</td></tr>
              </table></body></html>
            '''),
            200,
            headers: {'content-type': 'text/html;charset=GBK'},
          );
        }
        return http.Response('Not found', 404);
      });
      final okJwc = NjustJwcService(NjustSession(client: fallbackClient));
      final exams = await okJwc.fetchExams();
      expect(getFallbackCalled, isTrue);
      expect(exams.single.courseName, '编译原理');
    });
  });

  group('Foreground & Background sync consistency', () {
    Future<(LoginViewModel, _MutableSyncJwc, ScoresViewModel, ExamsViewModel)>
        createLoginRig({String savedStudentId = '923106840001'}) async {
      await SettingsRepository().saveLastStudentId(savedStudentId);
      await SettingsRepository().saveIsLoggedIn(true);
      await ScoresRepository().saveCetScores(const [
        CetScoreEntry(
          id: 'cet_saved',
          examName: '大学英语四级',
          scoreText: '568',
        ),
      ]);
      await ExamsRepository().saveSyncedExams([
        ExamEntry(
          id: 'exam_saved',
          courseName: '计算机网络',
          startDateTime: DateTime(2027, 6, 20, 9, 0),
          endDateTime: DateTime(2027, 6, 20, 11, 0),
        ),
      ]);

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

      final jwc = _MutableSyncJwc(NjustSession());
      final loginVm = LoginViewModel(
        session: NjustSession(),
        settingsRepository: SettingsRepository(),
        scheduleViewModel: scheduleVm,
        scoresViewModel: scoresVm,
        examsViewModel: examsVm,
        settingsViewModel: settingsVm,
        jwcFactory: (_) => jwc,
      );
      await loginVm.initialize();
      loginVm.setAuthenticatedForTest(true);
      return (loginVm, jwc, scoresVm, examsVm);
    }

    test('manual sync preserves existing CET on empty response unless account changed, and handles exam errors vs valid empty', () async {
      final (loginVm, jwc, scoresVm, examsVm) = await createLoginRig();
      jwc.cetScores = const [];
      jwc.examError = const FormatException('exam table missing');

      final ok = await loginVm.syncWithExistingSession();
      expect(ok, isTrue);
      expect(scoresVm.cetScores.single.examName, '大学英语四级');
      expect(loginVm.statusMessage, contains('四六级/考级 1 条'));
      expect(loginVm.statusMessage, contains('考试安排暂未同步'));
      expect(examsVm.allExams.single.courseName, '计算机网络');

      // Confirmed valid empty exam table clears exams on manual sync.
      jwc.examError = null;
      jwc.exams = const [];
      final ok2 = await loginVm.syncWithExistingSession();
      expect(ok2, isTrue);
      expect(examsVm.allExams, isEmpty);
      expect(scoresVm.cetScores.single.examName, '大学英语四级');
    });

    test('BackgroundSyncService isolates exam errors and preserves upcoming exams in native widget snapshot', () async {
      await SettingsRepository().saveIsLoggedIn(true);
      final futureExam = ExamEntry(
        id: 'bg_keep_exam',
        courseName: '数据库系统',
        startDateTime: DateTime(2027, 6, 25, 14, 0),
        endDateTime: DateTime(2027, 6, 25, 16, 0),
        room: '四工B201',
        seat: '9',
      );
      await ExamsRepository().saveSyncedExams([futureExam]);

      final jwc = _MutableSyncJwc(NjustSession())
        ..examError = const FormatException('exam table missing');
      final bridge = _RecordingBgBridge();

      final outcome = await BackgroundSyncService.runSync(
        bridge: bridge,
        jwcOverride: jwc,
      );

      expect(outcome.success, isFalse);
      expect(outcome.wroteData, isTrue);
      expect(bridge.finished, isTrue);
      expect(bridge.finishSuccess, isFalse);
      expect(outcome.summary, contains('考试 1 场'));
      expect(outcome.summary, contains('考试安排暂未同步'));
      final stored = await ExamsRepository().loadSyncedExams();
      expect(stored.single.courseName, '数据库系统');

      expect(bridge.lastWidgetPayloadJson, isNotNull);
      final widgetPayload =
          jsonDecode(bridge.lastWidgetPayloadJson!) as Map<String, dynamic>;
      final upcoming = widgetPayload['exams'] as List<dynamic>;
      expect(upcoming, hasLength(1));
      expect((upcoming.single as Map<String, dynamic>)['courseName'], '数据库系统');
    });

    test('BackgroundSyncService preserves upcoming exams in native snapshot when fetchExams returns valid empty list', () async {
      await SettingsRepository().saveIsLoggedIn(true);
      final futureExam = ExamEntry(
        id: 'bg_empty_keep_exam',
        courseName: '操作系统',
        startDateTime: DateTime(2027, 6, 28, 9, 0),
        endDateTime: DateTime(2027, 6, 28, 11, 0),
        room: '四工A202',
        seat: '5',
      );
      await ExamsRepository().saveSyncedExams([futureExam]);

      final jwc = _MutableSyncJwc(NjustSession())..exams = const [];
      final bridge = _RecordingBgBridge();

      final outcome = await BackgroundSyncService.runSync(
        bridge: bridge,
        jwcOverride: jwc,
      );

      expect(outcome.success, isTrue);
      expect(outcome.summary, contains('考试 1 场'));
      final stored = await ExamsRepository().loadSyncedExams();
      expect(stored.single.courseName, '操作系统');

      final widgetPayload =
          jsonDecode(bridge.lastWidgetPayloadJson!) as Map<String, dynamic>;
      final snapshotExams = widgetPayload['exams'] as List<dynamic>;
      expect(snapshotExams, hasLength(1));
      expect((snapshotExams.single as Map<String, dynamic>)['courseName'], '操作系统');
    });
  });
}
