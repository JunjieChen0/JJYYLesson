import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/views/library_page.dart';
import 'package:njust_schedule/views/public_site_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'fake_web_view.dart';

void main() {
  late FakeWebView view;
  late List<String> launched;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WebViewPlatform.instance = view = FakeWebView();
    launched = [];
    TestWidgetsFlutterBinding.ensureInitialized()
        .defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        if (call.method == 'launch') {
          launched.add((call.arguments as Map)['url'] as String);
        }
        return true;
      },
    );
  });

  Future<void> open(WidgetTester tester, Widget home) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = await AppController.create(loadAssets: false);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      AppScope(controller: controller, child: MaterialApp(home: home)),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> openJobs(WidgetTester tester) async {
    await open(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => PublicSitePage.openJobs(context),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  testWidgets('the job site changes between its lists', (tester) async {
    await openJobs(tester);
    expect(view.loaded.single.path, '/sub-station/recruitList');
    for (final (label, path) in [
      ('宣讲会', '/sub-station/lectureList'),
      ('岗位', '/sub-station/positionList'),
      ('公告', '/sub-station/notificationList'),
    ]) {
      await tester.tap(find.text(label));
      await tester.pump();
      expect(view.loaded.last.path, path);
      expect(view.loaded.last.queryParameters['xxdm'], '10288');
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('other sites open outside, details go back to the list', (
    tester,
  ) async {
    await openJobs(tester);
    final outside = await view.delegate.request(
      const NavigationRequest(
        url: 'https://mp.weixin.qq.com/s/x',
        isMainFrame: true,
      ),
    );
    expect(outside, NavigationDecision.prevent);
    expect(launched, ['https://mp.weixin.qq.com/s/x']);

    view.delegate.urlChange(
      const UrlChange(
        url: 'https://njust.91job.org.cn/sub-station/recruitmentDetail?a=1',
      ),
    );
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    expect(view.wentBack, 1);
    expect(find.text('web content'), findsOneWidget);
    // The site is still on its way back.
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    expect(view.wentBack, 1);
    expect(find.text('web content'), findsOneWidget);

    view.delegate.urlChange(
      const UrlChange(
        url: 'https://njust.91job.org.cn/sub-station/recruitList?xxdm=10288',
      ),
    );
    // Twice at once closes only this page.
    await Future.wait([
      tester.binding.handlePopRoute(),
      tester.binding.handlePopRoute(),
    ]);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('web content'), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('a failed page can be tried again', (tester) async {
    await openJobs(tester);
    view.delegate.resourceError(
      const WebResourceError(
        errorCode: -2,
        description: 'x',
        isForMainFrame: true,
      ),
    );
    await tester.pump();
    expect(find.text('web content'), findsNothing);
    await tester.tap(find.text('重试'));
    await tester.pump();
    expect(find.text('web content'), findsOneWidget);
    expect(view.loaded, hasLength(2));
  });

  testWidgets('the library page leads to the study rooms', (tester) async {
    await open(tester, const LibraryPage());
    await tester.tap(find.text('研讨室预约'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(view.loaded.single.host, '202.119.83.29');
    expect(find.textContaining('初始密码为空'), findsOneWidget);
  });
}
