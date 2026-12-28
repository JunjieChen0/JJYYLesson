import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/site_option.dart';
import '../services/network_error.dart';
import '../services/njust_ehall_service.dart';
import '../services/njust_session.dart';
import '../services/pan_download_service.dart';
import '../services/pdf_preview_service.dart';
import '../services/school_site_client.dart';
import '../views/school_site_page.dart';
import 'pan_download_bar.dart';
import 'student_affairs_widgets.dart';

/// What went wrong, for display. Raw network errors quote addresses and are
/// never shown.
String describeSiteError(BuildContext context, Object error) {
  final l10n = context.l10n;
  return switch (error) {
    SchoolSiteException(:final message) => message,
    IdsLoginException(:final message) => message,
    EhallException(:final message) => message,
    PanDownloadException(failure: PanDownloadFailure.saveFailed) =>
      l10n.panSaveFailed,
    PanDownloadException(failure: PanDownloadFailure.incomplete) =>
      l10n.panIncomplete,
    PdfUnreadableException() => l10n.pdfUnreadable,
    TimeoutException() => l10n.schoolSiteNetworkError,
    _ when isNetworkUnreachableError(error) => l10n.schoolSiteNetworkError,
    _ => l10n.schoolSiteOpenFailed,
  };
}

Future<void> openSchoolSite(
  BuildContext context,
  SchoolSiteClient client, {
  Uri? uri,
  Future<Uri> Function()? find,
  bool Function(Uri uri)? isDone,
}) =>
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => SchoolSitePage(
          client: client,
          uri: uri,
          find: find,
          isDone: isDone,
        ),
      ),
    );

/// Saves files to the phone, one at a time, and shows how far it is.
mixin SiteDownloads<T extends StatefulWidget> on State<T> {
  PanDownloadService get downloads;

  PanDownloadStatus? _download;

  @override
  void dispose() {
    downloads.cancel();
    super.dispose();
  }

  Future<void> startDownload(
    Future<http.Request> Function() createRequest,
    String name,
  ) async {
    if (_download?.isRunning ?? false) {
      return showXgMessage(context, context.l10n.panDownloadBusy);
    }
    final loginVm = AppScope.of(context).loginViewModel;
    setState(() => _download = PanDownloadStatus.running(name));
    try {
      final saved = await downloads.download(
        createRequest: () => loginVm.runWithAutoRelogin(createRequest),
        fileName: name,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(
            () => _download = PanDownloadStatus.running(
              name,
              received: received,
              total: total,
            ),
          );
        },
      );
      if (mounted) {
        setState(() => _download = PanDownloadStatus.saved(name, saved));
      }
    } catch (e) {
      if (!mounted) return;
      final cancelled = e is PanDownloadException &&
          e.failure == PanDownloadFailure.cancelled;
      setState(
        () => _download = cancelled
            ? null
            : PanDownloadStatus.failed(name, describeSiteError(context, e)),
      );
    }
  }

  Future<void> _openSaved(SavedPanFile file) async {
    final message = context.l10n.panNoApp;
    if (!await downloads.open(file) && mounted) {
      showXgMessage(context, message);
    }
  }

  Widget? buildDownloadBar(BuildContext context) => switch (_download) {
        null => null,
        final status => PanDownloadBar(
            status: status,
            liquidGlass:
                AppScope.of(context).settingsViewModel.settings.liquidGlass,
            onCancel: downloads.cancel,
            onOpen: _openSaved,
            onClose: () => setState(() => _download = null),
          ),
      };
}

/// The parts of a school system behind a row of buttons. A part loads when it
/// is first shown and is kept from then on.
class SiteTabs extends StatefulWidget {
  const SiteTabs({
    super.key,
    required this.title,
    required this.client,
    required this.tabs,
    this.bottomBar,
  });

  final String title;
  final SchoolSiteClient client;
  final List<({String label, Widget child})> tabs;
  final Widget? bottomBar;

  @override
  State<SiteTabs> createState() => _SiteTabsState();
}

class _SiteTabsState extends State<SiteTabs> {
  final _shown = {0};
  int _index = 0;

