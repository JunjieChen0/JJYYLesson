import 'dart:async';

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
import 'package:njust_schedule/services/pending_qr_login.dart';
import 'package:njust_schedule/views/login_page.dart';
import 'package:njust_schedule/views/wechat_login_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _loginPage = '<html><title>统一身份认证平台</title>'
    '<form id="qrLoginForm" action="/authserver/login">'
    '<input type="hidden" name="lt" value="" />'
    '<input type="hidden" name="uuid" value="" />'
    '<input type="hidden" name="cllt" value="qrLogin" />'
    '<input type="hidden" name="dllt" value="generalLogin" />'
    '<input type="hidden" name="execution" value="e1s1" />'
    '<input type="hidden" name="_eventId" value="submit" /></form>'
    '<form id="pwdFromId" action="/authserver/login">'
    '<input type="hidden" name="execution" value="e1s1" /></form></html>';

/// 学校给手机浏览器返回的登录页，里面没有扫码表单。
const _mobileLoginPage = '<html><title>统一身份认证平台</title>'
    '<form id="pwdFromId" action="/authserver/login">'
    '<input type="hidden" name="execution" value="e1s1" /></form></html>';

/// 模拟学校的统一认证与教务系统。
class _School {
  String status = '0';
  bool acceptLogin = true;
  bool ticketValid = true;
  String mainPage =
      '<html><div id="Top1_divLoginName">某同学(900000000001)</div></html>';
  Map<String, String>? submitted;
  int tokens = 0;
  Future<void>? beforeProbe;

  late final MockClient client = MockClient((req) async {
    http.Response html(String body) => http.Response(body, 200,
        headers: {'content-type': 'text/html; charset=utf-8'});
    http.Response redirect(String to, [String? cookie]) =>
        http.Response('', 302, headers: {
          'location': to,
          'set-cookie': ?cookie,
        });

    if (req.method == 'HEAD') await beforeProbe;
    if (req.url.host == 'ids.njust.edu.cn') {
      switch (req.url.path) {
        case '/authserver/qrCode/getToken':
          tokens++;
          return html('QR-token$tokens');
        case '/authserver/qrCode/getStatus.htl':
          return html(status);
        case '/authserver/login':
          final hasTicket =
              (req.headers['Cookie'] ?? req.headers['cookie'] ?? '')
                  .contains('CASTGC');
          if (req.method == 'POST') {
            submitted = Uri.splitQueryString(req.body);
            if (!acceptLogin) return html(_loginPage);
            return redirect(
              'https://bkjw.njust.edu.cn/njlgdx/indexsso.jsp?ticket=ST-1',
              'CASTGC=TGT-1; Path=/authserver; Secure',
            );
          }
          if (hasTicket && ticketValid) {
            return redirect(
              'https://bkjw.njust.edu.cn/njlgdx/indexsso.jsp?ticket=ST-2',
            );
          }
          final isMobile = req.headers.entries.any((h) =>
              h.key.toLowerCase() == 'user-agent' &&
              h.value.contains('Mobile'));
          return html(isMobile ? _mobileLoginPage : _loginPage);
      }
    }
    if (req.url.path == '/njlgdx/indexsso.jsp') {
      return req.url.queryParameters.containsKey('ticket')
          ? redirect(
              'https://bkjw.njust.edu.cn/njlgdx/framework/xsMain.jsp',
              'JSESSIONID=new; Path=/njlgdx',
            )
          : redirect(
              'https://ids.njust.edu.cn/authserver/login'
              '?service=http%3A%2F%2Fbkjw.njust.edu.cn%2Fnjlgdx%2Findexsso.jsp',
            );
    }
    if (req.url.path == '/njlgdx/framework/xsMain.jsp') return html(mainPage);
    return html('<html></html>');
  });
}

/// Answers only when told to.
class _SlowJwc extends _FakeJwc {
  _SlowJwc(super.session, this.gate);

  final Future<void> gate;

