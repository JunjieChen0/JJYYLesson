import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/data/schedule_time_format.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/l10n/l10n.dart';
import 'package:njust_schedule/models/agenda_models.dart';
import 'package:njust_schedule/models/course_adjustment.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/course_category_catalog.dart';
import 'package:njust_schedule/models/course_note.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/models/library_models.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/repositories/agenda_repository.dart';
import 'package:njust_schedule/repositories/course_notes_repository.dart';
import 'package:njust_schedule/repositories/exams_repository.dart';
import 'package:njust_schedule/repositories/schedule_repository.dart';
import 'package:njust_schedule/repositories/scores_repository.dart';
import 'package:njust_schedule/repositories/settings_repository.dart';
import 'package:njust_schedule/services/background_sync_service.dart';
import 'package:njust_schedule/services/library_opac_service.dart';
import 'package:njust_schedule/services/njust_jwc_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/peer_schedule_codec.dart';
import 'package:njust_schedule/services/webdav_backup_service.dart';
import 'package:njust_schedule/views/empty_classroom_page.dart';
import 'package:njust_schedule/views/peer_schedule_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

const _expired = IdsLoginException('会话已过期');
const _rejected = IdsLoginException('用户名或密码有误', credentialsRejected: true);
final _uri = Uri.parse('https://bkjw.njust.edu.cn/x');

class _StreamClient extends http.BaseClient {
  _StreamClient(this.body);

  final Stream<List<int>> body;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      http.StreamedResponse(body, 207);
}

class _FakeSession extends NjustSession {
  bool valid = false;
  bool ticketValid = false;
  int logins = 0;
  Object? loginError;
  Future<void> Function()? duringLogin;

  @override
  Future<bool> renewFromTicket() async => valid = ticketValid;

  @override
  Future<void> login({
    required String username,
    required String password,
    String? captcha,
    bool forceIdsLogin = false,
    bool verifyCredentials = false,
  }) async {
    logins++;
    await duringLogin?.call();
    lastLoginVerifiedCredentials = false;
    final error = loginError;
    if (error != null) throw error;
    valid = true;
    lastLoginVerifiedCredentials = true;
  }
}

class _FakeJwc extends NjustJwcService {
  _FakeJwc(super.session);

  List<ScoreEntry> scores = const [];

  /// Runs while the sync waits for the school, like the user in the app.
  Future<void> Function()? duringFetch;

  void _check() {
    if (!(session as _FakeSession).valid) throw _expired;
  }

  @override
  Future<ScheduleResult> fetchSchedule({
    String? semester,
    CourseCategoryCatalog? catalog,
  }) async {
    _check();
    return const ScheduleResult(semester: '', courses: []);
  }

  @override
  Future<List<ScoreEntry>> fetchScores({String? semester}) async {
    _check();
    await duringFetch?.call();
    return scores;
  }

  @override
  Future<List<ExamEntry>> fetchExams({String? semester}) async => const [];
}

class _FakeBridge implements BackgroundSyncBridge {
  int notices = 0;
  String? payload;

  @override
  Future<({String studentId, String password})> readCredentials() async =>
      (studentId: '1001', password: 'old');

  @override
  Future<void> notify({
    required String category,
    required String title,
    required String body,
    required String route,
  }) async =>
      notices++;

  @override
  Future<void> refreshWidgets([String? payloadJson]) async =>
      payload = payloadJson;

  @override
  Future<void> finish({
    required bool success,
    required String summary,
  }) async {}
}

/// Serves the free classroom page with one unreadable period column.
class _ClassroomSession extends NjustSession {
  String freeRooms = '';

  @override
  Future<String> getHtml(
    Uri uri, {
    Map<String, String>? headers,
    Duration? timeout,
  }) async =>
      '<select name="xnxqh"><option value="2026-2027-1" selected></option>'
      '</select>';

  @override
  Future<String> postFormHtml(
    Uri uri,
    Map<String, String> fields, {
    Map<String, String>? headers,
  }) async {
    if (uri == NjustJwcService.classroomBuildingsAjaxUri) return '[]';
    if (uri == NjustJwcService.freeClassroomJsjyUri) return freeRooms;
    return '<table id="kbtable"><tr><th>教室</th><th>第一大节</th></tr>'
        '<tr><td>I-101</td><td>高等数学</td></tr></table>';
  }
}

CourseBlockData _course(String id) => CourseBlockData(
      id: id,
      name: id,
      weekday: 1,
      startSection: 1,
      endSection: 2,
      weekSpec: WeekSpec.parse('1-16'),
    );

