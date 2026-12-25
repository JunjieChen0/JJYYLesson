import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/cet_score_entry.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/models/course_category_catalog.dart';
import 'package:njust_schedule/services/njust_jwc_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/views/login_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _semester = '2026-2027-1';
const _expired = IdsLoginException('会话已过期');

class _FakeSession extends NjustSession {
  bool valid = true;
  int logins = 0;

  /// Requests still running when a sign-in started.
  int? runningAtLogin;
  int running = 0;
  Object? loginError;

  @override
  Future<void> login({
    required String username,
    required String password,
    String? captcha,
    bool forceIdsLogin = false,
    bool verifyCredentials = false,
  }) async {
    logins++;
    runningAtLogin = running;
    final error = loginError;
    if (error != null) throw error;
    valid = true;
    lastLoginVerifiedCredentials = true;
  }
}

class _FakeJwc extends NjustJwcService {
  _FakeJwc(_FakeSession super.session);

  static final started = <String>[];

  /// Requests that wait until told to answer.
  static final gates = <String, Completer<void>>{};
  static final failures = <String, Object>{};

  static void reset() {
    started.clear();
    gates.clear();
    failures.clear();
  }

  Future<T> _answer<T>(String name, T value) async {
    final fake = session as _FakeSession;
    started.add(name);
    fake.running++;
    try {
      final valid = fake.valid;
      await gates[name]?.future;
      if (!valid) throw _expired;
      final failure = failures[name];
      if (failure != null) throw failure;
      return value;
    } finally {
      fake.running--;
    }
  }

  @override
  Future<ScheduleResult> fetchSchedule({
    String? semester,
    CourseCategoryCatalog? catalog,
  }) async {
    await _answer('schedule', null);
    onSemesterKnown?.call(_semester);
    return _answer(
      'print',
      ScheduleResult(
        semester: _semester,
        courses: [
          CourseBlockData(
            id: 'c1',
            name: '大学物理',
            weekday: 1,
            startSection: 1,
            endSection: 2,
            weekSpec: WeekSpec.parse('1-8周'),
          ),
        ],
      ),
    );
  }

  @override
  Future<DateTime?> fetchSemesterStartDateFromJxzl({String? semester}) =>
      _answer('calendar $semester', DateTime(2026, 9, 7));

  @override
  Future<List<ScoreEntry>> fetchScores({String? semester}) => _answer(
        'scores',
        const [
          ScoreEntry(
            id: 's1',
            semester: _semester,
            courseName: '大学物理',
            scoreText: '88',
            credit: 4,
          ),
        ],
      );

  @override
  Future<List<CetScoreEntry>> fetchCetScores() => _answer('cet', const []);

  @override
  Future<List<ExamEntry>> fetchExams({String? semester}) => _answer(
        'exams $semester',
        [
          ExamEntry(
            id: 'e1',
            courseName: '大学物理',
            startDateTime: DateTime(2099, 1, 5, 9),
            endDateTime: DateTime(2099, 1, 5, 11),
          ),
        ],
      );
}

