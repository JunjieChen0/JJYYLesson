import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../data/notice_reader_script.dart';
import '../l10n/l10n.dart';
import '../models/job_event.dart';
import '../services/pan_download_service.dart';
import '../utils/open_external_link.dart';
import '../widgets/donate_action_button.dart';
import '../widgets/student_affairs_widgets.dart';

/// A page of a [PublicSitePage] to start from.
typedef PublicSiteSection = ({String label, Uri uri});

/// A school website that needs no sign-in of the app, shown as it is.
class PublicSitePage extends StatefulWidget {
  const PublicSitePage({
    super.key,
    required this.title,
    required this.sections,
    this.note,
    this.isDesktopSite = false,
    this.isNoticeReader = false,
  });

  final String title;
  final List<PublicSiteSection> sections;

  /// What to know before using the site.
  final String? note;

  /// Made for a wide window: shown scaled down, with zooming.
  final bool isDesktopSite;

  /// Lays out its pages like those of the app. Its server only answers
  /// browsers, so the app cannot read them itself.
  final bool isNoticeReader;

  /// What the academic affairs office published.
  static Future<void> openNotices(BuildContext context) {
    final l10n = context.l10n;
    Uri list(int id) => Uri.https('jwc.njust.edu.cn', '/$id/list.htm');
    return _open(
      context,
      PublicSitePage(
        title: l10n.featureNoticesTitle,
        isDesktopSite: true,
        isNoticeReader: true,
        sections: [
          (label: l10n.noticesStudents, uri: list(1217)),
          (label: l10n.noticesTeachers, uri: list(1216)),
          (label: l10n.noticesNews, uri: list(1218)),
          (label: l10n.noticesColleges, uri: list(1219)),
        ],
      ),
    );
  }

  /// One job fair or talk with all its details.
  static Future<void> openJobEvent(BuildContext context, JobEvent event) =>
      _open(
        context,
        PublicSitePage(
          title: context.l10n.featureJobsTitle,
          sections: [(label: event.title, uri: event.uri)],
        ),
      );

  /// The site for jobs refuses programs. Fairs and talks are also listed
  /// elsewhere; the rest is only here.
  static Future<void> openJobs(BuildContext context) {
    final l10n = context.l10n;
    Uri page(String name, [Map<String, String> query = const {}]) => Uri.https(
          'njust.91job.org.cn',
          '/sub-station/$name',
          {...query, 'xxdm': '10288'},
        );
    return _open(
      context,
      PublicSitePage(
        title: l10n.featureJobsTitle,
        sections: [
          (label: l10n.jobsFairs, uri: page('recruitList')),
          (label: l10n.jobsTalks, uri: page('lectureList')),
          (label: l10n.jobsPositions, uri: page('positionList')),
          (
            label: l10n.jobsNotices,
            uri: page('notificationList', {'lmid': '6855'}),
          ),
        ],
      ),
    );
  }

  /// Has a password of its own, which the user enters on the site.
  static Future<void> openStudyRooms(BuildContext context) => _open(
        context,
        PublicSitePage(
          title: context.l10n.studyRoomTitle,
          note: context.l10n.studyRoomNote,
          isDesktopSite: true,
          sections: [
            (
              label: context.l10n.studyRoomTitle,
              uri: Uri.parse('http://202.119.83.29/xabseat/login.aspx'),
            ),
          ],
        ),
      );

  static Future<void> _open(BuildContext context, PublicSitePage page) =>
      PanDownloadService.isSupported
          ? Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => page),
            )
          : openExternalLink(context, page.sections.first.uri);

  @override
  State<PublicSitePage> createState() => _PublicSitePageState();
}

class _PublicSitePageState extends State<PublicSitePage> {
  late final WebViewController _web;
  int _section = 0;
  int _progress = 0;
  bool _failed = false;
  Uri? _current;

  /// Hides a page of the site until it was laid out.
  bool _isCovered = false;
  Timer? _uncovering;

  /// How long a check of the browser may take before it is shown.
  static const _longestCheck = Duration(seconds: 6);

  /// How long to wait for a page that may turn out to be a download.
  static const _longestLoad = Duration(seconds: 12);

  /// The site needs a moment to go back; pressing again meanwhile would skip
  /// a page.
  static const _backPause = Duration(milliseconds: 500);
  final _sinceBack = Stopwatch();
  bool _isGoingBack = false;

