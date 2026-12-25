import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/campus_pan_models.dart';
import '../services/campus_pan_client_config.dart';
import '../services/campus_pan_service.dart';
import '../services/network_error.dart';
import '../services/njust_session.dart';
import '../services/pan_download_service.dart';
import '../utils/open_external_link.dart';
import '../widgets/donate_action_button.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/pan_download_bar.dart';
import 'login_page.dart';

/// Browses the student's own files in the campus cloud drive and downloads
/// them one at a time. Nothing on the drive is changed.
class CampusPanPage extends StatefulWidget {
  const CampusPanPage({super.key, this.service, this.downloads});

  /// Replaced in tests.
  final CampusPanService? service;
  final PanDownloadService? downloads;

  @override
  State<CampusPanPage> createState() => _CampusPanPageState();
}

class _Folder {
  const _Folder(this.id, this.name);

  final int id;

  /// Null for the root, whose name follows the app language.
  final String? name;
}

class _CampusPanPageState extends State<CampusPanPage> {
  static const _progressInterval = Duration(milliseconds: 100);

  late final CampusPanService _service;
  late final PanDownloadService _downloads;
  bool _initialized = false;

  List<_Folder> _path = const [_Folder(CampusPanService.rootFolderId, null)];
  List<PanEntry> _entries = const [];
  bool _hasMore = false;
  bool _loading = false;
  bool _loadingMore = false;
  bool _loadMoreFailed = false;
  bool _needsLogin = false;
  bool _needsActivation = false;

  /// The activation page opens by itself only once per visit.
  bool _activationShown = false;
  String? _error;

  /// Identifies the latest folder request; answers to older ones are ignored.
  int _request = 0;

  PanDownloadStatus? _download;

