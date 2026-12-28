import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/dorm_power.dart';
import '../repositories/dorm_power_repository.dart';
import '../services/dorm_power_service.dart';
import '../services/njust_session.dart';
import '../utils/dorm_power_format.dart';
import '../widgets/school_site_widgets.dart';
import '../widgets/student_affairs_widgets.dart';
import 'lost_found_publish_page.dart';
import 'reminder_widget_settings_page.dart';

/// Shown in demo mode, where nobody has a room.
DormPower demoDormPower() => DormPower(
      room: const DormRoom.nanjing(label: '示例宿舍 101', path: ['', '', '', '']),
      reading: DormPowerReading(left: 86.5, checkedAt: DateTime.now()),
    );

/// What electricity is left in the user's rooms, and when to warn about it.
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
  final _building = TextEditingController();
  final _room = TextEditingController();
  late final DormPowerService _service =
      widget.service ?? DormPowerService(AppScope.of(context).session);

  List<DormPower> _rooms = const [];
  bool _loading = true;
  String? _error;

  bool _choosing = false;
  bool _jiangyin = false;
  JiangyinDormKind _kind = JiangyinDormKind.student;

  /// Whether the user types the whole number the school's system knows.
  bool _typesAccount = false;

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
    _building.dispose();
    _room.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (_isDemo) {
      return setState(() {
        _rooms = [demoDormPower()];
        _loading = false;
      });
    }
    final kept = await _repository.load(_studentId);
    if (!mounted) return;
    setState(() {
      _rooms = kept;
      _loading = false;
    });
    await (kept.isEmpty ? _choose() : _refresh());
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
    if (_rooms.isEmpty || _isDemo) return;
    await _run(() async {
      Object? failure;
      IdsLoginException? signedOut;
      for (final power in _rooms) {
        if (signedOut != null && !power.room.isJiangyin) continue;
        try {
          final reading = await _service.read(power.room);
          await _change(power.room, (kept) => kept.withReading(reading));
        } on IdsLoginException catch (e) {
          signedOut = e;
        } catch (e) {
          // The other rooms may still answer.
          failure ??= e;
        }
      }
      if (signedOut ?? failure case final e?) throw e;
    });
  }

  /// Changes what is kept, which may be newer than what is shown.
  Future<void> _edit(
    List<DormPower> Function(List<DormPower> kept) change,
  ) async {
    if (!mounted) return;
    if (_isDemo) return setState(() => _rooms = change(_rooms));
    final studentId = _studentId;
    await _repository.edit(studentId, change);
    // Another change may have been faster.
    final rooms = await _repository.load(studentId);
    if (mounted) setState(() => _rooms = rooms);
  }

  /// Changes one room, if it is still kept.
  Future<void> _change(
    DormRoom room,
    DormPower Function(DormPower kept) change,
  ) =>
      _edit(
        (kept) => [
          for (final power in kept)
            power.room.isSameAs(room) ? change(power) : power,
        ],
      );

  Future<void> _remove(DormPower power) async {
    final l10n = context.l10n;
    final isConfirmed = await confirmLostFound(
      context,
      title: l10n.dormPowerRemoveOf(power.room.label),
      body: l10n.dormPowerRemoveHint,
      action: l10n.dormPowerRemove,
    );
    if (!isConfirmed || !mounted) return;
    await _edit(
      (kept) => [
        for (final other in kept)
          if (!other.room.isSameAs(power.room)) other,
      ],
    );
    if (mounted && _rooms.isEmpty) await _choose();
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
        await _edit(
          (kept) => [
            for (final power in kept)
              power.room.isSameAs(room) ? power.withReading(reading) : power,
            if (!kept.any((power) => power.room.isSameAs(room)))
              DormPower(room: room, reading: reading),
          ],
        );
        if (!mounted) return;
        setState(() {
          _choosing = false;
          _chosen = _chosen.take(1).toList();
          _levels = _levels.take(2).toList();
        });
      });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final error = _error;
    final isFull = _rooms.length >= DormPowerRepository.maxRooms;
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
            for (final power in _rooms) _buildRoom(context, power),
            if (_rooms.any((power) => power.alertEnabled)) _buildSyncHint(),
            if (_choosing)
              _buildChooser(context)
            else if (_rooms.isNotEmpty && !_isDemo) ...[
              const SizedBox(height: 4),
              OutlinedButton.icon(
                key: const ValueKey('dorm_power_add'),
                onPressed: isFull || _loading ? null : _choose,
                icon: const Icon(Icons.add_rounded),
                label: Text(
                  isFull
                      ? l10n.dormPowerFull(DormPowerRepository.maxRooms)
                      : l10n.dormPowerAdd,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRoom(BuildContext context, DormPower power) {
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
                IconButton(
                  key: ValueKey('dorm_power_remove_${power.room.label}'),
                  tooltip: l10n.dormPowerRemove,
                  onPressed: _loading ? null : () => _remove(power),
                  icon: const Icon(Icons.delete_outline_rounded),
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
          ..._buildAlert(l10n, power),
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
          if (_jiangyin)
            ..._buildJiangyin(l10n)
          else if (_levels.isEmpty && !_loading)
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

  /// The number to ask with, or null as long as something is missing.
  String? get _jiangyinAccount {
    if (!_typesAccount) {
      return _kind.accountOf(building: _building.text, room: _room.text);
    }
    final account = _account.text.trim();
    return account.isEmpty ? null : account;
  }

  List<Widget> _buildJiangyin(AppLocalizations l10n) {
    final account = _jiangyinAccount;
    final isYouth = _kind == JiangyinDormKind.youth;
    Widget field(
      String key,
      TextEditingController controller,
      String label,
      String example, {
      bool isNumber = false,
    }) =>
        TextField(
          key: ValueKey(key),
          controller: controller,
          keyboardType: isNumber ? TextInputType.number : null,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: label,
            helperText: example,
            helperMaxLines: 3,
            border: const OutlineInputBorder(),
          ),
        );
    return [
      if (_typesAccount)
        field(
          'dorm_power_account',
          _account,
          l10n.dormAccount,
          l10n.dormAccountHint,
        )
      else ...[
        Wrap(
          spacing: 8,
          children: [
            for (final kind in JiangyinDormKind.values)
              ChoiceChip(
                label: Text(switch (kind) {
                  JiangyinDormKind.student => l10n.dormKindStudent,
                  JiangyinDormKind.teacher => l10n.dormKindTeacher,
                  JiangyinDormKind.youth => l10n.dormKindYouth,
                }),
                showCheckmark: false,
                selected: kind == _kind,
                onSelected: (_) => setState(() {
                  if (kind == _kind) return;
                  _kind = kind;
                  _building.clear();
                  _room.clear();
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: field(
                'dorm_power_building',
                _building,
                isYouth ? l10n.dormBuildingName : l10n.dormBuildingNumber,
                l10n.dormExample(isYouth ? '诚意楼' : '10'),
                isNumber: !isYouth,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: field(
                'dorm_power_room',
                _room,
                l10n.dormAccount,
                l10n.dormExample(isYouth ? 'A102' : '103'),
                isNumber: !isYouth,
              ),
            ),
          ],
        ),
      ],
      SwitchListTile(
        key: const ValueKey('dorm_power_whole'),
        contentPadding: EdgeInsets.zero,
        title: Text(l10n.dormWholeNumber),
        value: _typesAccount,
        onChanged: (value) => setState(() => _typesAccount = value),
      ),
      FilledButton(
        key: const ValueKey('dorm_power_query'),
        onPressed:
            _loading || account == null ? null : () => _useAccount(account),
        child: Text(
          account == null || _typesAccount
              ? l10n.dormPowerQuery
              : l10n.dormPowerQueryOf(account),
        ),
      ),
    ];
  }

  void _useAccount(String account) {
    FocusScope.of(context).unfocus();
    _use(DormRoom.jiangyin(account));
  }

  List<Widget> _buildAlert(AppLocalizations l10n, DormPower power) => [
        SwitchListTile(
          key: ValueKey('dorm_power_alert_${power.room.label}'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.dormPowerAlert),
          subtitle: Text(
            l10n.dormPowerAlertHint(
              dormPowerAmount(l10n, power.room, power.threshold),
            ),
          ),
          value: power.alertEnabled,
          onChanged: (value) =>
              _change(power.room, (kept) => kept.withAlert(isEnabled: value)),
        ),
        if (power.alertEnabled)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: [
                for (final threshold in _thresholds)
                  ChoiceChip(
                    label: Text(dormPowerAmount(l10n, power.room, threshold)),
                    showCheckmark: false,
                    selected: threshold == power.threshold,
                    onSelected: (_) => _change(
                      power.room,
                      (kept) => kept.withAlert(threshold: threshold),
                    ),
                  ),
              ],
            ),
          ),
      ];

  /// Only background sync looks at the meters by itself.
  Widget _buildSyncHint() {
    final reminders = AppScope.of(context).systemIntegrationService;
    return ListenableBuilder(
      listenable: reminders,
      builder: (context, _) => reminders.reminderSettings.backgroundSyncEnabled
          ? const SizedBox.shrink()
          : ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.info_outline),
              title: Text(context.l10n.dormPowerNeedsSync),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const ReminderWidgetSettingsPage(),
                ),
              ),
            ),
    );
  }
}
