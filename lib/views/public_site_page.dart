import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../l10n/l10n.dart';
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
  });

  final String title;
  final List<PublicSiteSection> sections;

  /// What to know before using the site.
  final String? note;

  /// Made for a wide window: shown scaled down, with zooming.
  final bool isDesktopSite;

  /// The site for jobs refuses programs, so there is no list of our own.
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

  Uri get _start => widget.sections[_section].uri;

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _onNavigationRequest,
          onProgress: (progress) {
            if (mounted) setState(() => _progress = progress);
          },
          onUrlChange: (change) {
            final uri = Uri.tryParse(change.url ?? '');
            if (uri != null) _current = uri;
          },
          onWebResourceError: (error) {
            if (!mounted || error.isForMainFrame != true) return;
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

  @override
  void dispose() {
    // The site keeps a sign-in in cookies; do not leave it on the device.
    unawaited(_web.clearLocalStorage());
    unawaited(WebViewCookieManager().clearCookies());
    super.dispose();
  }

  void _load() {
    _current = null;
    _failed = false;
    _progress = 0;
    _web.loadRequest(_start);
  }

  NavigationDecision _onNavigationRequest(NavigationRequest request) {
    final uri = Uri.tryParse(request.url);
    if (uri == null) return NavigationDecision.prevent;
    if (!request.isMainFrame) return NavigationDecision.navigate;
    if (uri.host == _start.host) {
      if (uri.isScheme(_start.scheme)) return NavigationDecision.navigate;
      // Android refuses to load an unencrypted page of this site.
      if (uri.isScheme('http')) _web.loadRequest(uri.replace(scheme: 'https'));
      return NavigationDecision.prevent;
    }
    if (mounted && (uri.isScheme('http') || uri.isScheme('https'))) {
      openExternalLink(context, uri);
    }
    return NavigationDecision.prevent;
  }

  Future<void> _handleBack() async {
    final current = _current;
    if (!_failed &&
        current != null &&
        current.path.toLowerCase() != _start.path.toLowerCase() &&
        await _web.canGoBack()) {
      return _web.goBack();
    }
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
                    : WebViewWidget(controller: _web),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
