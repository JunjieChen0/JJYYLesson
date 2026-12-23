import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../services/diagnostic_log.dart';
import '../services/njust_session.dart';
import '../services/safari_import_service.dart';
import '../widgets/donate_action_button.dart';

/// Replaces the login page in browsers, where signing in to JWC is impossible:
/// imports what the iOS shortcut copied from the JWC site.
class WebImportPage extends StatefulWidget {
  const WebImportPage({super.key, this.isGate = true});

  final bool isGate;

  @override
  State<WebImportPage> createState() => _WebImportPageState();
}

class _WebImportPageState extends State<WebImportPage> {
  bool _busy = false;
  String? _error;

  /// Loaded up front: Safari only allows copying directly after a tap.
  String? _script;

  @override
  void initState() {
    super.initState();
    rootBundle.loadString(SafariImportService.scriptAsset).then(
      (script) {
        if (mounted) setState(() => _script = script);
      },
      onError: (Object e) => logIgnoredError('web import script', e),
    );
  }

  Future<void> _paste() async {
    final l10n = context.l10n;
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      if (!mounted) return;
      error = await _import(data?.text ?? '');
    } catch (_) {
      // The browser refused access to the clipboard.
      error = l10n.webImportClipboardDenied;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  /// Returns why the import failed, or null on success.
  Future<String?> _import(String text) async {
    final controller = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final scheduleVm = controller.scheduleViewModel;
    final settings = controller.settingsViewModel.settings;
    try {
      final result = await SafariImportService.readSchedule(
        text,
        previous: scheduleVm.schedule,
        catalog: scheduleVm.catalog,
      );
      await scheduleVm.setSchedule(
        result,
        overrideStart: settings.semesterStartDate,
        totalWeeks: settings.totalWeeks,
      );
      final readAt = result.syncedAt;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            l10n.webImportDone(
              result.semester,
              result.courses.length,
              readAt == null ? '-' : DateFormat('MM-dd HH:mm').format(readAt),
            ),
          ),
        ),
      );
      if (mounted && !widget.isGate) Navigator.pop(context);
      return null;
    } on FormatException catch (e) {
      return e.message;
    } catch (e) {
      controller.session.log.error('IMPORT', '网页导入失败: $e');
      return l10n.webImportFailed;
    }
  }

  Future<void> _copyScript(String script) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    String message;
    try {
      await Clipboard.setData(ClipboardData(text: script));
      message = l10n.webImportScriptCopied;
    } catch (_) {
      message = l10n.webImportCopyFailed;
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final error = _error;
    final script = _script;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.isGate,
        title: Text(l10n.webImportTitle),
        actions: const [DonateActionButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.webImportIntro, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          Text(l10n.webImportStep1),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: () => launchUrl(NjustSession.jwcSsoService),
            icon: const Icon(Icons.open_in_browser_rounded),
            label: Text(l10n.webImportOpenJwc),
          ),
          const SizedBox(height: 14),
          Text(l10n.webImportStep2),
          const SizedBox(height: 14),
          Text(l10n.webImportStep3),
          const SizedBox(height: 6),
          FilledButton.icon(
            key: const ValueKey('web_import_paste_btn'),
            onPressed: _busy ? null : _paste,
            icon: const Icon(Icons.content_paste_rounded),
            label: Text(l10n.webImportPaste),
          ),
          if (error != null) ...[
            const SizedBox(height: 12),
            Card(
              key: const ValueKey('web_import_error'),
              color: theme.colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  error,
                  style: TextStyle(color: theme.colorScheme.onErrorContainer),
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(l10n.webImportSetupTitle),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.webImportSetupBody),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const ValueKey('web_import_copy_btn'),
                onPressed: script == null ? null : () => _copyScript(script),
                icon: const Icon(Icons.copy_rounded),
                label: Text(l10n.webImportCopyScript),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
