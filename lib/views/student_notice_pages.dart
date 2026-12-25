import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/student_affairs_models.dart';
import '../services/pan_download_service.dart';
import '../services/student_affairs_client.dart';
import '../utils/html_blocks.dart';
import '../utils/html_text.dart';
import '../utils/open_external_link.dart';
import '../widgets/html_blocks_view.dart';
import '../widgets/pan_download_bar.dart';
import '../widgets/student_affairs_widgets.dart';
import 'student_affairs_page.dart';

class XgNoticeRow extends StatelessWidget {
  const XgNoticeRow({super.key, required this.notice, required this.onTap});

  final XgNotice notice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notice.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: notice.isRead ? null : FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [notice.publisher, notice.publishedAt.split(' ').first]
                        .where((text) => text.isNotEmpty)
                        .join(' · '),
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            if (notice.isUrgent) ...[
              const SizedBox(width: 8),
              XgTag(l10n.xgUrgent, color: theme.colorScheme.error),
            ],
            if (!notice.isRead) ...[
              const SizedBox(width: 8),
              XgTag(l10n.xgUnread),
            ],
          ],
        ),
      ),
    );
  }
}

/// All notices sent to the student.
class StudentNoticesPage extends StatefulWidget {
  const StudentNoticesPage({super.key, required this.client});

  final StudentAffairsClient client;

  @override
  State<StudentNoticesPage> createState() => _StudentNoticesPageState();
}

class _StudentNoticesPageState extends State<StudentNoticesPage> {
  final _loader = GlobalKey<XgLoaderState<List<XgNotice>>>();
  List<XgNotice> _notices = const [];
  int _total = 0;
  int _pages = 0;
  bool _loadingMore = false;

  Future<List<XgNotice>> _loadFirst() async {
    final page = await widget.client.loadNotices(1);
    _notices = page.notices;
    _total = page.total;
    _pages = 1;
    return _notices;
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    final before = _notices;
    try {
      final page = await AppScope.of(context)
          .loginViewModel
          .runWithAutoRelogin(() => widget.client.loadNotices(_pages + 1));
      // A refresh in between starts over from the first page.
      if (!mounted || !identical(before, _notices)) return;
      setState(() {
        _notices = [..._notices, ...page.notices];
        _total = page.notices.isEmpty ? _notices.length : page.total;
        _pages++;
      });
    } catch (e) {
      if (mounted) showXgMessage(context, describeXgError(context, e));
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _open(XgNotice notice) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => StudentNoticePage(client: widget.client, notice: notice),
      ),
    );
    if (mounted && !notice.isRead) await _loader.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return XgScaffold(
      title: l10n.xgNotices,
      body: XgLoader<List<XgNotice>>(
        key: _loader,
        client: widget.client,
        load: _loadFirst,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if (_notices.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.xgNoNotices, textAlign: TextAlign.center),
              ),
            for (final notice in _notices)
              XgCard(
                child: XgNoticeRow(notice: notice, onTap: () => _open(notice)),
              ),
            if (_notices.length < _total)
              Center(
                child: TextButton(
                  onPressed: _loadingMore ? null : _loadMore,
                  child: Text(l10n.xgMore),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A notice with its text prepared once, as some run to hundreds of kilobytes
/// and the page is rebuilt while a download makes progress.
class _NoticeContent {
  _NoticeContent(this.detail)
      : body = HtmlBlocksView(parseHtmlBlocks(detail.html)),
        links = htmlLinks(detail.html),
        hasImages = htmlHasImages(detail.html);

  final XgNoticeDetail detail;
  final Widget body;
  final List<({String text, Uri uri})> links;
  final bool hasImages;
}

/// One notice with its attachments.
class StudentNoticePage extends StatefulWidget {
  const StudentNoticePage({
    super.key,
    required this.client,
    required this.notice,
    this.downloads,
  });

  final StudentAffairsClient client;
  final XgNotice notice;

  /// Replaced in tests.
  final PanDownloadService? downloads;

  @override
  State<StudentNoticePage> createState() => _StudentNoticePageState();
}

class _StudentNoticePageState extends State<StudentNoticePage> {
  late final PanDownloadService _downloads =
      widget.downloads ?? PanDownloadService();
  PanDownloadStatus? _download;

  @override
  void dispose() {
    _downloads.cancel();
    super.dispose();
  }

  Future<void> _startDownload(XgAttachment attachment) async {
    if (_download?.isRunning ?? false) {
      return showXgMessage(context, context.l10n.panDownloadBusy);
    }
    final loginVm = AppScope.of(context).loginViewModel;
    final name = attachment.fileName;
    setState(() => _download = PanDownloadStatus.running(name));
    try {
      final saved = await _downloads.download(
        createRequest: () => loginVm.runWithAutoRelogin(
          () => widget.client.createDownloadRequest(attachment.id),
        ),
        fileName: name,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _download = PanDownloadStatus.running(
              name,
              received: received,
              total: total,
            );
          });
        },
      );
      if (mounted) {
        setState(() => _download = PanDownloadStatus.saved(name, saved));
      }
    } catch (e) {
      if (!mounted) return;
      final cancelled = e is PanDownloadException &&
          e.failure == PanDownloadFailure.cancelled;
      setState(() {
        _download = cancelled
            ? null
            : PanDownloadStatus.failed(name, describeXgError(context, e));
      });
    }
  }

  Future<void> _openSaved(SavedPanFile file) async {
    final message = context.l10n.panNoApp;
    if (!await _downloads.open(file) && mounted) {
      showXgMessage(context, message);
    }
  }

  void _openOriginal() => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => StudentAffairsPage(
            client: widget.client,
            path: '/publicNotice/publicNoticeDetails'
                '?noticeUuid=${Uri.encodeQueryComponent(widget.notice.id)}',
            title: context.l10n.xgNotices,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final download = _download;
    return XgScaffold(
      title: l10n.xgNotices,
      actions: [
        IconButton(
          tooltip: l10n.xgOriginalPage,
          icon: const Icon(Icons.article_outlined),
          onPressed: _openOriginal,
        ),
      ],
      bottomBar: download == null
          ? null
          : PanDownloadBar(
              status: download,
              liquidGlass:
                  AppScope.of(context).settingsViewModel.settings.liquidGlass,
              onCancel: _downloads.cancel,
              onOpen: _openSaved,
              onClose: () => setState(() => _download = null),
            ),
      body: XgLoader<_NoticeContent>(
        client: widget.client,
        load: () async =>
            _NoticeContent(await widget.client.loadNotice(widget.notice.id)),
        builder: (context, content) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          physics: const AlwaysScrollableScrollPhysics(),
          children: _buildContent(context, content),
        ),
      ),
    );
  }

