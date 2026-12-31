import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/cet_score_entry.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/services/njust_jwc_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/views/teacher_course_query_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _expired = IdsLoginException('会话已过期');

String _casForm({String execution = 'e1s1', String error = ''}) =>
    '<html><title>统一身份认证</title>'
    '<form id="pwdFromId" action="/authserver/login">'
    '<input type="hidden" name="execution" value="$execution" />'
    '<input type="hidden" id="pwdEncryptSalt" value="1234567890123456" />'
    '</form><span id="showErrorTip">$error</span></html>';

class _FakeSession extends NjustSession {
  bool valid = false;
  int logins = 0;
  Object? loginError;
  Object? scoresError;
  Completer<void>? gate;

  @override
  Future<void> login({
    required String username,
    required String password,
    String? captcha,
    bool forceIdsLogin = false,
    bool verifyCredentials = false,
  }) async {
    logins++;
    lastLoginVerifiedCredentials = false;
    await gate?.future;
    final error = loginError;
    if (error != null) throw error;
    valid = true;
    lastLoginVerifiedCredentials = true;
  }

  void check() {
    if (!valid) throw _expired;
  }

  @override
  Future<String> getHtml(
    Uri uri, {
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    check();
    return '<html><select name="xnxqh"><option value="2026-2027-1" selected>'
        '</option></select><select name="jg0101id">'
        '<option value="1">张三</option><option value="2">张四</option>'
        '</select></html>';
  }
}

class _FakeJwc extends NjustJwcService {
  _FakeJwc(super.session);

  @override
  Future<List<ScoreEntry>> fetchScores({String? semester}) async {
    final fake = session as _FakeSession..check();
    final error = fake.scoresError;
    if (error != null) throw error;
    return const [
      ScoreEntry(
        id: 's1',
        semester: '2026-2027-1',
        courseName: '大学物理',
        scoreText: '88',
        credit: 4,
      ),
    ];
  }

  @override
  Future<List<CetScoreEntry>> fetchCetScores() async => const [];