  @override
  Future<List<ScoreEntry>> fetchScores({String? semester}) async {
    await gate;
    return super.fetchScores(semester: semester);
  }
}

class _FakeJwc extends NjustJwcService {
  _FakeJwc(super.session);

  @override
  Future<List<ScoreEntry>> fetchScores({String? semester}) async => const [
        ScoreEntry(
          id: 's1',
          semester: '2026-2027-1',
          courseName: '大学物理',
          scoreText: '88',
          credit: 4,
        ),
      ];

  @override
  Future<List<CetScoreEntry>> fetchCetScores() async => const [];

  @override
  Future<List<ExamEntry>> fetchExams({String? semester}) async => const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final vault = <String, String>{};

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    vault.clear();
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

  group('session', () {
    test('creates a link that WeChat can open', () async {
      final school = _School();
      final request = await NjustSession(client: school.client).startQrLogin();

      expect(
        request.link.toString(),
        'https://ids.njust.edu.cn/authserver/qrCode/qrCodeLogin.do?uuid=QR-token1',
      );
    });

    test('maps every status and treats unknown answers as waiting', () async {
      final school = _School();
      final session = NjustSession(client: school.client);
      final request = await session.startQrLogin();

      for (final (raw, expected) in const [
        ('0', QrLoginStatus.waiting),
        ('1', QrLoginStatus.confirmed),
        ('2', QrLoginStatus.scanned),
        ('3', QrLoginStatus.expired),
        ('<html>', QrLoginStatus.waiting),
      ]) {
        school.status = raw;
        expect(await session.checkQrLogin(request), expected, reason: raw);
      }
    });

    test('submits the confirmed code and reads the student ID', () async {
      final school = _School();
      final session = NjustSession(client: school.client);
      final request = await session.startQrLogin();

      final id = await session.completeQrLogin(request);

      expect(id, '900000000001');
      expect(school.submitted!['uuid'], 'QR-token1');
      expect(school.submitted!['cllt'], 'qrLogin');
      expect(school.submitted!['execution'], 'e1s1');
      expect(school.submitted!['rememberMe'], 'true');
      expect(school.submitted!.containsKey('password'), isFalse);
    });

    test('returns null when no page shows the student ID', () async {
      final school = _School()..mainPage = '<html>电话 13800000000</html>';
      final session = NjustSession(client: school.client);

      expect(
        await session.completeQrLogin(await session.startQrLogin()),
        isNull,
      );
    });

    test('fails when the school does not accept the code', () async {
      final school = _School()..acceptLogin = false;
      final session = NjustSession(client: school.client);
      final request = await session.startQrLogin();

      await expectLater(
        session.completeQrLogin(request),
        throwsA(isA<IdsLoginException>()),
      );
    });

    test('ending on the error page of the school is not a sign-in', () async {
      final school = _School();
      final session = NjustSession(client: school.client);
      await session.completeQrLogin(await session.startQrLogin());
      expect(await session.renewFromTicket(), isTrue);

      school.mainPage = '<html><title>出错啦</title><div class="error-page">'
          '<img id="errorImg" alt="500"></div></html>';
      expect(await session.renewFromTicket(), isFalse);
      final fresh = NjustSession(client: school.client);
      await expectLater(
        fresh.completeQrLogin(await fresh.startQrLogin()),
        throwsA(isA<IdsLoginException>()),
      );
    });

    test('renews the session only while the school ticket is valid', () async {
      final school = _School();
      final session = NjustSession(client: school.client);
      expect(await session.renewFromTicket(), isFalse);

      await session.completeQrLogin(await session.startQrLogin());
      expect(await session.renewFromTicket(), isTrue);

      school.ticketValid = false;
      expect(await session.renewFromTicket(), isFalse);
    });
  });

