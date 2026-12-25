import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../services/crash_log.dart';

/// Shown instead of the app when it cannot start, so the user is not left on
/// the splash screen.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({
    super.key,
    required this.error,
    required this.onRetry,
  });

  final Object error;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        localeResolutionCallback: (deviceLocale, _) =>
            resolveSystemLocale(deviceLocale),
        supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: _StartupErrorPage(error: error, onRetry: onRetry),
      );
}

class _StartupErrorPage extends StatefulWidget {
  const _StartupErrorPage({required this.error, required this.onRetry});

  final Object error;
  final Future<void> Function() onRetry;

  @override
  State<_StartupErrorPage> createState() => _StartupErrorPageState();
}

class _StartupErrorPageState extends State<_StartupErrorPage> {
  bool _isRetrying = false;

  Future<void> _retry() async {
    setState(() => _isRetrying = true);
    try {
      await widget.onRetry();
    } finally {
      if (mounted) setState(() => _isRetrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final details = CrashLog.describe(widget.error);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48),
                const SizedBox(height: 16),
                Text(
                  l10n.startupErrorTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(l10n.startupErrorBody, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                SelectableText(
                  details,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _isRetrying ? null : _retry,
                  child: Text(l10n.startupErrorRetry),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () =>
                      Clipboard.setData(ClipboardData(text: details)),
                  child: Text(l10n.startupErrorCopy),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
