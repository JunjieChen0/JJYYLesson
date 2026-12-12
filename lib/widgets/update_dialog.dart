import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/update_info.dart';
import '../services/app_update_service.dart';
import '../l10n/l10n.dart';
import 'release_notes_view.dart';

class UpdateDialog extends StatefulWidget {
  const UpdateDialog({
    super.key,
    required this.result,
    required this.service,
    this.allowIgnore = false,
  });

  final UpdateCheckResult result;
  final AppUpdateService service;
  final bool allowIgnore;

  static Future<void> show(
    BuildContext context, {
    required UpdateCheckResult result,
    required AppUpdateService service,
    bool allowIgnore = false,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UpdateDialog(
        result: result,
        service: service,
        allowIgnore: allowIgnore,
      ),
    );
  }

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

enum _UpdatePhase { idle, downloading, readyToInstall, needsPermission, error }

class _UpdateDialogState extends State<UpdateDialog> {
  _UpdatePhase _phase = _UpdatePhase.idle;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  String? _downloadedPath;
  String? _errorText;
  bool _cancelled = false;

  @override
  void dispose() {
    _cancelled = true;
    super.dispose();
  }

  UpdateInfo get _info => widget.result.latest!;

  String _formatSize(int bytes) {
    if (bytes <= 0) return context.l10n.updateDialog0;
    final mb = bytes / (1024 * 1024);
    if (mb >= 1) return '${mb.toStringAsFixed(1)} MB';
    final kb = bytes / 1024;
    return '${kb.toStringAsFixed(0)} KB';
  }

  Future<void> _startDownloadAndInstall() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      await _openInBrowser();
      return;
    }

    if (_downloadedPath != null) {
      await _triggerInstall(_downloadedPath!);
      return;
    }

    setState(() {
      _phase = _UpdatePhase.downloading;
      _receivedBytes = 0;
      _totalBytes = _info.apkAsset?.sizeBytes ?? 0;
      _errorText = null;
      _cancelled = false;
    });

    try {
      final path = await widget.service.downloadApk(
        _info,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _receivedBytes = received;
            if (total > 0) _totalBytes = total;
          });
        },
        isCancelled: () => _cancelled,
      );
      if (!mounted) return;
      _downloadedPath = path;
      await _triggerInstall(path);
    } on StateError catch (e) {
      if (e.message == 'DOWNLOAD_CANCELLED') {
        if (mounted) {
          setState(() => _phase = _UpdatePhase.idle);
        }
        return;
      }
      if (mounted) {
        setState(() {
          _phase = _UpdatePhase.error;
          _errorText = e.toString();
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _UpdatePhase.error;
        _errorText = e.toString();
      });
    }
  }

  Future<void> _triggerInstall(String path) async {
    final canInstall = await widget.service.canRequestPackageInstalls();
    if (!mounted) return;
    if (!canInstall) {
      setState(() => _phase = _UpdatePhase.needsPermission);
      return;
    }
    setState(() => _phase = _UpdatePhase.readyToInstall);
    try {
      await widget.service.installApk(path);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _UpdatePhase.error;
        _errorText = context.l10n.updateDialog1(e);
      });
    }
  }

  Future<void> _openInBrowser() async {
    final uri = Uri.tryParse(_info.htmlUrl) ??
        Uri.parse(AppUpdateService.cnbDistPageUrl);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final asset = _info.apkAsset;
    final progress = (_totalBytes > 0)
        ? (_receivedBytes / _totalBytes).clamp(0.0, 1.0)
        : null;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _cancelled = true;
      },
      child: AlertDialog(
      title: Row(
        children: [
          Icon(Icons.system_update_rounded, color: scheme.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(context.l10n.updateDialog2)),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 360, minWidth: 280),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Chip(
                    label: Text(
                      'v${widget.result.currentVersion.displayName} → v${_info.version.displayName}',
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  if (asset != null)
                    Text(
                      _formatSize(asset.sizeBytes),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                ],
              ),
              if (asset != null) ...[
                const SizedBox(height: 4),
                Text(
                  asset.name,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ],
              const SizedBox(height: 12),
              if (_info.releaseNotes.isNotEmpty)
                ReleaseNotesView(markdown: _info.releaseNotes)
              else
                Text(
                  context.l10n.updateDialog3,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              if (_phase == _UpdatePhase.downloading) ...[
                const SizedBox(height: 16),
                LinearProgressIndicator(value: progress),
                const SizedBox(height: 6),
                Text(
                  _totalBytes > 0
                      ? context.l10n.updateDialog4(_formatSize(_receivedBytes), _formatSize(_totalBytes), ((progress ?? 0) * 100).round())
                      : context.l10n.updateDialog5(_formatSize(_receivedBytes)),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (_phase == _UpdatePhase.needsPermission) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    context.l10n.updateDialog6,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
              if (_phase == _UpdatePhase.readyToInstall) ...[
                const SizedBox(height: 12),
                Text(
                  context.l10n.updateDialog7,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.primary,
                      ),
                ),
              ],
              if (_phase == _UpdatePhase.error && _errorText != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorText!,
                  style: TextStyle(fontSize: 12.5, color: scheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        if (_phase == _UpdatePhase.downloading)
          TextButton(
            onPressed: () {
              _cancelled = true;
              Navigator.pop(context);
            },
            child: Text(context.l10n.updateDialog8),
          )
        else ...[
          if (widget.allowIgnore && _phase == _UpdatePhase.idle)
            TextButton(
              onPressed: () async {
                await widget.service.ignoreTag(_info.tagName);
                if (context.mounted) Navigator.pop(context);
              },
              child: Text(context.l10n.updateDialog9),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.updateDialog10),
          ),
          if (_phase == _UpdatePhase.error)
            TextButton(
              onPressed: _openInBrowser,
              child: Text(context.l10n.updateDialog11),
            ),
          if (_phase == _UpdatePhase.needsPermission)
            OutlinedButton(
              onPressed: () => widget.service.openInstallPermissionSettings(),
              child: Text(context.l10n.updateDialog12),
            ),
          if (asset != null)
            FilledButton(
              onPressed: _startDownloadAndInstall,
              child: Text(
                _phase == _UpdatePhase.needsPermission ||
                        _phase == _UpdatePhase.readyToInstall
                    ? context.l10n.updateDialog13
                    : (_phase == _UpdatePhase.error ? context.l10n.updateDialog14 : context.l10n.updateDialog15),
              ),
            )
          else
            FilledButton(
              onPressed: _openInBrowser,
              child: Text(context.l10n.updateDialog16),
            ),
        ],
      ],
      ),
    );
  }
}