const _systemChannel =
    MethodChannel('com.junjie.jjyylesson/system_integration');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    final vault = <String, String>{};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_systemChannel, (call) async {
      final args = call.arguments as Map<dynamic, dynamic>? ?? const {};
      switch (call.method) {
        case 'vaultSave':
          vault['${args['key']}'] = '${args['value']}';
          return true;
        case 'vaultRead':
          return vault['${args['key']}'];
        case 'vaultDelete':
          vault.remove('${args['key']}');
      }
      return null;
    });
  });

  group('stalled response bodies', () {
    testWidgets('a session request gives up when the body stalls',
        (tester) async {
      Object? error;
      final body = StreamController<List<int>>()..add(utf8.encode('<html>'));
      final session = NjustSession(client: _StreamClient(body.stream));
      unawaited(
        session.getHtml(_uri).then<void>((_) {}, onError: (Object e) {
          error = e;
        }),
      );

      await tester.pump(const Duration(seconds: 24));
      expect(error, isNull);
      await tester.pump(const Duration(seconds: 2));
      expect(error, isA<TimeoutException>());
    });

    testWidgets('a slow body that keeps arriving is not cut off',
        (tester) async {
      String? html;
      final body = StreamController<List<int>>();
      final session = NjustSession(client: _StreamClient(body.stream));
      unawaited(session.getHtml(_uri).then<void>((v) => html = v));

      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(seconds: 20));
        body.add(utf8.encode('$i'));
      }
      unawaited(body.close());
      await tester.pump();
      expect(html, '012345');
    });

    testWidgets('a WebDAV download gives up when the body stalls',
        (tester) async {
      Object? error;
      final body = StreamController<List<int>>()..add(utf8.encode('{'));
      final service = WebDavBackupService(client: _StreamClient(body.stream));
      unawaited(
        service
            .testConnection(const WebDavConfig(username: 'u'), 'p')
            .then<void>((_) {}, onError: (Object e) {
          error = e;
        }),
      );

      await tester.pump(const Duration(seconds: 21));
      expect(error, isA<TimeoutException>());
    });
  });

  group('rejected saved password', () {
    Future<void> runSync(_FakeSession session, _FakeBridge bridge) =>
        BackgroundSyncService.runSync(
          bridge: bridge,
          sessionOverride: session,
          jwcOverride: _FakeJwc(session),
        );

    Future<AppController> create(_FakeSession session) async {
      final controller = await AppController.create(
        loadAssets: false,
        session: session,
        jwcFactory: _FakeJwc.new,
      );
      addTearDown(controller.dispose);
      controller.loginViewModel.setAuthenticatedForTest(true);
      final sys = controller.systemIntegrationService;
      await sys.saveVaultSecret('ids_student_id', '1001');
      await sys.saveVaultSecret('ids_password', 'old');
      return controller;
    }

    test('background sync submits it once and notifies once', () async {
      SharedPreferences.setMockInitialValues({'jjyy_is_logged_in': true});
      final session = _FakeSession()..loginError = _rejected;
      final bridge = _FakeBridge();

      for (var i = 0; i < 3; i++) {
        await runSync(session, bridge);
      }

      expect(session.logins, 1);
      expect(bridge.notices, 1);
    });

    test('background sync still works while the session is valid', () async {
      SharedPreferences.setMockInitialValues({'jjyy_is_logged_in': true});
      final session = _FakeSession()..loginError = _rejected;
      final bridge = _FakeBridge();
      await runSync(session, bridge);

      session.valid = true;
      await runSync(session, bridge);
      session.valid = false;
      await runSync(session, bridge);

      expect(session.logins, 1);
      // The successful sync in between makes the next expiry news again.
      expect(bridge.notices, 2);
    });

    test('network and captcha failures do not block later attempts', () async {
      SharedPreferences.setMockInitialValues({'jjyy_is_logged_in': true});
      final session = _FakeSession();
      final bridge = _FakeBridge();
      for (final error in <Object>[
        http.ClientException('offline'),
        const IdsLoginException('需要验证码', needsCaptcha: true),
      ]) {
        session.loginError = error;
        await runSync(session, bridge);
      }
      session.loginError = null;
      await runSync(session, bridge);

      expect(session.logins, 3);
      expect(session.valid, isTrue);
    });

    test('is shared with the app and cleared by a verified sign-in', () async {
      SharedPreferences.setMockInitialValues({'jjyy_is_logged_in': true});
      final session = _FakeSession()..loginError = _rejected;
      final bridge = _FakeBridge();
      await runSync(session, bridge);
      expect(session.logins, 1);

      final vm = (await create(session)).loginViewModel;
      expect(await vm.trySilentIdsRelogin(), isFalse);
      expect(session.logins, 1);

      session.loginError = null;
      await vm.loginAndSyncAll(studentId: '1001', password: 'new');
      expect(vm.errorMessage, isNull);
      session.valid = false;
      await runSync(session, bridge);
      expect(session.logins, 3);
      expect(session.valid, isTrue);
    });

    test('a rejection seen by the app also stops background sync', () async {
      SharedPreferences.setMockInitialValues({'jjyy_is_logged_in': true});
      final session = _FakeSession()..loginError = _rejected;
      final vm = (await create(session)).loginViewModel;
      expect(await vm.trySilentIdsRelogin(), isFalse);

      await runSync(session, _FakeBridge());
      expect(session.logins, 1);
    });
  });

  group('background sync', () {
    const score = ScoreEntry(
      id: 's1',
      semester: '2026-2027-1',
      courseCode: 'C1',
      courseName: '高等数学',
      scoreText: '90',
      credit: 4,
    );

    /// Writes as the app does: from another engine, past this one's cache.
    Future<void> writeFromApp(String type, String key, Object value) =>
        SharedPreferencesStorePlatform.instance
            .setValue(type, 'flutter.$key', value);

    test('tells the user about a captcha only once', () async {
      SharedPreferences.setMockInitialValues({'jjyy_is_logged_in': true});
      final session = _FakeSession()
        ..loginError = const IdsLoginException('需要验证码', needsCaptcha: true);
      final bridge = _FakeBridge();

      for (var i = 0; i < 3; i++) {
        await BackgroundSyncService.runSync(
          bridge: bridge,
          sessionOverride: session,
          jwcOverride: _FakeJwc(session),
        );
      }

      expect(bridge.notices, 1);

      // A successful sync makes the next one news again.
      session.valid = true;
      for (final valid in [true, false]) {
        session.valid = valid;
        await BackgroundSyncService.runSync(
          bridge: bridge,
          sessionOverride: session,
          jwcOverride: _FakeJwc(session),
        );
      }
      expect(bridge.notices, 2);
    });

    test('keeps the reminders of the agenda', () async {
      SharedPreferences.setMockInitialValues({'jjyy_is_logged_in': true});
      final due = ScheduleTimeFormat.todayBeijing().add(const Duration(days: 3));
      await AgendaRepository().saveTasks([
        AgendaTask(id: 'a', title: '交报告', due: due, remindMinutes: 0),
      ]);
      final session = _FakeSession()..valid = true;
      final bridge = _FakeBridge();
      await BackgroundSyncService.runSync(
        bridge: bridge,
        sessionOverride: session,
        jwcOverride: _FakeJwc(session),
      );
      final reminders =
          (jsonDecode(bridge.payload!) as Map)['reminders'] as List;
      expect(reminders.map((r) => (r as Map)['title']), contains('交报告'));
    });

    test('keeps what the user changed while it was fetching', () async {
      SharedPreferences.setMockInitialValues({
        'jjyy_is_logged_in': true,
        'njust_scores_v1': jsonEncode([score.toJson()]),
      });
      final session = _FakeSession()..valid = true;
      final jwc = _FakeJwc(session)
        ..scores = const [score]
        ..duringFetch = () => writeFromApp(
              'String',
              'njust_scores_v1',
              jsonEncode([
                score.copyWith(included: false).toJson(),
              ]),
            );

      await BackgroundSyncService.runSync(
        bridge: _FakeBridge(),
        sessionOverride: session,
        jwcOverride: jwc,
      );

      final saved = await ScoresRepository().loadScores();
      expect(saved.single.included, isFalse);
    });

    for (final (name, type, key, value) in <(String, String, String, Object)>[
      ('signs out', 'Bool', 'jjyy_is_logged_in', false),
      ('switches accounts', 'String', 'njust_student_id', '2002'),
    ]) {
      test('writes nothing when the user $name meanwhile', () async {
        SharedPreferences.setMockInitialValues({
          'jjyy_is_logged_in': true,
          'njust_student_id': '1001',
        });
        final session = _FakeSession()..valid = true;
        final bridge = _FakeBridge();
        final jwc = _FakeJwc(session)
          ..scores = const [score]
          ..duringFetch = () => writeFromApp(type, key, value);

        await BackgroundSyncService.runSync(
          bridge: bridge,
          sessionOverride: session,
          jwcOverride: jwc,
        );

        expect(await ScoresRepository().loadScores(), isEmpty);
        expect(await SettingsRepository().loadSessionCookies(), isEmpty);
        expect(bridge.notices, 0);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getInt(BackgroundSyncService.dataVersionKey), isNull);
      });
    }

    test('a password refused after switching accounts does not count',
        () async {
      SharedPreferences.setMockInitialValues({
        'jjyy_is_logged_in': true,
        'njust_student_id': '1001',
      });
      final session = _FakeSession()
        ..loginError = _rejected
        ..duringLogin =
            () => writeFromApp('String', 'njust_student_id', '2002');
      final bridge = _FakeBridge();

      await BackgroundSyncService.runSync(
        bridge: bridge,
        sessionOverride: session,
        jwcOverride: _FakeJwc(session),
      );

      expect(await SettingsRepository().loadSavedPasswordRejected(), isFalse);
      expect(bridge.notices, 0);
    });
  });

  group('after a rejected password', () {
    test('a school ticket still renews the session', () async {
      SharedPreferences.setMockInitialValues({
        'jjyy_is_logged_in': true,
        'njust_saved_password_rejected_v1': true,
      });
      final session = _FakeSession()..ticketValid = true;
      await BackgroundSyncService.runSync(
        bridge: _FakeBridge(),
        sessionOverride: session,
        jwcOverride: _FakeJwc(session),
      );
      expect(session.valid, isTrue);

      session.valid = false;
      final controller = await AppController.create(
        loadAssets: false,
        session: session,
        jwcFactory: _FakeJwc.new,
      );
      addTearDown(controller.dispose);
      controller.loginViewModel.setAuthenticatedForTest(true);
      final sys = controller.systemIntegrationService;
      await sys.saveVaultSecret('ids_student_id', '1001');
      await sys.saveVaultSecret('ids_password', 'old');
      expect(await controller.loginViewModel.trySilentIdsRelogin(), isTrue);
      expect(session.logins, 0);
    });

    test('a running app notices what background sync recorded', () async {
      final session = _FakeSession();
      final controller = await AppController.create(
        loadAssets: false,
        session: session,
        jwcFactory: _FakeJwc.new,
      );
      addTearDown(controller.dispose);
      controller.loginViewModel.setAuthenticatedForTest(true);
      final sys = controller.systemIntegrationService;
      await sys.saveVaultSecret('ids_student_id', '1001');
      await sys.saveVaultSecret('ids_password', 'old');

      // Written by another engine: on disk, but not in this one's cache.
      await SharedPreferencesStorePlatform.instance.setValue(
        'Bool',
        'flutter.njust_saved_password_rejected_v1',
        true,
      );
      expect(await controller.loginViewModel.trySilentIdsRelogin(), isFalse);
      expect(session.logins, 0);
    });

    test('a successful sync in the app makes the next expiry news', () async {
      SharedPreferences.setMockInitialValues(
        {'njust_expiry_notice_sent_v1': true},
      );
      final controller = await AppController.create(
        loadAssets: false,
        session: _FakeSession()..valid = true,
        jwcFactory: _FakeJwc.new,
      );
      addTearDown(controller.dispose);
      expect(await controller.loginViewModel.syncWithExistingSession(), isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('njust_expiry_notice_sent_v1'), isFalse);
    });

    for (final (error, language, isRejected) in [
      ('您提供的用户名或者密码有误', 'zh', true),
      ('', 'zh', false),
      ('', 'en', false),
      ('系统繁忙，请稍后再试', 'zh', false),
    ]) {
      test('"$error" ($language) counts as a refusal: $isRejected', () async {
        appL10n = lookupAppLocalizations(Locale(language));
        final session = NjustSession(
          client: MockClient((request) async => http.Response.bytes(
                utf8.encode(
                  request.url.path.endsWith('checkNeedCaptcha.htl')
                      ? '{"isNeed":false}'
                      : '<form id="pwdFromId" action="/authserver/login">'
                          '<input type="hidden" name="execution" value="e1">'
                          '<span id="showErrorTip">$error</span></form>',
                ),
                200,
                headers: {'content-type': 'text/html; charset=utf-8'},
              )),
        );
        await expectLater(
          session.login(username: '1001', password: 'pw', forceIdsLogin: true),
          throwsA(isA<IdsLoginException>().having(
            (e) => e.credentialsRejected,
            'credentialsRejected',
            isRejected,
          )),
        );
      });
    }
  });

  group('damaged local lists', () {
    /// Stores two good items and a bad one, and expects the good ones back.
    Future<void> expectGoodItemsKept(
      String key,
      List<Map<String, dynamic>> good,
      Map<String, dynamic> damage,
      Future<int> Function() countLoaded,
    ) async {
      final raw = jsonEncode([
        good.first,
        {...good.first, ...damage},
        good.last,
      ]);
      SharedPreferences.setMockInitialValues({key: raw});
      expect(await countLoaded(), 2, reason: key);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('${key}_damaged'), raw, reason: key);
    }

    test('one bad item does not lose the others', () async {
      final exams = [
        for (final id in ['a', 'b'])
          ExamEntry.fromJson({'id': id, 'courseName': id}).toJson(),
      ];
      await expectGoodItemsKept(
        'custom_courses',
        [_course('a').toJson(), _course('b').toJson()],
        {'name': 1},
        () async => (await ScheduleRepository().loadCustomCourses()).length,
      );
      await expectGoodItemsKept(
        'course_adjustments',
        [
          for (final id in ['a', 'b'])
            CourseAdjustment.fromJson({'id': id}).toJson(),
        ],
        {'courseName': 1},
        () async => (await ScheduleRepository().loadAdjustments()).length,
      );
      await expectGoodItemsKept(
        'custom_exams',
        exams,
        {'room': 1},
        () async => (await ExamsRepository().loadCustomExams()).length,
      );
      await expectGoodItemsKept(
        'exam_entries',
        exams,
        {'room': 1},
        () async => (await ExamsRepository().loadSyncedExams()).length,
      );
      await expectGoodItemsKept(
        'njust_course_notes_v1',
        [
          for (final key in ['a', 'b'])
            CourseNoteData(courseKey: key, noteText: 'n').toJson(),
        ],
        {'noteText': 1},
        () async => (await CourseNotesRepository().loadNotes()).length,
      );
      await expectGoodItemsKept(
        'njust_scores_v1',
        [
          for (final id in ['a', 'b'])
            ScoreEntry(
              id: id,
              semester: '',
              courseName: id,
              scoreText: '90',
              credit: 1,
            ).toJson(),
        ],
        {'courseName': 1},
        () async => (await ScoresRepository().loadScores()).length,
      );
      await expectGoodItemsKept(
        'jjyy_library_loans_v1',
        [
          for (final id in ['a', 'b'])
            LibraryLoanRecord(
              id: id,
              title: id,
              dueDate: DateTime(2026, 12, 30),
            ).toJson(),
        ],
        {'title': 1},
        () async => (await LibraryOpacService.loadSavedLoans()).length,
      );
    });

    test('adding a course after damage keeps the readable ones', () async {
      SharedPreferences.setMockInitialValues({
        'custom_courses': jsonEncode([
          _course('a').toJson(),
          _course('b').toJson(),
          {..._course('x').toJson(), 'name': 1},
        ]),
      });
      final repo = ScheduleRepository();
      await repo.saveCustomCourses(
        [...await repo.loadCustomCourses(), _course('new')],
      );
      final ids = (await repo.loadCustomCourses()).map((c) => c.id);
      expect(ids, ['a', 'b', 'new']);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('custom_courses_damaged'), contains('"x"'));
    });

    test('unreadable text is kept aside; healthy lists leave no copy',
        () async {
      SharedPreferences.setMockInitialValues({
        'custom_courses': '[{"id":"a"',
        'custom_exams': '[]',
      });
      expect(await ScheduleRepository().loadCustomCourses(), isEmpty);
      expect(await ExamsRepository().loadCustomExams(), isEmpty);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('custom_courses_damaged'), '[{"id":"a"');
      expect(prefs.containsKey('custom_exams_damaged'), isFalse);
    });

    test('notes stored in the older map form still load', () async {
      SharedPreferences.setMockInitialValues({
        'njust_course_notes_v1': jsonEncode({
          '数学': {'noteText': 'n'},
          '物理': {'courseKey': '大学物理', 'noteText': 'n'},
        }),
      });
      final notes = await CourseNotesRepository().loadNotes();
      expect(notes.keys, ['数学', '大学物理']);
      expect(notes['数学']!.courseKey, '数学');
    });

    testWidgets('one bad friend timetable does not hide the others',
        (tester) async {
      final friend = PeerScheduleProfile(
        id: 'p1',
        nickname: '小明',
        slots: const [],
        importedAt: DateTime(2026),
      ).toJson();
      SharedPreferences.setMockInitialValues({
        PeerScheduleCodec.prefsStorageKey: jsonEncode([
          friend,
          {...friend, 'id': 'p2', 'slots': 1},
        ]),
      });
      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(home: PeerSchedulePage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('小明'), findsWidgets);
    });

    test('logging out with data removal also removes the kept copies',
        () async {
      SharedPreferences.setMockInitialValues({'custom_courses': '[1]'});
      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('custom_courses_damaged'), isTrue);

      await controller.loginViewModel.logout(clearCachedData: true);
      expect(prefs.containsKey('custom_courses_damaged'), isFalse);
    });

    test('switching accounts also removes the kept copies', () async {
      SharedPreferences.setMockInitialValues({
        'custom_courses': '[1]',
        'njust_student_id': '1001',
      });
      final controller = await AppController.create(
        loadAssets: false,
        session: _FakeSession(),
        jwcFactory: _FakeJwc.new,
      );
      addTearDown(controller.dispose);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('custom_courses_damaged'), isTrue);
      final ok = await controller.loginViewModel
          .loginAndSyncAll(studentId: '1002', password: 'pw');
      expect(ok, isTrue, reason: controller.loginViewModel.errorMessage);
      expect(prefs.containsKey('custom_courses_damaged'), isFalse);
    });
  });

  group('free classroom parsing', () {
    test('a period without a column is not reported as free', () {
      const html = '<table id="kbtable">'
          '<tr><th>教室</th><th>第一大节</th><th>第二大节</th></tr>'
          '<tr><td>I-101</td><td>高等数学</td><td>&nbsp;</td></tr></table>';
      final room =
          NjustJwcService.parseClassroomTimetableHtml(html, targetWeekday: 1)
              .single;
      expect(room.isFreeForRange(1, 3), isFalse);
      expect(room.isFreeForRange(4, 5), isTrue);
      expect(room.isFreeForRange(6, 7), isFalse);
    });

    test('the noon column does not replace another period', () {
      // Six columns a day, as in analysis/jwc_samples (kbxx_kc_ifr).
      const periods = ['010203', '0405', '0607', '080910', '111213', '14'];
      final html = '<table id="kbtable"><tr><th rowspan="2">教室</th>'
          '<th colspan="6">星期一</th><th colspan="6">星期二</th></tr>'
          '<tr>${[...periods, ...periods].map((p) => '<th>$p</th>').join()}'
          '</tr><tr><td>I-101</td>'
          '${List.filled(2, '<td>课</td><td>课</td><td></td><td></td><td></td><td></td>').join()}'
          '</tr></table>';
      for (final weekday in [1, 2]) {
        final room = NjustJwcService.parseClassroomTimetableHtml(
          html,
          targetWeekday: weekday,
        ).single;
        expect(
          [for (final slot in room.slots) slot.isFree],
          [false, false, true, true, true],
          reason: 'weekday $weekday',
        );
      }
    });

    testWidgets('the free room list settles an unknown period', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final session = _ClassroomSession()
        ..freeRooms = '<table id="dataList"><tr><th>教室名称</th></tr>'
            '<tr><td>I-101</td></tr></table>'
        ..cookieJar.importRawCookieHeader('a=1', domain: 'bkjw.njust.edu.cn');
      final controller =
          await AppController.create(loadAssets: false, session: session);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(
            home: EmptyClassroomPage(initialBigSectionIndex: 1),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('I-101'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('空闲'), findsOneWidget);
    });

    testWidgets('the page shows unreadable periods as unknown', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final session = _ClassroomSession()
        ..cookieJar.importRawCookieHeader('a=1', domain: 'bkjw.njust.edu.cn');
      final controller =
          await AppController.create(loadAssets: false, session: session);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(home: EmptyClassroomPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('I-101'), findsNothing);

      await tester.ensureVisible(find.byType(Switch));
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('I-101'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('状态未知'), findsOneWidget);
      expect(find.text('部分空闲'), findsNothing);

      await tester.tap(find.text('I-101'));
      await tester.pumpAndSettle();
      expect(find.text('高等数学'), findsOneWidget);
      expect(find.text('状态未知'), findsNWidgets(5));
    });
  });
}
