import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/app_settings.dart';
import '../services/njust_session.dart';

/// A line that shows how the app reaches the school, and changes it.
class NetworkModeTile extends StatelessWidget {
  const NetworkModeTile({super.key, this.dense = false});

  /// Without an icon, for the sign-in form.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return ListenableBuilder(
      listenable: controller.settingsViewModel,
      builder: (context, _) {
        final mode = controller.settingsViewModel.settings.networkMode;
        return ListTile(
          key: const ValueKey('network_mode_tile'),
          dense: dense,
          contentPadding: dense ? EdgeInsets.zero : null,
          visualDensity: dense ? const VisualDensity(vertical: -3) : null,
          leading: dense ? null : const Icon(Icons.alt_route_rounded),
          title: Text(context.l10n.networkMode),
          subtitle: Text('${mode.label} · ${mode.description}'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => showModalBottomSheet<void>(
            context: context,
            showDragHandle: true,
            isScrollControlled: true,
            builder: (_) => const _NetworkModeSheet(),
          ),
        );
      },
    );
  }
}

class _NetworkModeSheet extends StatefulWidget {
  const _NetworkModeSheet();

  @override
  State<_NetworkModeSheet> createState() => _NetworkModeSheetState();
}

class _NetworkModeSheetState extends State<_NetworkModeSheet> {
  bool _checking = false;

  /// Milliseconds until an answer, or null without one.
  ({int? direct, int? webVpn})? _result;

  Future<void> _check() async {
    final session = AppScope.of(context).session;
    setState(() => _checking = true);
    final (direct, webVpn) = await (
      session.responseTime(NjustSession.directProbeUri),
      session.responseTime(NjustSession.webVpnProbeUri),
    ).wait;
    if (!mounted) return;
    setState(() {
      _checking = false;
      _result = (direct: direct, webVpn: webVpn);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settingsVm = AppScope.of(context).settingsViewModel;
    String answer(int? time) =>
        time == null ? l10n.networkNoAnswer : l10n.networkAnswered(time);
    return ListenableBuilder(
      listenable: settingsVm,
      builder: (context, _) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.networkMode,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              RadioGroup<NetworkMode>(
                groupValue: settingsVm.settings.networkMode,
                onChanged: (mode) {
                  if (mode == null) return;
                  settingsVm.update(
                    settingsVm.settings.copyWith(networkMode: mode),
                  );
                },
                child: Column(
                  children: [
                    for (final mode in NetworkMode.values)
                      RadioListTile<NetworkMode>(
                        contentPadding: EdgeInsets.zero,
                        value: mode,
                        title: Text(mode.label),
                        subtitle: Text(mode.description),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _checking ? null : _check,
                icon: const Icon(Icons.network_check_rounded),
                label: Text(_checking ? l10n.networkChecking : l10n.networkCheck),
              ),
              if (_result case final result?) ...[
                const SizedBox(height: 12),
                Text('${l10n.networkDirectRoute}：${answer(result.direct)}'),
                Text('WebVPN：${answer(result.webVpn)}'),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
