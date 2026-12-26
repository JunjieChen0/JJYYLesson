import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../services/diagnostic_log.dart';
import '../services/njust_session.dart';
import '../services/school_site.dart';
import '../services/school_site_client.dart';
import '../utils/open_external_link.dart';
import '../widgets/donate_action_button.dart';
import '../widgets/school_site_widgets.dart';
import '../widgets/student_affairs_widgets.dart';
import 'login_page.dart';

/// Shows a school system inside the app, already signed in: the page at [uri],
/// the one [find] returns, or its first page.
class SchoolSitePage extends StatefulWidget {
  const SchoolSitePage({
    super.key,
    required this.client,
    this.uri,
    this.find,
    this.isDone,
  });

  final SchoolSiteClient client;
  final Uri? uri;

  /// Looks up the address of a page that is behind a button.
  final Future<Uri> Function()? find;

  /// Whether the site went back to where the app came from.
  final bool Function(Uri uri)? isDone;

  @override
  State<SchoolSitePage> createState() => _SchoolSitePageState();
}

class _SchoolSitePageState extends State<SchoolSitePage> {
  /// A login form that shows up again this soon means signing in failed.
  static const _signInRetryGap = Duration(seconds: 30);

  /// The lab system changes pages inside a frame, which its address does not
  /// show.
  static const _isFrameAwayScript = '''
(() => {
  const frame = document.querySelector('iframe[name=mainFrame]');
  if (!frame) return 0;
  const path = frame.contentWindow.location.pathname.toLowerCase();
  return path === '/student/index.aspx' ? 0 : 1;
})()
''';

  /// The exit button of the lab system leads to its login form, which looks
  /// the same as an expired sign-in. Going to the CAS logout tells them apart.
  static const _exitScript = '''
(() => {
  const exit = document.getElementById('ibtui');
  if (!exit) return;
  exit.onclick = (event) => {
    event.preventDefault();
    location.href = 'https://ids.njust.edu.cn/authserver/logout';
  };
})();
''';

  /// The pages are made for a frame that scrolls for them. Also measures what
  /// is there, which tells an empty page from one that is not drawn.
  static const _releaseScrollingScript = '''
(() => {
  const body = document.body;
  if (!body) return 'no body';
  body.style.overflow = 'auto';
  return [innerWidth, innerHeight, body.scrollWidth, body.scrollHeight,
    body.innerText.length].join(' ');
})()
''';

  /// How many of these pages there are: a closing one is still there when the
  /// next opens, and they share their cookies.
  static int _openPages = 0;

  /// Clears the storage of all of them.
  static WebViewController? _storage;

  bool _initialized = false;
  WebViewController? _web;
  Uri? _current;

  /// The page that came up first.
  Uri? _landing;
  DateTime? _renewedAt;
  int _progress = 0;
  bool _signingIn = false;
  bool _leaving = false;
  bool _needsLogin = false;
  String? _error;

  SchoolSite get _site => widget.client.site;

  DiagnosticLog get _log => widget.client.session.log;

