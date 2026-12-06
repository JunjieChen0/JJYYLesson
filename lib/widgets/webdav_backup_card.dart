import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../services/webdav_backup_service.dart';
import 'liquid_glass.dart';
import '../l10n/l10n.dart';

/// Card inside BackupPage allowing one-tap Jianguoyun / standard WebDAV upload & restore.
class WebDavBackupCard extends StatefulWidget {
  const WebDavBackupCard({
    super.key,
    required this.liquidGlass,
    required this.onBuildBackupBytes,
    required this.onRestoreBackupBytes,
    this.service,
  });

  final bool liquidGlass;
  final Uint8List Function() onBuildBackupBytes;
  final Future<void> Function(Uint8List bytes) onRestoreBackupBytes;
  final WebDavBackupService? service;

  @override
  State<WebDavBackupCard> createState() => _WebDavBackupCardState();
}

class _WebDavBackupCardState extends State<WebDavBackupCard> {
  final _urlCtrl = TextEditingController();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _dirCtrl = TextEditingController();
  late final WebDavBackupService _service =
      widget.service ?? WebDavBackupService();

  WebDavConfig _config = const WebDavConfig();
  List<WebDavRemoteFile> _remoteFiles = const [];
  bool _loaded = false;
  bool _busy = false;
  bool _obscurePass = true;
  bool _expanded = false;
  String? _statusMessage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _loadSaved();
    }
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    _dirCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSaved() async {
    final sys = AppScope.of(context).systemIntegrationService;
    final cfg = await WebDavBackupService.loadConfig();
    final pwd = await sys.readVaultSecret('webdav_password') ?? '';
    if (!mounted) return;
    setState(() {
      _config = cfg;
      _urlCtrl.text = cfg.serverUrl;
      _userCtrl.text = cfg.username;
      _dirCtrl.text = cfg.remoteDir;
      _passCtrl.text = pwd;
      _expanded = cfg.isConfigured;
    });
  }

  WebDavConfig _readFormConfig() => _config.copyWith(
        serverUrl: _urlCtrl.text.trim(),
        username: _userCtrl.text.trim(),
        remoteDir:
            _dirCtrl.text.trim().isEmpty ? 'JJYYLesson' : _dirCtrl.text.trim(),
      );

  Future<void> _persistCredentials(WebDavConfig cfg) async {
    final sys = AppScope.of(context).systemIntegrationService;
    await WebDavBackupService.saveConfig(cfg);
    if (_passCtrl.text.isNotEmpty) {
      await sys.saveVaultSecret('webdav_password', _passCtrl.text);
    } else {
      await sys.deleteVaultSecret('webdav_password');
    }
    if (mounted) setState(() => _config = cfg);
  }

  bool _validateInputs() {
    if (_urlCtrl.text.trim().isEmpty ||
        _userCtrl.text.trim().isEmpty ||
        _passCtrl.text.isEmpty) {
      setState(() => _statusMessage = context.l10n.webdavBackupCard0);
      return false;
    }
    return true;
  }

  Future<void> _testAndList() async {
    if (!_validateInputs()) return;
    setState(() {
      _busy = true;
      _statusMessage = context.l10n.webdavBackupCard1;
    });
    try {
      final cfg = _readFormConfig();
      await _persistCredentials(cfg);
      await _service.testConnection(cfg, _passCtrl.text);
      final files = await _service.listBackups(cfg, _passCtrl.text);
      if (mounted) {
        setState(() {
          _remoteFiles = files;
          _statusMessage = context.l10n.webdavBackupCard2(files.length);
        });
      }
    } catch (e) {
      if (mounted) setState(() => _statusMessage = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _uploadNow() async {
    if (!_validateInputs()) return;
    setState(() {
      _busy = true;
      _statusMessage = context.l10n.webdavBackupCard3;
    });
    try {
      final cfg = _readFormConfig().copyWith(
        lastSyncIso: DateTime.now().toIso8601String(),
      );
      await _persistCredentials(cfg);
      final bytes = widget.onBuildBackupBytes();
      final name =
          'jjyy_${DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first}.jjyybackup';
      await _service.uploadBackup(
        config: cfg,
        password: _passCtrl.text,
        fileName: name,
        bytes: bytes,
      );
      final files = await _service.listBackups(cfg, _passCtrl.text);
      if (mounted) {
        setState(() {
          _remoteFiles = files;
          _statusMessage = context.l10n.webdavBackupCard4(name);
        });
      }
    } catch (e) {
      if (mounted) setState(() => _statusMessage = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreFile(WebDavRemoteFile file) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.webdavBackupCard5),
        content: Text(context.l10n.webdavBackupCard6(file.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.webdavBackupCard7),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.l10n.webdavBackupCard8),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() {
      _busy = true;
      _statusMessage = context.l10n.webdavBackupCard9(file.name);
    });
    try {
      final cfg = _readFormConfig();
      final bytes = await _service.downloadBackup(
        config: cfg,
        password: _passCtrl.text,
        hrefOrName: file.href,
      );
      await widget.onRestoreBackupBytes(bytes);
      if (mounted) {
        setState(() => _statusMessage = context.l10n.webdavBackupCard10(file.name));
      }
    } catch (e) {
      if (mounted) setState(() => _statusMessage = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteFile(WebDavRemoteFile file) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return AlertDialog(
          title: Text(ctx.l10n.webdavDeleteConfirmTitle),
          content: Text(ctx.l10n.webdavDeleteConfirmContent(file.name)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.l10n.webdavBackupCard7),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ctx.l10n.webdavBackupCard25),
            ),
          ],
        );
      },
    );
    if (confirm != true || !mounted) return;

    setState(() => _busy = true);
    try {
      final cfg = _readFormConfig();
      await _service.deleteBackup(
        config: cfg,
        password: _passCtrl.text,
        hrefOrName: file.href,
      );
      final files = await _service.listBackups(cfg, _passCtrl.text);
      if (mounted) {
        setState(() {
          _remoteFiles = files;
          _statusMessage = context.l10n.webdavBackupCard11(file.name);
        });
      }
    } catch (e) {
      if (mounted) setState(() => _statusMessage = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return LiquidGlassCard(
      enabled: widget.liquidGlass,
      child: Column(
        children: [
          ListTile(
            leading: Icon(Icons.cloud_sync_outlined, color: scheme.primary),
            title: Text(context.l10n.webdavBackupCard12),
            subtitle: Text(
              _config.isConfigured
                  ? context.l10n.webdavBackupCard13(_config.username, _config.normalizedRemoteDir)
                  : context.l10n.webdavBackupCard14,
            ),
            trailing: Icon(
              _expanded ? Icons.expand_less : Icons.expand_more,
            ),
            onTap: () => setState(() => _expanded = !_expanded),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.bolt_rounded, size: 16),
                        label: Text(context.l10n.webdavBackupCard15),
                        onPressed: () {
                          _urlCtrl.text = WebDavConfig.jianguoyunUrl;
                          if (_dirCtrl.text.trim().isEmpty) {
                            _dirCtrl.text = 'JJYYLesson';
                          }
                        },
                      ),
                      Text(
                        context.l10n.webdavBackupCard16,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _urlCtrl,
                    decoration: InputDecoration(
                      labelText: context.l10n.webdavBackupCard17,
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: _userCtrl,
                          decoration: InputDecoration(
                            labelText: context.l10n.webdavBackupCard18,
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _dirCtrl,
                          decoration: InputDecoration(
                            labelText: context.l10n.webdavBackupCard19,
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _passCtrl,
                    obscureText: _obscurePass,
                    decoration: InputDecoration(
                      labelText: context.l10n.webdavBackupCard20,
                      border: const OutlineInputBorder(),
                      isDense: true,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePass
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () =>
                            setState(() => _obscurePass = !_obscurePass),
                      ),
                    ),
                  ),
                  if (_statusMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _statusMessage!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _testAndList,
                          icon: const Icon(Icons.cloud_queue_rounded, size: 17),
                          label: Text(context.l10n.webdavBackupCard21),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _busy ? null : _uploadNow,
                          icon: _busy
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.cloud_upload_outlined, size: 17),
                          label: Text(context.l10n.webdavBackupCard22),
                        ),
                      ),
                    ],
                  ),
                  if (_remoteFiles.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      context.l10n.webdavBackupCard23,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    for (final f in _remoteFiles)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.insert_drive_file_outlined),
                        title: Text(
                          f.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${(f.sizeBytes / 1024).toStringAsFixed(1)} KB${f.lastModified.isNotEmpty ? ' · ${f.lastModified}' : ''}',
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: context.l10n.webdavBackupCard24,
                              icon: Icon(
                                Icons.cloud_download_outlined,
                                color: scheme.primary,
                              ),
                              onPressed: _busy ? null : () => _restoreFile(f),
                            ),
                            IconButton(
                              tooltip: context.l10n.webdavBackupCard25,
                              icon: Icon(
                                Icons.delete_outline,
                                color: scheme.error,
                              ),
                              onPressed: _busy ? null : () => _deleteFile(f),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
