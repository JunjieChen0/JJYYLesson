import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../services/network_error.dart';
import '../services/njust_session.dart';
import '../services/student_affairs_client.dart';
import '../services/student_affairs_service.dart';
import '../services/student_affairs_web_theme.dart';
import '../utils/open_external_link.dart';
import '../widgets/donate_action_button.dart';
import 'login_page.dart';

/// Shows a page of the student affairs system inside the app, already signed
/// in: the mobile page at [path], or the whole desktop site without one.
class StudentAffairsPage extends StatefulWidget {
  const StudentAffairsPage({super.key, this.client, this.path, this.title})
      : assert(path == null || client != null);

  final StudentAffairsClient? client;
  final String? path;
  final String? title;

  @override
  State<StudentAffairsPage> createState() => _StudentAffairsPageState();
}

class _StudentAffairsPageState extends State<StudentAffairsPage> {
  /// The desktop site needs this width. The phone shows all of it scaled down
  /// and allows zooming.
  static const _layoutWidth = 1024;
  static const _fitLayoutScript = '''
(() => {
  const fit = () => {
    const meta = document.querySelector('meta[name=viewport]');
    if (!meta) return;
    const content =
        'width=$_layoutWidth, initial-scale=' + screen.width / $_layoutWidth;
    if (meta.content !== content) meta.content = content;
  };
  if (!window.__jjyyFit) {
    window.__jjyyFit = true;
    window.addEventListener('orientationchange', () => setTimeout(fit, 100));
  }
  fit();
})();
''';

  /// A login form that shows up again this soon means signing in failed.
  static const _signInRetryGap = Duration(seconds: 30);

  late final StudentAffairsService _service;
  bool _initialized = false;

  /// Names the mobile site gives pages without a title of their own.
  static const _genericTitles = {'', '学工标准版', '众望升腾'};

  WebViewController? _web;
  String? _pageTitle;
  Uri? _current;
  DateTime? _signedInAt;
  int _progress = 0;
  bool _signingIn = false;
  bool _leaving = false;
  bool _needsLogin = false;
  String? _error;

  bool get _isMobile => widget.path != null;

  /// The school's pages are always light, also when the app is dark.
  late String _themeScript;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scheme = Theme.of(context).colorScheme;
    _themeScript = buildStudentAffairsTheme(
      scheme.brightness == Brightness.light
          ? scheme
          : ColorScheme.fromSeed(seedColor: scheme.primary),
    );
    if (_initialized) return;
    _initialized = true;
    final controller = AppScope.of(context);
    _service = StudentAffairsService(controller.session);
    if (controller.loginViewModel.hasSessionCookies) {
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
    if (_web case final web?) {
      unawaited(web.clearLocalStorage());
      unawaited(WebViewCookieManager().clearCookies());
    }
    super.dispose();
  }

  /// Hands the token to the mobile site the way its own sign-in page does,
  /// before the page itself loads.
  String _buildMobileEntry(XgAccount account) {
    String js(Object value) => jsonEncode(value)
        .replaceAll('<', r'\u003c')
        .replaceAll('\u2028', r'\u2028')
        .replaceAll('\u2029', r'\u2029');
    // Going back to this entry means the page was done; the overview address
    // then closes it.
    final visit = js('${DateTime.now().microsecondsSinceEpoch}');
    return '<script>'
        'if(sessionStorage.getItem("jjyy_visit")===$visit){'
        'location.replace('
        '${js('${StudentAffairsService.mobileRoot}/stuhall')});'
        '}else{'
        'sessionStorage.setItem("jjyy_visit",$visit);'
        'sessionStorage.setItem("token_str",${js(account.token)});'
        'sessionStorage.setItem("userLevel_str",${js(account.level)});'
        'sessionStorage.setItem("userInfo_obj",'
        '${js(jsonEncode(account.profile))});'
        'location.replace('
        '${js('${StudentAffairsService.mobileRoot}${widget.path}')});'
        '}</script>';
  }

  /// The page to open: an address for the desktop site, or an entry document
  /// for the mobile one. Both sign the page in.
  Future<({Uri? uri, String html})> _prepare() async {
    final loginVm = AppScope.of(context).loginViewModel;
    if (!_isMobile) {
      final uri = await loginVm.runWithAutoRelogin(_service.createSignedInUri);
      return (uri: uri, html: '');
    }
    final client = widget.client!;
    // The site rejected the token it was given before.
    if (_signedInAt != null) client.resetSession();
    final account = await loginVm.runWithAutoRelogin(client.signIn);
    return (uri: null, html: _buildMobileEntry(account));
  }

