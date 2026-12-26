import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/services/innovation_client.dart';
import 'package:njust_schedule/services/lab_client.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/school_site.dart';
import 'package:njust_schedule/services/school_site_client.dart';
import 'package:njust_schedule/views/school_site_page.dart';
import 'package:njust_schedule/widgets/school_site_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'fake_web_view.dart';
import 'school_site_fake_server.dart';

const _lab = 'https://syjx.njust.edu.cn';
const _innovation = 'https://bqw.njust.edu.cn:81';

void main() {
  late FakeWebView view;
  late FakeSchoolSites server;
  late List<String> launched;

  /// The progress bar keeps moving until the page has arrived.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WebViewPlatform.instance = view = FakeWebView();
    server = FakeSchoolSites();
    launched = [];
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

  Future<void> open(
    WidgetTester tester,
    SchoolSite site, {
    bool signedIn = true,
    Uri? uri,
    Future<Uri> Function()? lookUp,
    bool Function(Uri uri)? isDone,
  }) async {
    final session = NjustSession(client: server.client);
    final controller =
        await AppController.create(loadAssets: false, session: session);
    addTearDown(controller.dispose);
    if (signedIn) {
      session.cookieJar.saveFromResponse(
        Uri.parse('https://ids.njust.edu.cn/authserver/login'),
        {'set-cookie': 'OTHER=x; Path=/authserver'},
      );
    }
    final client = switch (site) {
      SchoolSite.lab => LabClient(session),
      SchoolSite.innovation => InnovationClient(session),
    };
    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => openSchoolSite(
                context,
                client,
                uri: uri,
                find: lookUp,
                isDone: isDone,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  Future<void> arrive(
    WidgetTester tester,
    String url, {
    bool settles = true,
  }) async {
    view.delegate.progress(100);
    view.delegate.finished(url);
    view.delegate.urlChange(UrlChange(url: url));
    settles ? await tester.pumpAndSettle() : await settle(tester);
  }

  Future<NavigationDecision> ask(String url) async => view.delegate.request(
        NavigationRequest(url: url, isMainFrame: true),
      );

  testWidgets('the app hands its sign-in to the page', (tester) async {
    await open(tester, SchoolSite.innovation);
    expect(server.signIns, 1);
    final cookie = view.cookies.single;
    expect(cookie.name, 'ASP.NET_SessionId');
    expect(cookie.value, 'bqw1');
    expect(cookie.domain, '$_innovation/');
    expect('${view.loaded.single}', '$_innovation/System/Home/Index');
    expect(find.text('web content'), findsOneWidget);
  });

  testWidgets('a page can be opened directly', (tester) async {
    final uri = Uri.parse('$_innovation/XuanTi/StudentChoose/Choose?xuanTiId=1');
    await open(tester, SchoolSite.innovation, uri: uri);
    expect(view.loaded.single, uri);
    await arrive(tester, '$uri');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(view.wentBack, 0);
    expect(find.byType(SchoolSitePage), findsNothing);
  });

  testWidgets('a page behind a button is looked up, then opened', (
    tester,
  ) async {
    final uri = Uri.parse('$_lab/student/report.aspx?id=1&sid=S1');
    await open(tester, SchoolSite.lab, lookUp: () async {
      expect(server.signIns, 1);
      return uri;
    });
    expect(view.loaded.single, uri);
    await arrive(tester, '$uri');
    // The page could not scroll without its frame.
    expect(view.scripts.last, contains("overflow = 'auto'"));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(view.wentBack, 0);
    expect(find.byType(SchoolSitePage), findsNothing);
  });

  testWidgets('a page that cannot be found can be tried again', (tester) async {
    var tries = 0;
    await open(tester, SchoolSite.lab, lookUp: () async {
      if (tries++ == 0) throw const SchoolSiteException('找不到');
      return Uri.parse('$_lab/student/report.aspx');
    });
    expect(find.text('找不到'), findsOneWidget);
    expect(view.loaded, isEmpty);
    await tester.tap(find.byType(FilledButton));
    await settle(tester);
    expect(view.loaded.single.path, '/student/report.aspx');
  });

  testWidgets('a page that is done returns to the app', (tester) async {
    await open(
      tester,
      SchoolSite.lab,
      lookUp: () async => Uri.parse('$_lab/student/report.aspx?id=1'),
      isDone: (uri) => uri.path == '/student/xkkebiao.aspx',
    );
    await arrive(tester, '$_lab/student/report.aspx?id=1');
    expect(find.byType(SchoolSitePage), findsOneWidget);
    await arrive(tester, '$_lab/student/xkkebiao.aspx?sid=S1');
    expect(find.byType(SchoolSitePage), findsNothing);
  });

  testWidgets('the site is kept on encrypted addresses', (tester) async {
    await open(tester, SchoolSite.innovation);
    expect(
      await ask('http://bqw.njust.edu.cn:81/Item/Declare'),
      NavigationDecision.prevent,
    );
    expect('${view.loaded.last}', '$_innovation/Item/Declare');
    // The site's name in its page head leads here and back when signed in.
    expect(await ask('$_innovation/CXCY/NJUST'), NavigationDecision.navigate);
    expect(launched, isEmpty);
  });

  testWidgets('port 80 is not carried over', (tester) async {
    await open(tester, SchoolSite.lab);
    await ask('http://syjx.njust.edu.cn/help.aspx');
    expect('${view.loaded.last}', '$_lab/help.aspx');
  });

  testWidgets('other sites open in the browser', (tester) async {
    await open(tester, SchoolSite.lab);
    expect(await ask('https://www.njust.edu.cn/'), NavigationDecision.prevent);
    expect(launched, ['https://www.njust.edu.cn/']);
    expect(await ask('intent://x'), NavigationDecision.prevent);
    expect(launched, hasLength(1));
  });

  testWidgets('a login form renews the sign-in once', (tester) async {
    await open(tester, SchoolSite.innovation);
    await arrive(tester, '$_innovation/CXCY/', settles: false);
    expect(server.signIns, 2);
    expect(view.loaded, hasLength(2));
    expect(find.text('web content'), findsOneWidget);

    await arrive(tester, '$_innovation/CXCY/');
    expect(server.signIns, 2);
    expect(find.text('学校的系统暂时无法登录，请稍后重试'), findsOneWidget);
    await tester.tap(find.text('重试'));
    await settle(tester);
    expect(server.signIns, 3);
    expect(find.text('web content'), findsOneWidget);
  });

  testWidgets('asks to sign in without a campus session', (tester) async {
    await open(tester, SchoolSite.lab, signedIn: false);
    expect(find.text('登录统一认证后即可打开'), findsOneWidget);
    expect(server.requests, isEmpty);
  });

  testWidgets('asks to sign in when the campus session expired', (
    tester,
  ) async {
    server.casSignedIn = false;
    await open(tester, SchoolSite.lab);
    expect(find.text('统一认证登录已过期，请重新登录'), findsOneWidget);
    expect(view.loaded, isEmpty);
  });

  testWidgets('back leaves from the first page and clears the sign-in', (
    tester,
  ) async {
    await open(tester, SchoolSite.innovation);
    await arrive(tester, '$_innovation/XuanTi/StudentChoose/Index');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(view.wentBack, 1);

    await arrive(tester, '$_innovation/System/Home/Index');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(view.wentBack, 1);
    expect(find.byType(SchoolSitePage), findsNothing);
    expect(view.cookiesCleared, 1);
    expect(view.storageCleared, 1);
  });

  testWidgets('leaving during the sign-in keeps nothing on the device', (
    tester,
  ) async {
    final page = Completer<Uri>();
    await open(tester, SchoolSite.lab, lookUp: () => page.future);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    page.complete(Uri.parse('$_lab/student/report.aspx'));
    await settle(tester);
    expect(view.cookies, isEmpty);
    expect(view.loaded, isEmpty);
  });

  testWidgets('a closing page leaves the next one signed in', (tester) async {
    await open(tester, SchoolSite.lab);
    await arrive(tester, '$_lab/student/xsDefault.aspx?sid=S1');
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.text('open'));
    await settle(tester);
    expect(view.cookies, hasLength(2));
    expect(view.cookiesCleared, 0);
    expect(view.storageCleared, 0);
    await arrive(tester, '$_lab/student/xsDefault.aspx?sid=S1');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(view.cookiesCleared, 1);
    expect(view.storageCleared, 1);
  });

  testWidgets('back leaves while signing in again', (tester) async {
    final again = Completer<Uri>();
    var tries = 0;
    await open(
      tester,
      SchoolSite.lab,
      lookUp: () async => tries++ == 0
          ? Uri.parse('$_lab/student/report.aspx')
          : await again.future,
    );
    await arrive(tester, '$_lab/student/report.aspx');
    await arrive(tester, '$_lab/student/other.aspx');
    await arrive(tester, '$_lab/index.aspx', settles: false);
    expect(server.signIns, 2);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(view.wentBack, 0);
    expect(find.byType(SchoolSitePage), findsNothing);
    again.complete(Uri.parse('$_lab/student/report.aspx'));
  });

  testWidgets('back first leaves a page inside the frame', (tester) async {
    await open(tester, SchoolSite.lab);
    await arrive(tester, '$_lab/student/xsDefault.aspx?sid=x');
    view.routerHasPrevious = true;
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(view.wentBack, 1);
    view.routerHasPrevious = false;
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SchoolSitePage), findsNothing);
  });

  testWidgets('signing out closes the page', (tester) async {
    await open(tester, SchoolSite.innovation);
    await arrive(tester, '$_innovation/System/Home/Index');
    expect(
      await ask('$_innovation/System/User/Logout/NJUST'),
      NavigationDecision.prevent,
    );
    await tester.pumpAndSettle();
    expect(find.byType(SchoolSitePage), findsNothing);
  });

  testWidgets('the exit button of the lab system closes the page', (
    tester,
  ) async {
    await open(tester, SchoolSite.lab);
    await arrive(tester, '$_lab/student/xsDefault.aspx?sid=x');
    expect(view.scripts.single, contains("getElementById('ibtui')"));
    expect(
      await ask('https://ids.njust.edu.cn/authserver/logout'),
      NavigationDecision.prevent,
    );
    await tester.pumpAndSettle();
    expect(find.byType(SchoolSitePage), findsNothing);
  });

  testWidgets('a login form inside a frame counts as signed out', (
    tester,
  ) async {
    await open(tester, SchoolSite.lab);
    Future<NavigationDecision> frame(String url) async => view.delegate.request(
          NavigationRequest(url: url, isMainFrame: false),
        );
    expect(
      await frame('$_lab/student/xkkebiao.aspx'),
      NavigationDecision.navigate,
    );
    expect(await frame('$_lab/login.aspx'), NavigationDecision.prevent);
    await settle(tester);
    expect(server.signIns, 2);
  });

  testWidgets('a page that cannot be reached can be retried', (tester) async {
    await open(tester, SchoolSite.lab);
    view.delegate.resourceError(
      const WebResourceError(
        errorCode: -2,
        description: 'x',
        isForMainFrame: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('连接失败，请检查网络后重试'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
  });
}
