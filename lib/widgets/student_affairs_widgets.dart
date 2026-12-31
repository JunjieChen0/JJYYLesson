import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../services/network_error.dart';
import '../services/njust_session.dart';
import '../services/pan_download_service.dart';
import '../services/student_affairs_client.dart';
import '../views/login_page.dart';
import 'donate_action_button.dart';
import 'liquid_glass.dart';

/// What went wrong, for display. Raw network errors quote addresses and are
/// never shown.
String describeXgError(BuildContext context, Object error) {
  final l10n = context.l10n;
  return switch (error) {
    XgApiException(:final message) => message,
    IdsLoginException(:final message) => message,
    PanDownloadException(:final failure, :final serverMessage) =>
      switch (failure) {
        PanDownloadFailure.saveFailed => l10n.panSaveFailed,
        PanDownloadFailure.incomplete => l10n.panIncomplete,
        _ => serverMessage ?? l10n.xgOpenFailed,
      },
    TimeoutException() => l10n.xgNetworkError,
    _ when isNetworkUnreachableError(error) => l10n.xgNetworkError,
    _ => l10n.xgOpenFailed,
  };
}

void showXgMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// The frame shared by the student affairs pages.
class XgScaffold extends StatelessWidget {
  const XgScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
    this.bottomBar,
    this.floatingButton,
  });

  final String title;
  final Widget body;
  final List<Widget> actions;
  final Widget? bottomBar;
  final Widget? floatingButton;

  @override
  Widget build(BuildContext context) {
    final settingsVm = AppScope.of(context).settingsViewModel;
    return ListenableBuilder(
      listenable: settingsVm,
      builder: (context, _) {
        final liquidGlass = settingsVm.settings.liquidGlass;
        return Stack(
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
                  child: Text(title),
                ),
                actions: [...actions, const DonateActionButton()],
              ),
              body: SafeArea(top: false, child: body),
              bottomNavigationBar: bottomBar,
              floatingActionButton: floatingButton,
            ),
          ],
        );
      },
    );
  }
}

class XgCard extends StatelessWidget {
  const XgCard({super.key, required this.child, this.title, this.onTap});

  final Widget child;
  final String? title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.4)),
    );
    final content = Padding(
      padding: const EdgeInsets.all(16),
      child: title == null
          ? child
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title!,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                child,
              ],
            ),
    );
    return LiquidGlassCard(
      enabled: AppScope.of(context).settingsViewModel.settings.liquidGlass,
      borderRadius: 18,
      cardColor: scheme.surfaceContainerLow,
      cardShape: shape,
      margin: const EdgeInsets.only(bottom: 12),
      child: SizedBox(
        width: double.infinity,
        child: onTap == null
            ? content
            : InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: onTap,
                child: content,
              ),
      ),
    );
  }
}

class XgTag extends StatelessWidget {
  const XgTag(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: tint,
        ),
      ),
    );
  }
}

/// A label with its value; long values wrap.
class XgField extends StatelessWidget {
  const XgField(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: Text(value, style: theme.textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

/// A centred message with something to press.
class XgMessage extends StatelessWidget {
  const XgMessage({super.key, required this.text, this.actions = const []});

  final String text;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(text, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              for (final action in actions)
                Padding(padding: const EdgeInsets.only(bottom: 8), child: action),
            ],
          ),
        ),
      );
}

/// Loads something from the student affairs system, signing in when needed.
class XgLoader<T> extends StatefulWidget {
  const XgLoader({
    super.key,
    this.client,
    required this.load,
    required this.builder,
    this.onLoaded,
    this.onRefresh,
    this.onError,
    this.loginHint,
    this.loadingHint,
    this.describeError = describeXgError,
    this.isPublic = false,
  });

  final StudentAffairsClient? client;
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data) builder;

  /// Called with data that is about to be shown, not with what came too late.
  final void Function(T data)? onLoaded;

  /// What pulling down does, if more than [XgLoaderState.reload].
  final Future<void> Function()? onRefresh;

  /// A further way out, offered below “retry”.
  final Widget? onError;

  /// Shown when nobody is signed in; about the student affairs system if null.
  final String? loginHint;

  /// Shown below the spinner, for pages that take long.
  final String? loadingHint;
  final String Function(BuildContext context, Object error) describeError;

  /// Whether it can be seen without signing in.
  final bool isPublic;

  @override
  State<XgLoader<T>> createState() => XgLoaderState<T>();
}

class XgLoaderState<T> extends State<XgLoader<T>> {
  bool _started = false;
  bool _needsLogin = false;
  T? _data;
  String? _error;

  /// Identifies the latest request; answers to older ones are ignored.
  int _request = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.isPublic ||
        AppScope.of(context).loginViewModel.hasSessionCookies) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) reload();
      });
    } else {
      _needsLogin = true;
    }
  }

  /// Keeps showing what is there until the new answer arrives.
  Future<void> reload() async {
    final request = ++_request;
    setState(() {
      _needsLogin = false;
      _error = null;
    });
    try {
      final data = widget.isPublic
          ? await widget.load()
          : await AppScope.of(context)
              .loginViewModel
              .runWithAutoRelogin(widget.load);
      if (!mounted || request != _request) return;
      widget.onLoaded?.call(data);
      setState(() => _data = data);
    } catch (e) {
      if (!mounted || request != _request) return;
      final message = widget.describeError(context, e);
      if (_data != null && e is! IdsLoginException) {
        showXgMessage(context, message);
        return;
      }
      setState(() {
        _data = null;
        _needsLogin = e is IdsLoginException;
        _error = message;
      });
    }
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
    widget.client?.resetSession();
    await reload();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (_needsLogin) {
      return XgMessage(
        text: _error ?? widget.loginHint ?? l10n.xgNeedsLogin,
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
      return XgMessage(
        text: error,
        actions: [
          FilledButton.icon(
            onPressed: reload,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(l10n.panRetry),
          ),
          ?widget.onError,
        ],
      );
    }
    final data = _data;
    if (data == null) {
      final hint = widget.loadingHint;
      if (hint == null) return const Center(child: CircularProgressIndicator());
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              const CircularProgressIndicator(),
              Text(hint, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: widget.onRefresh ?? reload,
      child: widget.builder(context, data),
    );
  }
}