  Uri get _start => widget.sections[_section].uri;

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _onNavigationRequest,
          onPageStarted: (_) => _cover(),
          onPageFinished: (_) => _layOut(),
          onProgress: (progress) {
            if (mounted) setState(() => _progress = progress);
          },
          onUrlChange: (change) {
            final uri = Uri.tryParse(change.url ?? '');
            if (uri != null) _current = uri;
            _sinceBack.stop();
          },
          onWebResourceError: (error) {
            if (!mounted || error.isForMainFrame != true) return;
            _sinceBack.stop();
            setState(() => _failed = true);
          },
        ),
      );
    final platform = _web.platform;
    if (widget.isDesktopSite && platform is AndroidWebViewController) {
      platform.setUseWideViewPort(true);
    }
    _load();
  }

  void _cover() {
    if (!mounted || !widget.isNoticeReader) return;
    setState(() => _isCovered = true);
    _uncoverAfter(_longestLoad);
  }

  void _uncoverAfter(Duration time) {
    _uncovering?.cancel();
    _uncovering = Timer(time, _uncover);
  }

  void _uncover() {
    _uncovering?.cancel();
    if (mounted && _isCovered) setState(() => _isCovered = false);
  }

  Future<void> _layOut() async {
    if (!mounted || !widget.isNoticeReader) return;
    final script =
        buildNoticeReaderScript(Theme.of(context).colorScheme, context.l10n);
    var kind = '';
    try {
      final answer = await _web.runJavaScriptReturningResult(script);
      kind = '$answer'.replaceAll('"', '');
    } catch (_) {
      // Shown as the site made it.
    }
    if (!mounted) return;
    if (noticeReaderKinds.contains(kind)) return _uncover();
    // Usually a check that moves on by itself.
    _uncoverAfter(_longestCheck);
  }

  @override
  void dispose() {
    _uncovering?.cancel();
    // The site keeps a sign-in in cookies; do not leave it on the device.
    unawaited(_web.clearLocalStorage());
    unawaited(WebViewCookieManager().clearCookies());
    super.dispose();
  }

  void _load() {
    _current = null;
    _sinceBack.stop();
    _failed = false;
    _progress = 0;
    if (widget.isNoticeReader) {
      _isCovered = true;
      _uncoverAfter(_longestLoad);
    }
    _web.loadRequest(_start);
  }

  NavigationDecision _onNavigationRequest(NavigationRequest request) {
    final uri = Uri.tryParse(request.url);
    if (uri == null) return NavigationDecision.prevent;
    if (!request.isMainFrame) return NavigationDecision.navigate;
    final isWebPage = uri.isScheme('http') || uri.isScheme('https');
    if (uri.host == _start.host) {
      // The page itself cannot show documents.
      if (widget.isNoticeReader && uri.path.startsWith('/_upload/')) {
        if (mounted && isWebPage) openExternalLink(context, uri);
        // The page before stays, whatever was on its way.
        _uncover();
        return NavigationDecision.prevent;
      }
      if (uri.isScheme(_start.scheme)) return NavigationDecision.navigate;
      // Android refuses to load an unencrypted page of this site.
      if (uri.isScheme('http')) _web.loadRequest(uri.replace(scheme: 'https'));
      return NavigationDecision.prevent;
    }
    if (mounted && isWebPage) openExternalLink(context, uri);
    _uncover();
    return NavigationDecision.prevent;
  }

  bool get _isAtStart {
    final current = _current;
    if (current == null) return true;
    final query = current.queryParameters;
    return current.path.toLowerCase() == _start.path.toLowerCase() &&
        _start.queryParameters.entries
            .every((part) => (query[part.key] ?? part.value) == part.value);
  }

  Future<void> _handleBack() async {
    if (_isGoingBack ||
        _sinceBack.isRunning && _sinceBack.elapsed < _backPause) {
      return;
    }
    _isGoingBack = true;
    if (!_failed && !_isAtStart && await _web.canGoBack()) {
      _sinceBack
        ..reset()
        ..start();
      _isGoingBack = false;
      return _web.goBack();
    }
    // Stays true, or a second press would close the page below as well.
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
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
            child: Text(widget.title),
          ),
          actions: [
            IconButton(
              tooltip: l10n.panOpenInBrowser,
              icon: const Icon(Icons.open_in_new_rounded),
              onPressed: () => openExternalLink(context, _current ?? _start),
            ),
            IconButton(
              tooltip: l10n.panRefresh,
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () => setState(() {
                if (_failed) {
                  _load();
                } else {
                  _web.reload();
                }
              }),
            ),
            const DonateActionButton(),
          ],
          bottom: !_failed && _progress < 100
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(4),
                  child: LinearProgressIndicator(
                    value: _progress == 0 ? null : _progress / 100,
                  ),
                )
              : null,
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              if (widget.sections.length > 1)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<int>(
                      showSelectedIcon: false,
                      segments: [
                        for (final (i, section) in widget.sections.indexed)
                          ButtonSegment(
                            value: i,
                            label: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(section.label, maxLines: 1),
                            ),
                          ),
                      ],
                      selected: {_section},
                      onSelectionChanged: (selected) => setState(() {
                        _section = selected.first;
                        _load();
                      }),
                    ),
                  ),
                ),
              if (widget.note case final note?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Text(
                    note,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              Expanded(
                child: _failed
                    ? XgMessage(
                        text: l10n.schoolSiteNetworkError,
                        actions: [
                          FilledButton.icon(
                            onPressed: () => setState(_load),
                            icon: const Icon(Icons.refresh_rounded),
                            label: Text(l10n.panRetry),
                          ),
                        ],
                      )
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          WebViewWidget(controller: _web),
                          if (_isCovered)
                            ColoredBox(
                              color: Theme.of(context).colorScheme.surface,
                              child: const Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