  test('finds the student ID by label or login name only', () {
    expect(NjustSession.parseStudentId('<p>学号：900000000002</p>'),
        '900000000002');
    expect(
      NjustSession.parseStudentId(
        '<table><tr><td>学号</td> <td>900000000003</td></tr></table>',
      ),
      '900000000003',
    );
    expect(NjustSession.parseStudentId('<p>13800000000</p>'), isNull);
    expect(NjustSession.parseStudentId('<p>课程号：900000000004</p>'), isNull);
  });

  Future<AppController> create(_School school) async {
    final controller = await AppController.create(
      loadAssets: false,
      session: NjustSession(client: school.client),
      jwcFactory: _FakeJwc.new,
    );
    addTearDown(controller.dispose);
    return controller;
  }

  Future<bool> signIn(AppController controller) async {
    final vm = controller.loginViewModel;
    final session = await vm.createQrSession();
    final id = await session.completeQrLogin(await session.startQrLogin());
    return vm.loginAndSyncAll(
      studentId: id!,
      password: '',
      syncSchedule: false,
      signedInSession: session,
    );
  }

  group('view model', () {
    test('what arrives after signing out is not kept', () async {
      final gate = Completer<void>();
      final controller = await AppController.create(
        loadAssets: false,
        session: NjustSession(client: _School().client),
        jwcFactory: (session) => _SlowJwc(session, gate.future),
      );
      addTearDown(controller.dispose);
      final vm = controller.loginViewModel;
      final sync = vm.syncWithExistingSession(syncSchedule: false);
      await pumpEventQueue();
      await vm.logout(clearCachedData: true);
      gate.complete();
      expect(await sync, isFalse);
      expect(controller.scoresViewModel.baseScores, isEmpty);
    });

    test('signing out while the route is looked at stays signed out', () async {
      final school = _School();
      final gate = Completer<void>();
      final controller = await create(school);
      expect(await signIn(controller), isTrue);
      final vm = controller.loginViewModel;
      vm.doubtRoute(http.ClientException('gone'));
      school.beforeProbe = gate.future;
      final sync = vm.syncWithExistingSession(syncSchedule: false);
      await pumpEventQueue();
      await vm.logout();
      gate.complete();
      expect(await sync, isFalse);
      expect(vm.isAuthenticated, isFalse);
      expect(vm.hasSessionCookies, isFalse);
    });

    test('an unfinished code leaves the current session alone', () async {
      final controller = await create(_School());
      final vm = controller.loginViewModel;

      await (await vm.createQrSession()).startQrLogin();

      expect(vm.hasSessionCookies, isFalse);
      expect(vm.isAuthenticated, isFalse);
    });

    test('signs in and syncs without any password', () async {
      final controller = await create(_School());

      expect(await signIn(controller), isTrue);

      final vm = controller.loginViewModel;
      expect(vm.isAuthenticated, isTrue);
      expect(vm.lastStudentId, '900000000001');
      expect(vm.hasSessionCookies, isTrue);
      expect(controller.scoresViewModel.baseScores, hasLength(1));
      expect(vault, isEmpty);
    });

    test('keeps the saved password of the same account', () async {
      final controller = await create(_School());
      await signIn(controller);
      vault.addAll({'ids_student_id': '900000000001', 'ids_password': 'pw'});

      expect(await signIn(controller), isTrue);
      expect(vault['ids_password'], 'pw');
    });

    test('drops the saved password of another account', () async {
      final school = _School();
      final controller = await create(school);
      await signIn(controller);
      vault.addAll({'ids_student_id': '900000000001', 'ids_password': 'pw'});
      school.mainPage = '<html><p>学号：900000000009</p></html>';

      expect(await signIn(controller), isTrue);
      expect(controller.loginViewModel.lastStudentId, '900000000009');
      expect(vault, isEmpty);
    });

    test('renews an expired session without a password', () async {
      final school = _School();
      final controller = await create(school);
      await signIn(controller);

      expect(await controller.loginViewModel.trySilentIdsRelogin(), isTrue);
      school.ticketValid = false;
      expect(await controller.loginViewModel.trySilentIdsRelogin(), isFalse);
    });
  });