  Future<void> _signIn() async {
    setState(() {
      _signingIn = true;
      _needsLogin = false;
      _error = null;
      _progress = 0;
    });
    try {
      final (:uri, :html) = await _prepare();
      if (!mounted) return;
      final web = _web ?? await _createWebView();
      if (!mounted) return;
      _signedInAt = DateTime.now();
      if (uri != null) {
        await web.loadRequest(uri);
      } else {
        await web.loadHtmlString(
          html,
          baseUrl: '${StudentAffairsService.mobileRoot}/jjyy',
        );
      }
      if (!mounted) return;
      setState(() {
        _web = web;
        _signingIn = false;
      });
    } catch (e) {
      if (!mounted) return;
      final l10n = context.l10n;
      setState(() {
        _signingIn = false;
        _needsLogin = e is IdsLoginException;
        _error = switch (e) {
          IdsLoginException(:final message) => message,
          XgApiException(:final message) => message,
          TimeoutException() => l10n.xgNetworkError,
          _ when isNetworkUnreachableError(e) => l10n.xgNetworkError,
          _ => l10n.xgOpenFailed,
        };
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
        onPageStarted: (_) => _applyStyle(web),
        onPageFinished: (_) {
          _applyStyle(web);
          _readTitle(web);
        },
        onUrlChange: (change) => _onUrlChange(change.url),
        onWebResourceError: (error) {
          if (!mounted || error.isForMainFrame != true) return;
          setState(() => _error = context.l10n.xgNetworkError);
        },
      ),
    );
    final platform = web.platform;
    if (platform is AndroidWebViewController) {
      await platform.setUseWideViewPort(true);
      await platform.setOnShowFileSelector(_pickFiles);
    }
    return web;
  }

  /// Repeating it is harmless.
  void _applyStyle(WebViewController web) {
    if (!mounted) return;
    web.runJavaScript(_isMobile ? _themeScript : _fitLayoutScript);
  }

  Future<void> _readTitle(WebViewController web) async {
    if (!_isMobile) return;
    // The site sets the title shortly after the address changes.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    final title = (await web.getTitle())?.trim() ?? '';
    if (!mounted || _genericTitles.contains(title) || title.contains('/')) {
      return;
    }
    setState(() => _pageTitle = title);
  }

  NavigationDecision _onNavigationRequest(NavigationRequest request) {
    if (!request.isMainFrame) return NavigationDecision.navigate;
    final uri = Uri.tryParse(request.url);
    if (uri == null) return NavigationDecision.prevent;
    if (StudentAffairsService.isMobileHall(uri)) {
      _leave();
      return NavigationDecision.prevent;
    }
    switch (StudentAffairsService.decide(uri)) {
      case StudentAffairsNavigation.allow:
        return NavigationDecision.navigate;
      case StudentAffairsNavigation.signIn:
        _onSignInNeeded();
      case StudentAffairsNavigation.signOut:
        _leave();
      case StudentAffairsNavigation.external:
        if (mounted) openExternalLink(context, uri);
      case StudentAffairsNavigation.block:
        break;
    }
    return NavigationDecision.prevent;
  }

  void _onUrlChange(String? url) {
    final uri = url == null ? null : Uri.tryParse(url);
    if (uri == null || !mounted) return;
    _current = uri;
    if (StudentAffairsService.isMobileHall(uri)) return _leave();
    if (StudentAffairsService.needsSignIn(uri)) return _onSignInNeeded();
    if (_web case final web?) _readTitle(web);
  }

  void _leave() {
    if (!mounted || _leaving) return;
    _leaving = true;
    Navigator.pop(context);
  }

  void _onSignInNeeded() {
    if (!mounted || _signingIn) return;
    final last = _signedInAt;
    if (last != null && DateTime.now().difference(last) < _signInRetryGap) {
      setState(() => _error = context.l10n.xgOpenFailed);
      return;
    }
    _signIn();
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
      await _signIn();
    }
  }

  Future<void> _handleBack() async {
    final web = _web;
    if (web != null && _error == null && await _canGoBack(web)) {
      return web.goBack();
    }
    _leave();
  }

  Future<bool> _canGoBack(WebViewController web) async {
    final current = _current;
    if (current == null || !await web.canGoBack()) return false;
    if (!_isMobile || !current.path.startsWith('/mobile/')) {
      return !StudentAffairsService.isFirstPage(current);
    }
    // The browser's own history also holds the entry page. The site's router
    // knows whether one of its pages comes before this one.
    final hasPrevious = await web.runJavaScriptReturningResult(
      'history.state && history.state.back ? 1 : 0',
    );
    return '$hasPrevious' == '1';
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
            child: Text(_pageTitle ?? widget.title ?? l10n.featureXgTitle),
          ),
          actions: [
            IconButton(
              tooltip: l10n.panOpenInBrowser,
              icon: const Icon(Icons.open_in_new_rounded),
              onPressed: () =>
                  openExternalLink(context, StudentAffairsService.entryUri),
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

  void _refresh() {
    if (_error != null) {
      _signIn();
    } else {
      _web?.reload();
    }
  }

  Widget _buildBody(AppLocalizations l10n) {
    if (_needsLogin) {
      return _buildMessage(
        _error ?? l10n.xgNeedsLogin,
        FilledButton.icon(
          onPressed: _openLogin,
          icon: const Icon(Icons.login_rounded),
          label: Text(l10n.panLogin),
        ),
      );
    }
    if (_error case final error?) {
      return _buildMessage(
        error,
        FilledButton.icon(
          onPressed: _signIn,
          icon: const Icon(Icons.refresh_rounded),
          label: Text(l10n.panRetry),
        ),
        fallback: _isMobile
            ? TextButton(
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const StudentAffairsPage(),
                  ),
                ),
                child: Text(l10n.xgDesktopSite),
              )
            : null,
      );
    }
    final web = _web;
    return web == null || _signingIn
        ? Center(child: Text(l10n.xgSigningIn))
        : WebViewWidget(controller: web);
  }

  Widget _buildMessage(String text, Widget action, {Widget? fallback}) =>
      Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(text, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              action,
              ?fallback,
            ],
          ),
        ),
      );
}