Future<(AppController, _FakeSession)> _create() async {
  final session = _FakeSession();
  session.cookieJar
      .importRawCookieHeader('JSESSIONID=kept', domain: 'bkjw.njust.edu.cn');
  final controller = await AppController.create(
    loadAssets: false,
    session: session,
    jwcFactory: (s) => _FakeJwc(s as _FakeSession),
  );
  addTearDown(controller.dispose);
  controller.loginViewModel.setAuthenticatedForTest(true);
  final sys = controller.systemIntegrationService;
  await sys.saveVaultSecret('ids_student_id', '1001');
  await sys.saveVaultSecret('ids_password', 'pw');
  return (controller, session);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    _FakeJwc.reset();
    SharedPreferences.setMockInitialValues({
      'njust_student_id': '1001',
      'njust_session_cookies': '',
    });
    final vault = <String, String>{};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.junjie.jjyylesson/system_integration'),
      (call) async {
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
      },
    );
  });

  group('requests', () {
    test('only wait for what they need', () async {
      final (controller, _) = await _create();
      final schedule = _FakeJwc.gates['schedule'] = Completer<void>();
      final print = _FakeJwc.gates['print'] = Completer<void>();

      final sync = controller.loginViewModel.syncWithExistingSession();
      await pumpEventQueue();
      expect(_FakeJwc.started, ['schedule', 'scores', 'cet']);

      schedule.complete();
      await pumpEventQueue();
      expect(_FakeJwc.started.skip(3), unorderedEquals([
        'print',
        'calendar $_semester',
        'exams $_semester',
      ]));

      print.complete();
      expect(await sync, isTrue);
      expect(controller.scheduleViewModel.schedule.courses, hasLength(1));
      expect(
        controller.scheduleViewModel.schedule.semesterStartDate,
        DateTime(2026, 9, 7),
      );
      expect(controller.scoresViewModel.baseScores, hasLength(1));
      expect(controller.examsViewModel.syncedExams, hasLength(1));
    });

    test('one that fails leaves the others alone', () async {
      final (controller, _) = await _create();
      _FakeJwc.failures['schedule'] = const FormatException('坏页面');

      final vm = controller.loginViewModel;
      expect(await vm.syncWithExistingSession(), isTrue);

      expect(vm.errorMessage, contains('坏页面'));
      expect(controller.scoresViewModel.baseScores, hasLength(1));
      expect(controller.examsViewModel.syncedExams, hasLength(1));
      // Without a schedule there is no semester to look up.
      expect(_FakeJwc.started.where((r) => r.startsWith('calendar')), isEmpty);
      expect(_FakeJwc.started, contains('exams null'));
    });

    test('problems are listed in a fixed order', () async {
      final (controller, _) = await _create();
      _FakeJwc.failures
        ..['print'] = const FormatException('课表坏了')
        ..['scores'] = const FormatException('成绩坏了');
      final gate = _FakeJwc.gates['print'] = Completer<void>();

      final vm = controller.loginViewModel;
      final sync = vm.syncWithExistingSession();
      await pumpEventQueue();
      gate.complete();
      expect(await sync, isFalse);

      final message = vm.errorMessage!;
      expect(message.indexOf('课表坏了'), lessThan(message.indexOf('成绩坏了')));
      expect(message, contains('成绩坏了'));
    });

    test('all end before an expired session is renewed once', () async {
      final (controller, session) = await _create();
      session.valid = false;
      final slow = _FakeJwc.gates['cet'] = Completer<void>();

      final sync = controller.loginViewModel.syncWithExistingSession();
      await pumpEventQueue();
      expect(session.logins, 0, reason: 'one request is still running');
      slow.complete();

      expect(await sync, isTrue);
      expect(session.logins, 1);
      expect(session.runningAtLogin, 0);
      expect(controller.scoresViewModel.baseScores, hasLength(1));
    });
  });

  test('the semester is known before the printed schedule arrives', () async {
    final print = Completer<http.Response>();
    final jwc = NjustJwcService(
      NjustSession(
        client: MockClient((req) async {
          if (req.url.path.endsWith('xskb_print.do')) return print.future;
          return http.Response.bytes(
            utf8.encode(
              '<html><title>学期理论课表</title><form id="Form1">'
              '<select name="xnxq01id"><option value="$_semester" selected>'
              '$_semester</option></select></form>'
              '<table id="kbtable"><tr><th></th></tr></table></html>',
            ),
            200,
            headers: {'content-type': 'text/html; charset=utf-8'},
          );
        }),
      ),
    );
    final known = <String>[];
    jwc.onSemesterKnown = known.add;

    final schedule = jwc.fetchSchedule();
    await pumpEventQueue();
    expect(known, [_semester]);

    print.complete(http.Response('', 404));
    expect((await schedule).semester, _semester);
    expect(known, hasLength(1));
  });

  group('signing in again', () {
    Future<bool> resync(AppController controller, {String id = '1001'}) =>
        controller.loginViewModel.loginAndSyncAll(
          studentId: id,
          password: 'pw',
          forceIdsLogin: true,
          reuseSession: true,
        );

    test('is skipped while the session works', () async {
      final (controller, session) = await _create();
      expect(await resync(controller), isTrue);
      expect(session.logins, 0);
      expect(controller.scoresViewModel.baseScores, hasLength(1));
      // Nothing was checked, so nothing may be claimed about the password.
      expect(controller.loginViewModel.lastLoginVerifiedCredentials, isFalse);
    });

    test('happens once when the session expired', () async {
      final (controller, session) = await _create();
      session.valid = false;
      expect(await resync(controller), isTrue);
      expect(session.logins, 1);
      expect(controller.scoresViewModel.baseScores, hasLength(1));
    });

    test('reports the reason when it fails', () async {
      final (controller, session) = await _create();
      session
        ..valid = false
        ..loginError = const IdsLoginException('需要验证码', needsCaptcha: true);
      expect(await resync(controller), isFalse);
      expect(session.logins, 1);
      expect(controller.loginViewModel.needsCaptcha, isTrue);
    });

    test('is not skipped right after a sync that had errors', () async {
      final (controller, session) = await _create();
      _FakeJwc.failures['scores'] = const FormatException('坏页面');
      expect(await resync(controller), isTrue);
      expect(session.logins, 0);

      _FakeJwc.failures.clear();
      expect(await resync(controller), isTrue);
      expect(session.logins, 1);
      expect(controller.loginViewModel.errorMessage, isNull);
    });

    test('is never skipped for another account or without a session', () async {
      final (controller, session) = await _create();
      expect(await resync(controller, id: '1002'), isTrue);
      expect(session.logins, 1);

      session.cookieJar.clear();
      expect(await resync(controller, id: '1002'), isTrue);
      expect(session.logins, 2);
    });

    testWidgets('the page skips it for the saved password only', (
      tester,
    ) async {
      final (controller, session) = await _create();
      Future<void> submit({String? password}) async {
        await tester.pumpWidget(
          AppScope(
            controller: controller,
            // The page closes itself after a sync, so start from a new app.
            child: MaterialApp(
              key: UniqueKey(),
              home: const LoginPage(isGate: false),
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (password != null) {
          await tester.enterText(find.byType(TextField).at(1), password);
          await tester.pump();
        }
        final button = find.byKey(const ValueKey('login_submit_btn'));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();
      }

      await submit();
      expect(session.logins, 0);
      expect(_FakeJwc.started, contains('scores'));

      await submit(password: 'changed');
      expect(session.logins, 1);
    });
  });
}