  group('page', () {
    Future<AppController> open(
      WidgetTester tester,
      _School school, {
      WechatLoginPage page = const WechatLoginPage(syncSchedule: false),
    }) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final controller = (await tester.runAsync(() => create(school)))!;
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<bool>(
                    builder: (_) => page,
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return controller;
    }

    testWidgets('signs in and closes after the code is confirmed',
        (tester) async {
      final school = _School();
      final controller = await open(tester, school);
      expect(find.byKey(const ValueKey('wechat_login_send')), findsOneWidget);
      expect(find.byKey(const ValueKey('wechat_login_qr')), findsOneWidget);

      school.status = '1';
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(find.byType(WechatLoginPage), findsNothing);
      expect(controller.loginViewModel.isAuthenticated, isTrue);
    });

    testWidgets('offers a new code when the old one expired', (tester) async {
      final school = _School();
      await open(tester, school);
      school.status = '3';
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('wechat_login_send')), findsNothing);

      school.status = '0';
      await tester.tap(find.byKey(const ValueKey('wechat_login_retry')));
      await tester.pumpAndSettle();
      expect(school.tokens, 2);
      expect(find.byKey(const ValueKey('wechat_login_send')), findsOneWidget);
    });

    testWidgets('asks for the student ID when it cannot be read',
        (tester) async {
      final school = _School()..mainPage = '<html></html>';
      final controller = await open(tester, school);
      school.status = '1';
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 1));

      await tester.enterText(
        find.byKey(const ValueKey('wechat_login_student_id')),
        '900000000005',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('wechat_login_id_ok')));
      await tester.pumpAndSettle();

      expect(controller.loginViewModel.lastStudentId, '900000000005');
    });

    testWidgets('stops asking the school after leaving the page',
        (tester) async {
      final school = _School();
      final controller = await open(tester, school);
      await tester.pageBack();
      await tester.pumpAndSettle();

      school.status = '1';
      await tester.pump(const Duration(seconds: 5));
      expect(controller.loginViewModel.isAuthenticated, isFalse);
    });

    const webPage = WechatLoginPage(syncSchedule: false, keepPending: true);

    testWidgets('stores nothing unless asked to', (tester) async {
      await open(tester, _School());
      expect(await PendingQrLogin.load(), isNull);
    });

    testWidgets('continues the same code after the page was reloaded',
        (tester) async {
      final school = _School();
      await open(tester, school, page: webPage);
      final pending = await PendingQrLogin.load();
      expect(pending!.request.uuid, 'QR-token1');

      // A reload starts over without disposing anything properly.
      await tester.pumpWidget(const SizedBox());
      await pending.save();
      final controller = (await tester.runAsync(() => create(school)))!;
      school.status = '1';
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(home: LoginPage()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(school.tokens, 1);
      expect(school.submitted!['uuid'], 'QR-token1');
      expect(controller.loginViewModel.isAuthenticated, isTrue);
      expect(await PendingQrLogin.load(), isNull);
    });

    testWidgets('forgets the code when the user leaves', (tester) async {
      await open(tester, _School(), page: webPage);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(await PendingQrLogin.load(), isNull);
    });

    testWidgets('forgets the code once it expired', (tester) async {
      final school = _School();
      await open(tester, school, page: webPage);
      school.status = '3';
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(await PendingQrLogin.load(), isNull);
    });
  });

  test('ignores a stored code that is old or damaged', () async {
    final old = DateTime.now()
        .subtract(PendingQrLogin.lifetime)
        .millisecondsSinceEpoch;
    for (final raw in [
      '{"savedAt":$old,"uuid":"QR-1","loginUri":"https://ids.njust.edu.cn/",'
          '"fields":{},"cookies":"[]"}',
      '{"savedAt":1}',
      'x',
    ]) {
      SharedPreferences.setMockInitialValues({PendingQrLogin.storageKey: raw});
      expect(await PendingQrLogin.load(), isNull, reason: raw);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(PendingQrLogin.storageKey), isFalse);
    }
  });
}
