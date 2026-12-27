import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/dorm_power.dart';
import '../repositories/dorm_power_repository.dart';
import '../services/dorm_power_service.dart';
import '../utils/dorm_power_format.dart';
import '../widgets/school_site_widgets.dart';
import '../widgets/student_affairs_widgets.dart';
import 'reminder_widget_settings_page.dart';

/// Shown in demo mode, where nobody has a room.
DormPower demoDormPower() => DormPower(
      room: const DormRoom.nanjing(label: '示例宿舍 101', path: ['', '', '', '']),
      reading: DormPowerReading(left: 86.5, checkedAt: DateTime.now()),
    );

/// What electricity is left in the user's room, and when to warn about it.
class DormPowerPage extends StatefulWidget {
  const DormPowerPage({super.key, this.service});

  /// Replaced in tests.
  final DormPowerService? service;

  @override
  State<DormPowerPage> createState() => _DormPowerPageState();
}

class _DormPowerPageState extends State<DormPowerPage> {
  static const _repository = DormPowerRepository();
  static const _thresholds = [5.0, 10.0, 20.0, 30.0, 50.0];
  static const _roomDepth = 4;

  final _account = TextEditingController();
  late final DormPowerService _service =
      widget.service ?? DormPowerService(AppScope.of(context).session);

  DormPower? _power;
  bool _loading = true;
  String? _error;

  bool _choosing = false;
  bool _jiangyin = false;

  /// The lists loaded so far and what was chosen in all but the last.
  List<List<DormOption>> _levels = const [];
  List<DormOption> _chosen = const [];

  /// Counts failures: a list must not go on showing what was not taken over.
  int _resets = 0;

