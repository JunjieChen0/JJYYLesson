import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../services/pan_download_service.dart';
import 'liquid_glass.dart';

/// The latest download on the cloud drive page: running, saved or failed.
@immutable
class PanDownloadStatus {
  const PanDownloadStatus.running(this.name, {this.received = 0, this.total})
      : saved = null,
        error = null;
  const PanDownloadStatus.saved(this.name, SavedPanFile this.saved)
      : received = 0,
        total = null,
        error = null;
  const PanDownloadStatus.failed(this.name, String this.error)
      : received = 0,
        total = null,
        saved = null;

  final String name;
  final int received;
  final int? total;
  final SavedPanFile? saved;
  final String? error;

  bool get isRunning => saved == null && error == null;
}

class PanDownloadBar extends StatelessWidget {
  const PanDownloadBar({
    super.key,
    required this.status,
    required this.liquidGlass,
    required this.onCancel,
    required this.onOpen,
    required this.onClose,
  });

  final PanDownloadStatus status;
  final bool liquidGlass;
  final VoidCallback onCancel;
  final void Function(SavedPanFile file) onOpen;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final saved = status.saved;
    final error = status.error;
    return SafeArea(
      top: false,
      child: LiquidGlassCard(
        enabled: liquidGlass,
        margin: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    saved != null
                        ? l10n.panSaved(saved.location)
                        : error != null
                            ? l10n.panDownloadFailed(status.name)
                            : l10n.panDownloading(status.name),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (error != null)
                    Text(
                      error,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.colorScheme.error),
                    ),
                  if (status.isRunning) ...[
                    const SizedBox(height: 8),
                    LinearProgressIndicator(value: _progress),
                    const SizedBox(height: 4),
                    Text(_amount, style: theme.textTheme.bodySmall),
                  ],
                ],
              ),
            ),
            if (status.isRunning)
              TextButton(onPressed: onCancel, child: Text(l10n.panCancel))
            else ...[
              if (saved != null)
                TextButton(
                  onPressed: () => onOpen(saved),
                  child: Text(l10n.panOpenFile),
                ),
              IconButton(
                tooltip: l10n.panClose,
                icon: const Icon(Icons.close_rounded),
                onPressed: onClose,
              ),
            ],
          ],
        ),
      ),
    );
  }

  double? get _progress {
    final total = status.total;
    return total == null || total <= 0
        ? null
        : (status.received / total).clamp(0.0, 1.0);
  }

  String get _amount {
    final total = status.total;
    final received = formatFileSize(status.received);
    return total == null || total <= 0
        ? received
        : '$received / ${formatFileSize(total)}';
  }
}

String formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  const units = ['KB', 'MB', 'GB', 'TB'];
  var value = bytes / 1024;
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  return '${value.toStringAsFixed(1)} ${units[unit]}';
}
