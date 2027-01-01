import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/student_affairs_client.dart';
import 'package:njust_schedule/services/student_affairs_service.dart';
import 'package:njust_schedule/views/student_affairs_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'fake_web_view.dart';

const _dashboard = 'https://xg.njust.edu.cn/dashboard';

void main() {
  late FakeWebView view;
  late List<String> launched;
  late bool casSignedIn;
  late bool isDown;
  late List<Uri> requested;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WebViewPlatform.instance = view = FakeWebView();
    launched = [];
    requested = [];
    casSignedIn = true;
    isDown = false;
    final messenger =
        TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        if (call.method == 'launch') {
          launched.add((call.arguments as Map)['url'] as String);
        }
        return true;
      },
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.junjie.jjyylesson/system_integration'),
      (_) async => null,
    );
  });

  NjustSession createSession() => NjustSession(
        client: MockClient((request) async {
          requested.add(request.url);
          if (isDown && request.url.host == 'xg.njust.edu.cn') {
            return http.Response('', 302, headers: {
              'location':
                  'https://error.njust.edu.cn/errorpage/errorTips502.html',
            });
          }
          if (request.url.host != 'ids.njust.edu.cn') {
            return http.Response('<div id="app"></div>', 200);
          }
          if (!casSignedIn) return http.Response('<form id="pwdFromId">', 200);
          return http.Response('', 302, headers: {
            'location': '${request.url.queryParameters['service']}'
                '?ticket=ST-${requested.length}',
          });
        }),
      );

  group('service', () {
    test('returns the page address with a one-time ticket', () async {
      final session = createSession();
      final uri = await StudentAffairsService(session).createSignedInUri();
      expect('$uri', 'https://xg.njust.edu.cn/sso?ticket=ST-1');
      expect(requested.map((u) => u.scheme), everyElement('https'));
      expect(session.log.exportText(), isNot(contains('ST-1')));
    });

    test('asks for a campus sign-in when CAS has expired', () async {
      casSignedIn = false;
      await expectLater(
        StudentAffairsService(createSession()).createSignedInUri(),
        throwsA(isA<IdsLoginException>()),
      );
    });

    test('an outage is no expired sign-in', () async {
      isDown = true;
      await expectLater(
        StudentAffairsService(createSession()).createSignedInUri(),
        throwsA(
          isA<XgApiException>()
              .having((e) => e.message, 'message', contains('502')),
        ),
      );
    });

    test('decides where addresses open', () {
      StudentAffairsNavigation decide(String url) =>
          StudentAffairsService.decide(Uri.parse(url));
      expect(decide(_dashboard), StudentAffairsNavigation.allow);
      expect(
        decide('https://ehall.njust.edu.cn/x'),
        StudentAffairsNavigation.allow,
      );
      expect(
        decide('https://ids.njust.edu.cn/authserver/login'),
        StudentAffairsNavigation.signIn,
      );
      expect(
        decide('https://ids.njust.edu.cn/authserver/logout?service=x'),
        StudentAffairsNavigation.signOut,
      );
      expect(
        decide('https://xg.njust.edu.cn/login?redirect=/dashboard'),
        StudentAffairsNavigation.signIn,
      );
      for (final url in [
        'https://example.com',
        'https://njust.edu.cn.evil.example',
        'https://evilnjust.edu.cn',
        'http://jwc.njust.edu.cn',
      ]) {
        expect(decide(url), StudentAffairsNavigation.external, reason: url);
      }
      expect(decide('weixin://x'), StudentAffairsNavigation.block);
      expect(decide('file:///data/x'), StudentAffairsNavigation.block);
    });
  });

  Future<void> open(WidgetTester tester, {bool signedIn = true}) async {
    final controller = await AppController.create(
      loadAssets: false,
      session: createSession(),
    );
    addTearDown(controller.dispose);
    if (signedIn) {
      controller.session.cookieJar.saveFromResponse(
        Uri.parse('https://ids.njust.edu.cn/authserver/login'),
        {'set-cookie': 'OTHER=x; Path=/authserver'},
      );
    }
    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const StudentAffairsPage(),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> arrive(WidgetTester tester, String url) async {
    view.delegate.progress(100);
    view.delegate.finished(url);
    view.delegate.urlChange(UrlChange(url: url));
    await tester.pumpAndSettle();
  }

  Future<NavigationDecision> navigate(String url) async =>
      view.delegate.request(NavigationRequest(url: url, isMainFrame: true));

  testWidgets('opens signed in and fits the desktop layout', (tester) async {
    await open(tester);
    expect('${view.loaded.single}', startsWith('https://xg.njust.edu.cn/sso?ticket='));
    expect(find.text('web content'), findsOneWidget);
    await arrive(tester, _dashboard);
    expect(view.scripts.single, contains('width=1024'));
    expect(launched, isEmpty);
  });

  testWidgets('back follows the site, then leaves from its first page', (
    tester,
  ) async {
    await open(tester);
    await arrive(tester, 'https://xg.njust.edu.cn/student/leave');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(view.wentBack, 1);
    expect(find.byType(StudentAffairsPage), findsOneWidget);

    await arrive(tester, _dashboard);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(view.wentBack, 1);
    expect(find.byType(StudentAffairsPage), findsNothing);
  });

  testWidgets('leaving clears the sign-in kept by the site', (tester) async {
    await open(tester);
    await arrive(tester, _dashboard);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(view.cookiesCleared, 1);
    expect(view.storageCleared, 1);
  });

  testWidgets('a login form right after signing in stops with an error', (
    tester,
  ) async {
    await open(tester);
    expect(
      await navigate('https://ids.njust.edu.cn/authserver/login'),
      NavigationDecision.prevent,
    );
    await tester.pumpAndSettle();
    expect(view.loaded, hasLength(1));
    expect(find.text('学工系统暂时无法登录，请稍后重试'), findsOneWidget);

    await tester.tap(find.text('重试'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(view.loaded, hasLength(2));
    expect(view.loaded.last, isNot(view.loaded.first));
    expect(find.text('web content'), findsOneWidget);
    await arrive(tester, _dashboard);
  });

  testWidgets('other sites open outside and signing out leaves', (
    tester,
  ) async {
    await open(tester);
    await arrive(tester, _dashboard);
    expect(
      await navigate('https://example.com/a'),
      NavigationDecision.prevent,
    );
    await tester.pumpAndSettle();
    expect(launched, ['https://example.com/a']);
    expect(await navigate(_dashboard), NavigationDecision.navigate);

    await navigate('https://ids.njust.edu.cn/authserver/logout?service=x');
    await tester.pumpAndSettle();
    expect(find.byType(StudentAffairsPage), findsNothing);
  });

  testWidgets('an expired campus session asks to sign in', (tester) async {
    casSignedIn = false;
    await open(tester);
    expect(find.text('去登录'), findsOneWidget);
    expect(view.loaded, isEmpty);
  });

  testWidgets('asks to sign in without a campus session', (tester) async {
    await open(tester, signedIn: false);
    expect(find.text('登录统一认证后即可打开学工系统'), findsOneWidget);
    expect(requested, isEmpty);
  });
}