  bool get _isDownloading => _download?.isRunning ?? false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final controller = AppScope.of(context);
    _service = widget.service ?? CampusPanService(controller.session);
    _downloads = widget.downloads ?? PanDownloadService();
    if (controller.loginViewModel.hasSessionCookies) {
      _loading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    } else {
      _needsLogin = true;
    }
  }

  @override
  void dispose() {
    _downloads.cancel();
    _service.close();
    super.dispose();
  }

  Future<PanFolderPage> _fetch({int offset = 0}) =>
      AppScope.of(context).loginViewModel.runWithAutoRelogin(
            () => _service.listFolder(_path.last.id, offset: offset),
          );

  Future<void> _load() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _loadingMore = false;
      _loadMoreFailed = false;
      _needsLogin = false;
      _needsActivation = false;
      _error = null;
    });
    try {
      final page = await _fetch();
      if (!mounted || request != _request) return;
      setState(() {
        _entries = page.entries;
        _hasMore = page.entries.isNotEmpty && page.entries.length < page.total;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || request != _request) return;
      setState(() {
        _entries = const [];
        _hasMore = false;
        _loading = false;
        _needsLogin = e is IdsLoginException;
        _needsActivation = e is PanAccountRefusedException;
        _error = _describe(e);
      });
      if (e is PanAccountRefusedException &&
          e.isUnregistered &&
          !_activationShown) {
        _activationShown = true;
        _openActivation();
      }
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return;
    final request = _request;
    setState(() {
      _loadingMore = true;
      _loadMoreFailed = false;
    });
    try {
      final page = await _fetch(offset: _entries.length);
      if (!mounted || request != _request) return;
      setState(() {
        _entries = [..._entries, ...page.entries];
        _hasMore = page.entries.isNotEmpty && _entries.length < page.total;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() {
        _loadingMore = false;
        _loadMoreFailed = true;
      });
    }
  }

  void _openPath(List<_Folder> path) {
    setState(() {
      _path = path;
      _entries = const [];
      _hasMore = false;
    });
    _load();
  }

  Future<void> _openLogin() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const LoginPage(isGate: false)),
    );
    if (!mounted || !AppScope.of(context).loginViewModel.hasSessionCookies) {
      return;
    }
    // Possibly another account now.
    _service.resetSession();
    _openPath([_path.first]);
  }

  Future<void> _startDownload(PanEntry entry) async {
    final l10n = context.l10n;
    if (_isDownloading) return _showMessage(l10n.panDownloadBusy);
    if (!entry.canDownload) return _showMessage(l10n.panNoDownload);
    final loginVm = AppScope.of(context).loginViewModel;
    setState(() => _download = PanDownloadStatus.running(entry.name));
    final sinceUpdate = Stopwatch()..start();
    try {
      final saved = await _downloads.download(
        createRequest: () async => http.Request(
          'GET',
          await loginVm
              .runWithAutoRelogin(() => _service.createDownloadUri(entry.id)),
        ),
        fileName: entry.name,
        onProgress: (received, total) {
          if (!mounted || sinceUpdate.elapsed < _progressInterval) return;
          sinceUpdate.reset();
          setState(() {
            _download = PanDownloadStatus.running(
              entry.name,
              received: received,
              total: total ?? entry.size,
            );
          });
        },
      );
      if (!mounted) return;
      setState(() => _download = PanDownloadStatus.saved(entry.name, saved));
    } catch (e) {
      if (!mounted) return;
      final cancelled = e is PanDownloadException &&
          e.failure == PanDownloadFailure.cancelled;
      setState(() {
        _download = cancelled
            ? null
            : PanDownloadStatus.failed(entry.name, _describe(e));
      });
    }
  }

  Future<void> _openSaved(SavedPanFile file) async {
    final message = context.l10n.panNoApp;
    if (!await _downloads.open(file) && mounted) _showMessage(message);
  }

  /// Download links contain the access key, so raw network errors, which
  /// quote the address, are never shown.
  String _describe(Object error) {
    final l10n = context.l10n;
    return switch (error) {
      PanApiException(isClientRejected: true) => l10n.panClientRejected,
      PanApiException(:final message) => message,
      IdsLoginException(:final message) => message,
      PanAccountRefusedException(isUnregistered: true) => l10n.panNotActivated,
      PanAccountRefusedException(:final message) =>
        '$message\n${l10n.panMaybeNotActivated}'.trim(),
      PanDownloadException(:final failure, :final serverMessage) =>
        switch (failure) {
          PanDownloadFailure.saveFailed => l10n.panSaveFailed,
          PanDownloadFailure.incomplete => l10n.panIncomplete,
          _ => serverMessage ?? l10n.panBadResponse,
        },
      FormatException(:final message) => message,
      TimeoutException() => l10n.panNetworkError,
      _ when isNetworkUnreachableError(error) => l10n.panNetworkError,
      _ => l10n.panBadResponse,
    };
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _handleBack() async {
    if (_path.length > 1) {
      return _openPath(_path.sublist(0, _path.length - 1));
    }
    final l10n = context.l10n;
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.panLeaveTitle),
        content: Text(l10n.panLeaveBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.panLeaveQuit),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.panLeaveStay),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.pop(context);
  }

  void _openActivation() =>
      openExternalLink(context, CampusPanService.activationUri);

  void _openInBrowser() =>
      openExternalLink(context, PanClientConfig.siteUri);

  @override
  Widget build(BuildContext context) {
    final settingsVm = AppScope.of(context).settingsViewModel;
    return ListenableBuilder(
      listenable: settingsVm,
      builder: (context, _) {
        final liquidGlass = settingsVm.settings.liquidGlass;
        final download = _download;
        return PopScope(
          canPop: _path.length == 1 && !_isDownloading,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _handleBack();
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (liquidGlass) const LiquidGlassBackdrop(),
              Scaffold(
                backgroundColor: liquidGlass ? Colors.transparent : null,
                appBar: AppBar(
                  flexibleSpace:
                      liquidGlass ? const LiquidGlassAppBarBackground() : null,
                  title: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(context.l10n.featurePanTitle),
                  ),
                  actions: [
                    IconButton(
                      tooltip: context.l10n.panOpenInBrowser,
                      icon: const Icon(Icons.open_in_new_rounded),
                      onPressed: _openInBrowser,
                    ),
                    IconButton(
                      tooltip: context.l10n.panRefresh,
                      icon: const Icon(Icons.refresh_rounded),
                      onPressed: _loading || _needsLogin ? null : _load,
                    ),
                    const DonateActionButton(),
                  ],
                ),
                body: Column(
                  children: [
                    _buildNotice(context),
                    if (!_needsLogin) _buildPath(context),
                    Expanded(child: _buildBody(context, liquidGlass)),
                  ],
                ),
                bottomNavigationBar: download == null
                    ? null
                    : PanDownloadBar(
                        status: download,
                        liquidGlass: liquidGlass,
                        onCancel: _downloads.cancel,
                        onOpen: _openSaved,
                        onClose: () => setState(() => _download = null),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNotice(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          Icon(Icons.no_encryption_outlined, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.l10n.panInsecureNotice,
              style: theme.textTheme.bodySmall?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPath(BuildContext context) => Container(
        height: 48,
        alignment: Alignment.centerLeft,
        child: SingleChildScrollView(
          // Keeps the current folder in view when the path is long.
          reverse: true,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              for (final (index, folder) in _path.indexed) ...[
                if (index > 0) const Icon(Icons.chevron_right, size: 18),
                TextButton(
                  onPressed: index == _path.length - 1
                      ? null
                      : () => _openPath(_path.sublist(0, index + 1)),
                  child: Text(folder.name ?? context.l10n.panRoot),
                ),
              ],
            ],
          ),
        ),
      );

  Widget _buildBody(BuildContext context, bool liquidGlass) {
    final l10n = context.l10n;
    if (_loading && _entries.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_needsLogin) {
      return _buildMessage(
        liquidGlass,
        icon: Icons.lock_outline_rounded,
        text: _error ?? l10n.panNeedsLogin,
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
      return _buildMessage(
        liquidGlass,
        icon: Icons.cloud_off_outlined,
        text: error,
        actions: [
          OutlinedButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(l10n.panRetry),
          ),
          if (_needsActivation)
            FilledButton.icon(
              onPressed: _openActivation,
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: Text(l10n.panActivate),
            )
          else
            FilledButton.tonalIcon(
              onPressed: _openInBrowser,
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: Text(l10n.panOpenInBrowser),
            ),
        ],
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        itemCount: _entries.isEmpty || _hasMore
            ? _entries.length + 1
            : _entries.length,
        itemBuilder: (context, index) => index < _entries.length
            ? _buildEntry(context, _entries[index], liquidGlass)
            : _buildListEnd(context),
      ),
    );
  }

  Widget _buildMessage(
    bool liquidGlass, {
    required IconData icon,
    required String text,
    required List<Widget> actions,
  }) =>
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          LiquidGlassCard(
            enabled: liquidGlass,
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Icon(
                  icon,
                  size: 42,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 10),
                Text(text, textAlign: TextAlign.center),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: actions,
                ),
              ],
            ),
          ),
        ],
      );

  Widget _buildEntry(BuildContext context, PanEntry entry, bool liquidGlass) {
    final scheme = Theme.of(context).colorScheme;
    final modified = entry.modifiedAt;
    final details = [
      if (!entry.isFolder) formatFileSize(entry.size),
      if (modified != null) DateFormat('yyyy-MM-dd HH:mm').format(modified),
    ].join(' · ');
    return LiquidGlassCard(
      key: ValueKey('pan_entry_${entry.id}'),
      enabled: liquidGlass,
      borderRadius: 16,
      child: ListTile(
        leading: Icon(
          entry.isFolder ? Icons.folder_rounded : _fileIcon(entry.name),
          color: entry.isFolder ? scheme.primary : scheme.onSurfaceVariant,
        ),
        title: Text(
          entry.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: details.isEmpty ? null : Text(details),
        trailing: entry.isFolder
            ? const Icon(Icons.chevron_right)
            : IconButton(
                tooltip: context.l10n.panDownload,
                icon: const Icon(Icons.download_rounded),
                onPressed: () => _startDownload(entry),
              ),
        onTap: entry.isFolder
            ? () => _openPath([..._path, _Folder(entry.id, entry.name)])
            : null,
      ),
    );
  }

  Widget _buildListEnd(BuildContext context) {
    final l10n = context.l10n;
    if (_entries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 48),
        child: Text(
          l10n.panEmpty,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }
    if (_loadMoreFailed) {
      return Center(
        child: TextButton(
          onPressed: _loadMore,
          child: Text(l10n.panLoadMoreFailed),
        ),
      );
    }
    // Reaching the end of the list loads the next part.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadMore();
    });
    return const Padding(
      padding: EdgeInsets.all(16),
      child: Center(child: CircularProgressIndicator()),
    );
  }

  static IconData _fileIcon(String name) =>
      switch (name.split('.').last.toLowerCase()) {
        'jpg' || 'jpeg' || 'png' || 'gif' || 'webp' || 'bmp' || 'heic' =>
          Icons.image_outlined,
        'mp4' || 'mov' || 'mkv' || 'avi' || 'wmv' => Icons.movie_outlined,
        'mp3' || 'wav' || 'flac' || 'm4a' => Icons.audio_file_outlined,
        'pdf' => Icons.picture_as_pdf_outlined,
        'ppt' || 'pptx' => Icons.slideshow_outlined,
        'xls' || 'xlsx' || 'csv' => Icons.table_chart_outlined,
        'zip' || 'rar' || '7z' || 'tar' || 'gz' => Icons.folder_zip_outlined,
        'doc' || 'docx' || 'txt' || 'md' => Icons.description_outlined,
        _ => Icons.insert_drive_file_outlined,
      };
}