  @override
  Widget build(BuildContext context) => XgScaffold(
        title: widget.title,
        actions: [
          IconButton(
            tooltip: context.l10n.schoolSiteOpenSite,
            icon: const Icon(Icons.open_in_new_rounded),
            onPressed: () => openSchoolSite(context, widget.client),
          ),
        ],
        bottomBar: widget.bottomBar,
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    for (final (index, tab) in widget.tabs.indexed)
                      ButtonSegment(
                        value: index,
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(tab.label, maxLines: 1),
                        ),
                      ),
                  ],
                  selected: {_index},
                  onSelectionChanged: (selection) => setState(() {
                    _index = selection.first;
                    _shown.add(_index);
                  }),
                ),
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: _index,
                sizing: StackFit.expand,
                children: [
                  for (final (index, tab) in widget.tabs.indexed)
                    _shown.contains(index)
                        ? tab.child
                        : const SizedBox.shrink(),
                ],
              ),
            ),
          ],
        ),
      );
}

/// A list that loads its next part near the end.
class SitePagedList<T> extends StatefulWidget {
  const SitePagedList({
    super.key,
    required this.first,
    required this.itemBuilder,
    required this.emptyText,
    this.header,
    this.bottomPadding = 32,
    this.isPublic = false,
  });

  final SitePage<T> first;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final String emptyText;
  final Widget? header;

  /// Room for a floating button, if there is one.
  final double bottomPadding;

  /// Whether the next parts need no sign-in either.
  final bool isPublic;

  @override
  State<SitePagedList<T>> createState() => _SitePagedListState<T>();
}

class _SitePagedListState<T> extends State<SitePagedList<T>> {
  late List<T> _items = widget.first.items;
  late Future<SitePage<T>> Function()? _next = widget.first.next;
  bool _isLoading = false;
  bool _hasFailed = false;

  @override
  void didUpdateWidget(SitePagedList<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.first, widget.first)) return;
    _items = widget.first.items;
    _next = widget.first.next;
    _isLoading = false;
    _hasFailed = false;
  }

  Future<void> _loadMore() async {
    final next = _next;
    if (next == null || _isLoading) return;
    final first = widget.first;
    setState(() {
      _isLoading = true;
      _hasFailed = false;
    });
    try {
      final page = widget.isPublic
          ? await next()
          : await AppScope.of(context).loginViewModel.runWithAutoRelogin(next);
      if (!mounted || !identical(first, widget.first)) return;
      setState(() {
        _items = [..._items, ...page.items];
        _next = page.next;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted || !identical(first, widget.first)) return;
      setState(() {
        _isLoading = false;
        _hasFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) => ListView.builder(
        padding: EdgeInsets.fromLTRB(16, 4, 16, widget.bottomPadding),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _items.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) return widget.header ?? const SizedBox.shrink();
          if (index <= _items.length) {
            return widget.itemBuilder(context, _items[index - 1]);
          }
          return _buildEnd(context);
        },
      );

  Widget _buildEnd(BuildContext context) {
    if (_items.isEmpty) return SiteEmptyText(widget.emptyText);
    if (_hasFailed) {
      return Center(
        child: TextButton(
          onPressed: _loadMore,
          child: Text(context.l10n.panLoadMoreFailed),
        ),
      );
    }
    if (_next == null) return const SizedBox.shrink();
    // Only built when the end comes near.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadMore();
    });
    return const Padding(
      padding: EdgeInsets.all(16),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class SiteEmptyText extends StatelessWidget {
  const SiteEmptyText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      );
}

/// Shows one of several options and lets the user pick another.
class SiteOptionButton extends StatelessWidget {
  const SiteOptionButton({
    super.key,
    required this.title,
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.isActive = false,
  });

  final String title;
  final String label;
  final List<SiteOption> options;
  final String selected;
  final ValueChanged<String>? onSelected;

  /// Whether it differs from the usual choice.
  final bool isActive;

  Future<void> _pick(BuildContext context) async {
    final value = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(title, style: Theme.of(context).textTheme.titleMedium),
            ),
            for (final option in options)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                title: Text(option.label),
                selected: option.value == selected,
                trailing: option.value == selected
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () => Navigator.pop(context, option.value),
              ),
          ],
        ),
      ),
    );
    if (value != null && value != selected) onSelected?.call(value);
  }

  @override
  Widget build(BuildContext context) => FilterChip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            const Icon(Icons.arrow_drop_down_rounded, size: 20),
          ],
        ),
        showCheckmark: false,
        selected: isActive,
        onSelected: onSelected == null ? null : (_) => _pick(context),
      );
}
