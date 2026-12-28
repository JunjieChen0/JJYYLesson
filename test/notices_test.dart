import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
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

  Future<void> open(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = await AppController.create(loadAssets: false);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => PublicSitePage.openNotices(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  const start = 'https://jwc.njust.edu.cn/1217/list.htm';
  final cover = find.byType(CircularProgressIndicator);

  testWidgets('a notice list stays covered until it is laid out', (
    tester,
  ) async {
    await open(tester);
    expect('${view.loaded.single}', start);
    expect(cover, findsOneWidget);
    view.answer = '"list"';
    view.delegate.finished(start);
    await tester.pump();
    await tester.pump();
    expect(cover, findsNothing);
    expect(view.scripts.single, contains('"previous":"上一页"'));

    view.delegate.started('$start?2');
    await tester.pump();
    expect(cover, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('any other page is shown as it is after a while', (tester) async {
    await open(tester);
    view.answer = '"other"';
    view.delegate.finished(start);
    await tester.pump(const Duration(seconds: 3));
    expect(cover, findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(cover, findsNothing);
  });

  testWidgets('documents open outside', (tester) async {
    await open(tester);
    const file = 'https://jwc.njust.edu.cn/_upload/article/files/a.pdf';
    expect(
      await view.delegate.request(
        const NavigationRequest(url: file, isMainFrame: true),
      ),
      NavigationDecision.prevent,
    );
    expect(launched, [file]);
    expect(
      await view.delegate.request(
        const NavigationRequest(
          url: 'https://jwc.njust.edu.cn/1217/list2.htm',
          isMainFrame: true,
        ),
      ),
      NavigationDecision.navigate,
    );
  });

  testWidgets('a page that turns out to be a download uncovers the last', (
    tester,
  ) async {
    await open(tester);
    view.answer = '"list"';
    view.delegate.finished(start);
    await tester.pump();
    await tester.pump();
    view.delegate.started('https://jwc.njust.edu.cn/x.htm');
    await tester.pump();
    expect(cover, findsOneWidget);
    await view.delegate.request(
      const NavigationRequest(
        url: 'https://jwc.njust.edu.cn/_upload/a.pdf',
        isMainFrame: true,
      ),
    );
    await tester.pump();
    expect(cover, findsNothing);

    view.delegate.started('https://jwc.njust.edu.cn/file');
    await tester.pump(const Duration(seconds: 13));
    expect(cover, findsNothing);
    await view.delegate.request(
      const NavigationRequest(
        url: 'intent://jwc.njust.edu.cn/_upload/a.pdf',
        isMainFrame: true,
      ),
    );
    expect(launched, hasLength(1));
  });

  testWidgets('has the four parts of the site', (tester) async {
    await open(tester);
    for (final (label, path) in [
      ('教师通知', '/1216/list.htm'),
      ('新闻', '/1218/list.htm'),
      ('学院动态', '/1219/list.htm'),
    ]) {
      await tester.tap(find.text(label));
      await tester.pump();
      expect(view.loaded.last.path, path);
    }
  });
}