  List<Widget> _buildContent(BuildContext context, _NoticeContent content) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final detail = content.detail;
    final notice = detail.notice;
    final links = content.links;
    return [
      Text(notice.title, style: theme.textTheme.titleLarge),
      const SizedBox(height: 4),
      Text(
        [notice.publisher, notice.publishedAt]
            .where((text) => text.isNotEmpty)
            .join(' · '),
        style: theme.textTheme.bodySmall
            ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
      const SizedBox(height: 12),
      if (detail.meetingTime.isNotEmpty || detail.meetingPlace.isNotEmpty)
        XgCard(
          child: Column(
            children: [
              XgField(l10n.xgMeetingTime, detail.meetingTime),
              XgField(l10n.xgMeetingPlace, detail.meetingPlace),
            ],
          ),
        ),
      XgCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            content.body,
            if (content.hasImages) ...[
              const SizedBox(height: 4),
              Text(l10n.xgLayoutHint, style: theme.textTheme.bodySmall),
              TextButton(
                onPressed: _openOriginal,
                child: Text(l10n.xgOriginalPage),
              ),
            ],
          ],
        ),
      ),
      if (detail.needsUpload)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: FilledButton(
            onPressed: _openOriginal,
            child: Text(l10n.xgUploadMaterial),
          ),
        ),
      if (links.isNotEmpty)
        XgCard(
          title: l10n.xgLinks,
          child: Column(
            children: [
              for (final link in links)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.link_rounded),
                  title: Text(link.text),
                  subtitle: Text(link.uri.host),
                  onTap: () => openExternalLink(context, link.uri),
                ),
            ],
          ),
        ),
      if (detail.attachments.isNotEmpty)
        XgCard(
          title: l10n.xgAttachments,
          child: Column(
            children: [
              for (final attachment in detail.attachments)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.attach_file_rounded),
                  title: Text(attachment.fileName),
                  trailing: const Icon(Icons.download_rounded),
                  onTap: () => _startDownload(attachment),
                ),
            ],
          ),
        ),
    ];
  }
}
