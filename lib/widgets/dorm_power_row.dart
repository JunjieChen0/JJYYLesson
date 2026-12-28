import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/dorm_power.dart';
import '../repositories/dorm_power_repository.dart';
import '../services/dorm_power_service.dart';
import '../services/njust_session.dart';
import '../utils/dorm_power_format.dart';
import '../views/dorm_power_page.dart';

/// The dormitory electricity in the balance card, a line for each room.
class DormPowerRow extends StatefulWidget {
  const DormPowerRow({super.key, required this.studentId, required this.isDemo});

  final String studentId;
  final bool isDemo;

  @override
  State<DormPowerRow> createState() => _DormPowerRowState();
}

class _DormPowerRowState extends State<DormPowerRow> {
  static const _maxAge = Duration(hours: 1);
  static const _repository = DormPowerRepository();

  List<DormPower> _rooms = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void didUpdateWidget(DormPowerRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.studentId == widget.studentId) return;
    _rooms = const [];
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  /// Shows what is kept, then asks again if it is old.
  Future<void> _load() async {
    if (!mounted || widget.isDemo) return;
    final studentId = widget.studentId;
    final kept = await _repository.load(studentId);
    if (!mounted || widget.studentId != studentId) return;
    setState(() => _rooms = kept);
    final controller = AppScope.of(context);
    final service = DormPowerService(controller.session);
    // Trying again for each room could lock the account.
    var needsLogin = false;
    for (final power in kept) {
      if (needsLogin && !power.room.isJiangyin) continue;
      final checkedAt = power.reading?.checkedAt;
      if (checkedAt != null && DateTime.now().difference(checkedAt) < _maxAge) {
        continue;
      }
      try {
        final reading = await controller.loginViewModel.runWithAutoRelogin(
          () => service.read(power.room),
        );
        await _repository.update(
          studentId,
          power.room,
          (kept) => kept.withReading(reading),
        );
      } catch (e) {
        needsLogin |= e is IdsLoginException;
        // The page behind this line says what is wrong.
        controller.session.log.warn('POWER', '宿舍电费自动刷新失败 ${e.runtimeType}');
      }
      final rooms = await _repository.load(studentId);
      if (!mounted || widget.studentId != studentId) return;
      setState(() => _rooms = rooms);
    }
  }

  Future<void> _open() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const DormPowerPage()),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final rooms = widget.isDemo ? [demoDormPower()] : _rooms;
    return Column(
      children: [
        if (rooms.isEmpty) _buildLine(context, null, 0),
        for (final (index, power) in rooms.indexed)
          _buildLine(context, power, index),
      ],
    );
  }

  Widget _buildLine(BuildContext context, DormPower? power, int index) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final reading = power?.reading;
    final color =
        (power?.isLow ?? false) ? scheme.error : scheme.onPrimaryContainer;
    return InkWell(
      key: ValueKey('dorm_power_row${index == 0 ? '' : '_$index'}'),
      borderRadius: BorderRadius.circular(12),
      onTap: _open,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 8, 8, 0),
        child: Row(
          children: [
            Icon(Icons.bolt_rounded, size: 16, color: scheme.primary),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                power == null
                    ? l10n.dormPower
                    : l10n.dormPowerOf(power.room.label),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelMedium?.copyWith(
                  color: scheme.onPrimaryContainer.withValues(alpha: 0.85),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              power == null
                  ? l10n.dormPowerChoose
                  : reading == null
                      ? '--'
                      : dormPowerAmount(l10n, power.room, reading.left),
              style: textTheme.titleSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 18, color: color),
          ],
        ),
      ),
    );
  }
}