  bool get _isDemo => AppScope.of(context).loginViewModel.isDemoMode;
  String get _studentId => AppScope.of(context).loginViewModel.lastStudentId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _account.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (_isDemo) {
      return setState(() {
        _power = demoDormPower();
        _loading = false;
      });
    }
    final kept = await _repository.load(_studentId);
    if (!mounted) return;
    setState(() {
      _power = kept;
      _loading = false;
    });
    await (kept == null ? _choose() : _refresh());
  }

  /// Runs [action] unless another is running, and shows what went wrong.
  Future<void> _run(Future<void> Function() action) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AppScope.of(context).loginViewModel.runWithAutoRelogin(action);
    } catch (e) {
      if (mounted) setState(() => _error = describeSiteError(context, e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _refresh() async {
    final power = _power;
    if (power == null || _isDemo) return;
    await _run(() async {
      final reading = await _service.read(power.room);
      // The alert may have been changed in the meantime.
      final current = _power;
      if (current != null) await _keep(current.withReading(reading));
    });
  }

  Future<void> _keep(DormPower power) async {
    if (!mounted) return;
    setState(() => _power = power);
    if (!_isDemo) await _repository.save(_studentId, power);
  }

  Future<void> _choose() async {
    setState(() {
      _choosing = true;
      _error = null;
    });
    if (!_jiangyin && _levels.isEmpty) await _loadLevel(const []);
  }

  Future<void> _loadLevel(List<DormOption> chosen) => _run(() async {
        var path = chosen;
        var levels = _levels.take(chosen.length).toList();
        var next = await _service.options([for (final o in path) o.value]);
        // Nanjing is listed as a single area.
        if (path.isEmpty && next.length == 1) {
          levels = [next];
          path = next;
          next = await _service.options([next.single.value]);
        }
        if (!mounted) return;
        setState(() {
          _chosen = path;
          _levels = [...levels, next];
        });
      });

  Future<void> _pick(int level, DormOption option) async {
    final chosen = [..._chosen.take(level), option];
    if (chosen.length < _roomDepth) {
      await _loadLevel(chosen);
    } else {
      await _use(
        DormRoom.nanjing(
          label: chosen.skip(1).map((o) => o.name).join(' '),
          path: [for (final o in chosen) o.value],
        ),
      );
    }
    if (mounted && !(_chosen.length > level && _chosen[level] == option)) {
      setState(() => _resets++);
    }
  }

  /// A room is only kept once the school has answered for it.
  Future<void> _use(DormRoom room) => _run(() async {
        final reading = await _service.read(room);
        final old = _power;
        await _keep(
          DormPower(
            room: room,
            reading: reading,
            threshold: old?.threshold ?? DormPower.defaultThreshold,
            alertEnabled: old?.alertEnabled ?? true,
          ),
        );
        if (mounted) setState(() => _choosing = false);
      });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final power = _power;
    final error = _error;
    return XgScaffold(
      title: l10n.dormPower,
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            if (_loading) const LinearProgressIndicator(),
            if (error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(error, style: TextStyle(color: scheme.error)),
              ),
            if (power != null) ...[
              _buildReading(context, power),
              const SizedBox(height: 12),
            ],
            if (_choosing) ...[
              _buildChooser(context),
              const SizedBox(height: 12),
            ],
            if (power != null) _buildAlert(context, power),
          ],
        ),
      ),
    );
  }

  Widget _buildReading(BuildContext context, DormPower power) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final reading = power.reading;
    return XgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(power.room.label, style: textTheme.titleMedium),
              ),
              if (!_isDemo)
                TextButton(
                  key: const ValueKey('dorm_power_change'),
                  onPressed: _choosing || _loading ? null : _choose,
                  child: Text(l10n.dormPowerChange),
                ),
            ],
          ),
          if (reading != null) ...[
            Text(
              dormPowerAmount(l10n, power.room, reading.left),
              style: textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: power.isLow ? scheme.error : null,
              ),
            ),
            if (power.isLow)
              Text(l10n.dormPowerLowHint, style: TextStyle(color: scheme.error)),
            if (reading.meterTime.isNotEmpty)
              Text(
                l10n.dormPowerMeterTime(reading.meterTime),
                style: textTheme.bodySmall,
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildChooser(BuildContext context) {
    final l10n = context.l10n;
    final names = [l10n.dormBuilding, l10n.dormFloor, l10n.dormRoom];
    return XgCard(
      title: l10n.dormPowerChoose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, label: Text(l10n.dormNanjing)),
              ButtonSegment(value: true, label: Text(l10n.dormJiangyin)),
            ],
            selected: {_jiangyin},
            onSelectionChanged: _loading
                ? null
                : (value) {
                    setState(() => _jiangyin = value.single);
                    _choose();
                  },
          ),
          const SizedBox(height: 12),
          if (_jiangyin) ...[
            TextField(
              key: const ValueKey('dorm_power_account'),
              controller: _account,
              decoration: InputDecoration(
                labelText: l10n.dormAccount,
                helperText: l10n.dormAccountHint,
                helperMaxLines: 3,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const ValueKey('dorm_power_query'),
              onPressed: _loading ? null : _useAccount,
              child: Text(l10n.dormPowerQuery),
            ),
          ] else if (_levels.isEmpty && !_loading)
            OutlinedButton.icon(
              key: const ValueKey('dorm_power_retry'),
              onPressed: _choose,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(l10n.panRetry),
            )
          else
            // The single area above the buildings needs no list.
            for (var level = 1; level < _levels.length; level++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: DropdownButtonFormField<DormOption>(
                  // Another building has other floors.
                  key: ValueKey(
                    'dorm_level_${level}_${_resets}_'
                    '${_chosen.take(level).map((o) => o.value).join()}',
                  ),
                  isExpanded: true,
                  menuMaxHeight: 420,
                  initialValue: level < _chosen.length ? _chosen[level] : null,
                  decoration: InputDecoration(
                    labelText: names[level - 1],
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    for (final option in _levels[level])
                      DropdownMenuItem(value: option, child: Text(option.name)),
                  ],
                  onChanged: _loading
                      ? null
                      : (option) => option == null ? null : _pick(level, option),
                ),
              ),
        ],
      ),
    );
  }

  void _useAccount() {
    final account = _account.text.trim();
    if (account.isEmpty) return;
    FocusScope.of(context).unfocus();
    _use(DormRoom.jiangyin(account));
  }

  Widget _buildAlert(BuildContext context, DormPower power) {
    final l10n = context.l10n;
    final reminders = AppScope.of(context).systemIntegrationService;
    return XgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            key: const ValueKey('dorm_power_alert'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.dormPowerAlert),
            subtitle: Text(
              l10n.dormPowerAlertHint(
                dormPowerAmount(l10n, power.room, power.threshold),
              ),
            ),
            value: power.alertEnabled,
            onChanged: (value) => _keep(power.withAlert(isEnabled: value)),
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final threshold in _thresholds)
                ChoiceChip(
                  label: Text(dormPowerAmount(l10n, power.room, threshold)),
                  selected: threshold == power.threshold,
                  onSelected: power.alertEnabled
                      ? (_) => _keep(power.withAlert(threshold: threshold))
                      : null,
                ),
            ],
          ),
          ListenableBuilder(
            listenable: reminders,
            builder: (context, _) => power.alertEnabled &&
                    !reminders.reminderSettings.backgroundSyncEnabled
                ? ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.info_outline),
                    title: Text(l10n.dormPowerNeedsSync),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const ReminderWidgetSettingsPage(),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