  @override
  Future<List<ExamEntry>> fetchExams({String? semester}) async => const [];
}

Future<(AppController, _FakeSession)> _create({
  bool savePassword = true,
  NjustSession? session,
}) async {
  final fake = _FakeSession();
  final controller = await AppController.create(
    loadAssets: false,
    session: session ?? fake,
    jwcFactory: _FakeJwc.new,
  );
  addTearDown(controller.dispose);
  controller.loginViewModel.setAuthenticatedForTest(true);
  if (savePassword) {
    final sys = controller.systemIntegrationService;
    await sys.saveVaultSecret('ids_student_id', '1001');
    await sys.saveVaultSecret('ids_password', 'pw');
  }
  return (controller, fake);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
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

  Future<String> fetch(_FakeSession session) async {
    session.check();
    return 'data';
  }

  test('auto refresh signs in again when the session expired', () async {
    final (controller, session) = await _create();

    await controller.loginViewModel.autoRefreshScoresAndExams();

    expect(session.logins, 1);
    expect(
      controller.scoresViewModel.baseScores.map((e) => e.courseName),
      ['大学物理'],
    );
    expect(controller.loginViewModel.isBusy, isFalse);
  });

  test('does not sign in while the session is still valid', () async {
    final (controller, session) = await _create();
    session.valid = true;

    final res = await controller.loginViewModel
        .runWithAutoRelogin(() => fetch(session));

    expect(res, 'data');
    expect(session.logins, 0);
  });

  test('rethrows the original error when no password is saved', () async {
    final (controller, session) = await _create(savePassword: false);

    await expectLater(
      controller.loginViewModel.runWithAutoRelogin(() => fetch(session)),
      throwsA(same(_expired)),
    );
    expect(session.logins, 0);
  });

  test('gives up after a single retry', () async {
    final (controller, session) = await _create();
    var attempts = 0;

    await expectLater(
      controller.loginViewModel.runWithAutoRelogin<void>(() async {
        attempts++;
        throw _expired;
      }),
      throwsA(same(_expired)),
    );
    expect(attempts, 2);
    expect(session.logins, 1);
  });

  test('stops submitting a rejected password until a manual sign-in', () async {
    final (controller, session) = await _create();
    final vm = controller.loginViewModel;
    session.loginError =
        const IdsLoginException('用户名或密码有误', credentialsRejected: true);

    for (var i = 0; i < 3; i++) {
      await expectLater(
        vm.runWithAutoRelogin(() => fetch(session)),
        throwsA(same(_expired)),
      );
    }
    expect(session.logins, 1);

    session.loginError = null;
    await vm.loginAndSyncAll(
      studentId: '1001',
      password: 'new',
      syncSchedule: false,
    );
    session.valid = false;
    expect(await vm.runWithAutoRelogin(() => fetch(session)), 'data');
    expect(session.logins, 3);
  });

  test('captcha and network failures do not block later attempts', () async {
    final (controller, session) = await _create();
    final vm = controller.loginViewModel;
    final failures = <Object>[
      const IdsLoginException('需要验证码', needsCaptcha: true),
      http.ClientException('offline'),
    ];
    for (final error in failures) {
      session.loginError = error;
      await expectLater(
        vm.runWithAutoRelogin(() => fetch(session)),
        throwsA(same(_expired)),
      );
    }
    session.loginError = null;

    expect(await vm.runWithAutoRelogin(() => fetch(session)), 'data');
    expect(session.logins, 3);
  });

  test('concurrent requests share one sign-in', () async {
    final (controller, session) = await _create();
    final vm = controller.loginViewModel;
    final gate = session.gate = Completer<void>();

    final all = Future.wait([
      for (var i = 0; i < 3; i++) vm.runWithAutoRelogin(() => fetch(session)),
    ]);
    await pumpEventQueue();
    gate.complete();

    expect(await all, ['data', 'data', 'data']);
    expect(session.logins, 1);
  });

  group('when JWC answers with a server error', () {
    const serverError = JwcServerErrorException('教务系统暂时出错');

    test('waits for the running sign-in and reads again', () async {
      final (controller, session) = await _create();
      final vm = controller.loginViewModel;
      final gate = session.gate = Completer<void>();
      final signIn = vm.trySilentIdsRelogin();
      var attempts = 0;

      final request = vm.runWithAutoRelogin(() async {
        attempts++;
        if (!session.valid) throw serverError;
        return 'data';
      });
      await pumpEventQueue();
      expect(attempts, 1);
      gate.complete();

      expect(await signIn, isTrue);
      expect(await request, 'data');
      expect(attempts, 2);
      expect(session.logins, 1);
    });

    test('still signs in when the session turns out to be gone', () async {
      final (controller, session) = await _create();
      var failed = false;

      final res = await controller.loginViewModel.runWithAutoRelogin(() {
        if (!failed) {
          failed = true;
          throw serverError;
        }
        return fetch(session);
      });

      expect(res, 'data');
      expect(session.logins, 1);
    });

    test('gives up after a single retry without signing in', () async {
      final (controller, session) = await _create();
      var attempts = 0;

      await expectLater(
        controller.loginViewModel.runWithAutoRelogin<void>(() async {
          attempts++;
          throw serverError;
        }),
        throwsA(same(serverError)),
      );
      expect(attempts, 2);
      expect(session.logins, 0);
    });

    test('does not read again after logging out', () async {
      final (controller, _) = await _create();
      final vm = controller.loginViewModel;
      var attempts = 0;

      final pending = expectLater(
        vm.runWithAutoRelogin<void>(() async {
          attempts++;
          throw serverError;
        }),
        throwsA(same(serverError)),
      );
      await vm.logout();
      await pending;
      expect(attempts, 1);
    });
  });

  test('logging out during auto sign-in does not restore the session',
      () async {
    final (controller, session) = await _create();
    final vm = controller.loginViewModel;
    final gate = session.gate = Completer<void>();

    final pending = expectLater(
      vm.runWithAutoRelogin(() => fetch(session)),
      throwsA(same(_expired)),
    );
    await pumpEventQueue();
    await vm.logout();
    session.cookieJar.importRawCookieHeader(
      'JSESSIONID=late',
      domain: 'bkjw.njust.edu.cn',
    );
    gate.complete();
    await pending;

    expect(vm.hasSessionCookies, isFalse);
    expect(vm.isAuthenticated, isFalse);
  });

  testWidgets('teacher lookup recovers from an expired session',
      (tester) async {
    final (controller, session) = await _create();
    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: const MaterialApp(home: TeacherCourseQueryPage()),
      ),
    );

    await tester.enterText(find.byType(TextField), '张');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(session.logins, 1);
    expect(find.text('张三'), findsOneWidget);
    expect(find.text('张四'), findsOneWidget);
  });

  for (final loginFails in [false, true]) {
    test(
        'logging out while a request is pending never signs in again '
        '(login fails: $loginFails)', () async {
      final (controller, session) = await _create();
      final vm = controller.loginViewModel;
      if (loginFails) session.loginError = _expired;
      final request = Completer<String>();

      final pending = expectLater(
        vm.runWithAutoRelogin(() => request.future),
        throwsA(same(_expired)),
      );
      await vm.logout();
      request.completeError(_expired);
      await pending;

      expect(session.logins, 0);
      expect(await vm.trySilentIdsRelogin(), isFalse);
      expect(session.logins, 0);
    });
  }

  test('failed auto sign-in after logout leaves no cookies behind', () async {
    final (controller, session) = await _create();
    final vm = controller.loginViewModel;
    final gate = session.gate = Completer<void>();
    session.loginError = _expired;

    final pending = expectLater(
      vm.runWithAutoRelogin(() => fetch(session)),
      throwsA(same(_expired)),
    );
    await pumpEventQueue();
    await vm.logout();
    session.cookieJar.importRawCookieHeader(
      'CASTGC=late',
      domain: 'ids.njust.edu.cn',
    );
    gate.complete();
    await pending;

    expect(vm.hasSessionCookies, isFalse);
  });

  test('cookies imported during auto sign-in are kept', () async {
    final (controller, session) = await _create();
    final vm = controller.loginViewModel;
    final gate = session.gate = Completer<void>();

    final pending = vm.runWithAutoRelogin(() => fetch(session));
    await pumpEventQueue();
    final import = vm.importRawCookies('JSESSIONID=imported');
    await pumpEventQueue();
    gate.complete();
    await import;
    await pending;

    expect(vm.hasSessionCookies, isTrue);
  });

  test('does not interfere while the user is solving a captcha', () async {
    final (controller, session) = await _create();
    final vm = controller.loginViewModel;
    session.loginError = const IdsLoginException('需要验证码', needsCaptcha: true);
    await vm.loginAndSyncAll(studentId: '1001', password: 'pw');
    expect(vm.needsCaptcha, isTrue);

    expect(await vm.trySilentIdsRelogin(), isFalse);
    expect(session.logins, 1);
  });

  test('rejected password stays blocked when the new one was not saved',
      () async {
    final (controller, session) = await _create();
    final vm = controller.loginViewModel;
    session.loginError =
        const IdsLoginException('用户名或密码有误', credentialsRejected: true);
    expect(await vm.trySilentIdsRelogin(), isFalse);

    // CAS accepts the new password but the sync afterwards fails, so the login
    // page keeps the old one in the vault.
    session
      ..loginError = null
      ..scoresError = http.ClientException('offline');
    final ok = await vm.loginAndSyncAll(
      studentId: '1001',
      password: 'new',
      syncSchedule: false,
    );
    expect(ok, isFalse);

    expect(await vm.trySilentIdsRelogin(), isFalse);
    expect(session.logins, 2);
  });

  test('a network failure does not leave a stale CAS form behind', () async {
    var forms = 0;
    final executions = <String?>[];
    final session = NjustSession(
      client: MockClient((req) async {
        if (req.url.path.endsWith('checkNeedCaptcha.htl')) {
          return http.Response('{"isNeed":false}', 200);
        }
        if (req.method == 'POST') {
          executions.add(req.bodyFields['execution']);
          throw http.ClientException('offline');
        }
        // Finding out the route.
        if (req.method == 'HEAD') return http.Response('', 200);
        forms++;
        return http.Response.bytes(
          utf8.encode(_casForm(execution: 'e$forms')),
          200,
          headers: {
            'content-type': 'text/html; charset=utf-8',
            'set-cookie': 'JSESSIONID=cas; Path=/authserver',
          },
        );
      }),
    );
    final (controller, _) = await _create(session: session);

    await controller.loginViewModel.trySilentIdsRelogin();
    await controller.loginViewModel.trySilentIdsRelogin();

    expect(executions, ['e1', 'e2']);
  });

  test('a captcha demand is not treated as a rejected password', () async {
    final session = NjustSession(
      client: MockClient((req) async {
        if (req.url.path.endsWith('checkNeedCaptcha.htl')) {
          return http.Response('{"isNeed":false}', 200);
        }
        return http.Response.bytes(
          utf8.encode(_casForm(error: req.method == 'POST' ? '请输入验证码' : '')),
          200,
          headers: {'content-type': 'text/html; charset=utf-8'},
        );
      }),
    );

    await expectLater(
      session.login(username: '1001', password: 'pw', forceIdsLogin: true),
      throwsA(
        isA<IdsLoginException>()
            .having((e) => e.needsCaptcha, 'needsCaptcha', isTrue)
            .having((e) => e.credentialsRejected, 'credentialsRejected', isFalse),
      ),
    );
  });

  test('NjustSession flags a password that CAS rejected', () async {
    final session = NjustSession(
      client: MockClient((req) async {
        if (req.url.path.endsWith('checkNeedCaptcha.htl')) {
          return http.Response('{"isNeed":false}', 200);
        }
        return http.Response.bytes(
          utf8.encode(_casForm(error: '用户名或密码有误')),
          200,
          headers: {'content-type': 'text/html; charset=utf-8'},
        );
      }),
    );

    await expectLater(
      session.login(username: '1001', password: 'old', forceIdsLogin: true),
      throwsA(
        isA<IdsLoginException>()
            .having((e) => e.credentialsRejected, 'credentialsRejected', isTrue),
      ),
    );
  });
}