  @override
  void initState() {
    super.initState();
    _openPages++;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    if (AppScope.of(context).loginViewModel.hasSessionCookies) {
      _signingIn = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _signIn();
      });
    } else {
      _needsLogin = true;
    }
  }

  @override
  void dispose() {
    // The site keeps its sign-in in cookies; do not leave it on the device.
    if (--_openPages == 0) {
      if (_storage case final web?) unawaited(web.clearLocalStorage());
      _storage = null;
      unawaited(WebViewCookieManager().clearCookies());
    }
    super.dispose();
  }

  /// Opens the page with the app's own sign-in, or a new one with [renew].
  Future<void> _signIn({bool renew = false}) async {
    if (renew) _renewedAt = DateTime.now();
    setState(() {
      _signingIn = true;
      _needsLogin = false;
      _error = null;
      _progress = 0;
    });
    try {
      final uri = await AppScope.of(context)
          .loginViewModel
          .runWithAutoRelogin(() async {
        final home = await widget.client.open(renew: renew);
        return await widget.find?.call() ?? widget.uri ?? home;
      });
      final cookies = WebViewCookieManager();
      for (final cookie in widget.client.cookies.toList()) {
        // Nobody clears what is set after the page was left.
        if (!mounted) return;
        await cookies.setCookie(
          WebViewCookie(
            name: cookie.name,
            value: cookie.value,
            domain: '${_site.root}',
            path: cookie.path,
          ),
        );
      }
      if (!mounted) return;
      final web = _web ??= await _createWebView();
      if (!mounted) return;
      _storage = web;
      setState(() => _signingIn = false);
      // Lets the view take its size before the page is laid out.
      await WidgetsBinding.instance.endOfFrame;
      if (mounted) await web.loadRequest(uri);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _signingIn = false;
        _needsLogin = e is IdsLoginException;
        _error = describeSiteError(context, e);
      });
    }
  }

  Future<WebViewController> _createWebView() async {
    final web = WebViewController();
    await web.setJavaScriptMode(JavaScriptMode.unrestricted);
    await web.setNavigationDelegate(
      NavigationDelegate(
        onNavigationRequest: _onNavigationRequest,
        onProgress: (progress) {
          if (mounted) setState(() => _progress = progress);
        },
        onPageFinished: (url) => _onPageFinished(web, url),
        onUrlChange: (change) => _onUrlChange(change.url),
        onWebResourceError: (error) {
          if (!mounted || error.isForMainFrame != true) return;
          _log.warn('学校网页', '打开失败 ${error.errorCode} ${error.description}');
          setState(() => _error = context.l10n.schoolSiteNetworkError);
        },
      ),
    );
    final platform = web.platform;
    if (platform is AndroidWebViewController) {
      // Shows desktop pages scaled down to the screen, with zooming.
      await platform.setUseWideViewPort(true);
      await platform.setOnShowFileSelector(_pickFiles);
    }
    return web;
  }

  Future<void> _onPageFinished(WebViewController web, String url) async {
    if (!mounted || _site != SchoolSite.lab) return;
    final uri = Uri.tryParse(url);
    if (uri == null || _site.isHome(uri)) return web.runJavaScript(_exitScript);
    final size = await web.runJavaScriptReturningResult(_releaseScrollingScript);
    // Only the path: the rest of the address belongs to the sign-in.
    _log.info('学校网页', '已打开 ${uri.path}，尺寸与字数 $size');
  }

  NavigationDecision _onNavigationRequest(NavigationRequest request) {
    final uri = Uri.tryParse(request.url);
    if (!request.isMainFrame) {
      // An expired sign-in shows the login form inside a frame.
      if (uri == null || !_site.needsSignIn(uri)) {
        return NavigationDecision.navigate;
      }
      _onSignInNeeded();
      return NavigationDecision.prevent;
    }
    if (uri == null) return NavigationDecision.prevent;
    switch (_site.decide(uri)) {
      case SchoolSiteNavigation.allow:
        return NavigationDecision.navigate;
      case SchoolSiteNavigation.upgrade:
        _web?.loadRequest(uri.replace(scheme: 'https'));
      case SchoolSiteNavigation.signIn:
        _onSignInNeeded();
      case SchoolSiteNavigation.signOut:
        _leave();
      case SchoolSiteNavigation.external:
        if (mounted) openExternalLink(context, uri);
      case SchoolSiteNavigation.block:
        break;
    }
    return NavigationDecision.prevent;
  }

  void _onUrlChange(String? url) {
    final uri = url == null ? null : Uri.tryParse(url);
    if (uri == null || !mounted) return;
    _current = uri;
    if (_site.needsSignIn(uri)) return _onSignInNeeded();
    _landing ??= uri;
    if (widget.isDone?.call(uri) ?? false) _leave();
  }

  void _leave() {
    if (!mounted || _leaving) return;
    _leaving = true;
    Navigator.pop(context);
  }

  void _onSignInNeeded() {
    if (!mounted || _signingIn) return;
    final last = _renewedAt;
    if (last != null && DateTime.now().difference(last) < _signInRetryGap) {
      setState(() => _error = context.l10n.schoolSiteOpenFailed);
      return;
    }
    _signIn(renew: true);
  }

  Future<List<String>> _pickFiles(FileSelectorParams params) async {
    final files = params.mode == FileSelectorMode.openMultiple
        ? await FilePicker.pickFiles()
        : [?await FilePicker.pickFile()];
    return [for (final file in files) '${file.uri}'];
  }

  Future<void> _openLogin() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const LoginPage(isGate: false)),
    );
    if (mounted && AppScope.of(context).loginViewModel.hasSessionCookies) {
      await _signIn(renew: true);
    }
  }

  Future<void> _handleBack() async {
    final web = _web;
    if (web != null &&
        !_signingIn &&
        _error == null &&
        await _canGoBack(web)) {
      return web.goBack();
    }
    _leave();
  }

  Future<bool> _canGoBack(WebViewController web) async {
    final current = _current;
    if (current == null || !await web.canGoBack()) return false;
    if (widget.uri != null || widget.find != null) {
      return current.path != _landing?.path;
    }
    if (!_site.isHome(current)) return true;
    if (_site != SchoolSite.lab) return false;
    return '${await web.runJavaScriptReturningResult(_isFrameAwayScript)}' ==
        '1';
  }

  void _refresh() {
    if (_error != null) {
      _signIn(renew: true);
    } else {
      _web?.reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final loading = _signingIn || (_error == null && _progress < 100);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              switch (_site) {
                SchoolSite.lab => l10n.featureLabTitle,
                SchoolSite.innovation => l10n.featureInnovationTitle,
              },
            ),
          ),
          actions: [
            IconButton(
              tooltip: l10n.panOpenInBrowser,
              icon: const Icon(Icons.open_in_new_rounded),
              onPressed: () => openExternalLink(context, _site.browserUri),
            ),
            IconButton(
              tooltip: l10n.panRefresh,
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _signingIn || _needsLogin ? null : _refresh,
            ),
            const DonateActionButton(),
          ],
          bottom: loading && !_needsLogin
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(4),
                  child: LinearProgressIndicator(
                    value: _progress == 0 ? null : _progress / 100,
                  ),
                )
              : null,
        ),
        body: SafeArea(top: false, child: _buildBody(l10n)),
      ),
    );
  }

  Widget _buildBody(AppLocalizations l10n) {
    if (_needsLogin) {
      return XgMessage(
        text: _error ?? l10n.schoolSiteNeedsLogin,
        actions: [
          FilledButton.icon(
            onPressed: _openLogin,
            icon: const Icon(Icons.login_rounded),
            label: Text(l10n.panLogin),
          ),
        ],
      );
    }
    if (_error case final error?) {
      return XgMessage(
        text: error,
        actions: [
          FilledButton.icon(
            onPressed: () => _signIn(renew: true),
            icon: const Icon(Icons.refresh_rounded),
            label: Text(l10n.panRetry),
          ),
        ],
      );
    }
    final web = _web;
    return web == null || _signingIn
        ? Center(child: Text(l10n.schoolSiteSigningIn))
        : WebViewWidget(controller: web);
  }
}
