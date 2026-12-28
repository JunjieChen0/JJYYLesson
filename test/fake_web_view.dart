import 'package:material_ui/material_ui.dart';
// ignore: depend_on_referenced_packages
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

/// Records what the app asks of the web view.
class FakeWebView extends WebViewPlatform {
  final loaded = <Uri>[];
  final cookies = <WebViewCookie>[];
  final scripts = <String>[];
  final pages = <({String html, String? baseUrl})>[];
  String? title;
  bool routerHasPrevious = false;

  /// What scripts answer, if not about the router.
  Object? answer;
  int wentBack = 0;
  int cookiesCleared = 0;
  int storageCleared = 0;
  late FakeDelegate delegate;

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) =>
      FakeController(params, this);

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) =>
      delegate = FakeDelegate(params);

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) =>
      FakeWidget(params);

  @override
  PlatformWebViewCookieManager createPlatformCookieManager(
    PlatformWebViewCookieManagerCreationParams params,
  ) =>
      FakeCookies(params, this);
}

class FakeController extends PlatformWebViewController {
  FakeController(super.params, this.view) : super.implementation();

  final FakeWebView view;

  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {}
  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async {}
  @override
  Future<void> loadRequest(LoadRequestParams params) async =>
      view.loaded.add(params.uri);
  @override
  Future<void> loadHtmlString(String html, {String? baseUrl}) async =>
      view.pages.add((html: html, baseUrl: baseUrl));
  @override
  Future<String?> getTitle() async => view.title;
  @override
  Future<Object> runJavaScriptReturningResult(String script) async {
    view.scripts.add(script);
    return view.answer ?? (view.routerHasPrevious ? 1 : 0);
  }
  @override
  Future<void> runJavaScript(String script) async => view.scripts.add(script);
  @override
  Future<bool> canGoBack() async => true;
  @override
  Future<void> goBack() async => view.wentBack++;
  @override
  Future<void> clearLocalStorage() async => view.storageCleared++;
}

class FakeCookies extends PlatformWebViewCookieManager {
  FakeCookies(super.params, this.view) : super.implementation();

  final FakeWebView view;

  @override
  Future<void> setCookie(WebViewCookie cookie) async =>
      view.cookies.add(cookie);
  @override
  Future<bool> clearCookies() async {
    view.cookiesCleared++;
    return true;
  }
}

class FakeWidget extends PlatformWebViewWidget {
  FakeWidget(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => const Text('web content');
}

class FakeDelegate extends PlatformNavigationDelegate {
  FakeDelegate(super.params) : super.implementation();

  late NavigationRequestCallback request;
  late PageEventCallback started;
  late PageEventCallback finished;
  late ProgressCallback progress;
  late UrlChangeCallback urlChange;
  late WebResourceErrorCallback resourceError;

  @override
  Future<void> setOnNavigationRequest(NavigationRequestCallback c) async =>
      request = c;
  @override
  Future<void> setOnPageStarted(PageEventCallback c) async => started = c;
  @override
  Future<void> setOnPageFinished(PageEventCallback c) async => finished = c;
  @override
  Future<void> setOnProgress(ProgressCallback c) async => progress = c;
  @override
  Future<void> setOnUrlChange(UrlChangeCallback c) async => urlChange = c;
  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback c) async =>
      resourceError = c;
}
