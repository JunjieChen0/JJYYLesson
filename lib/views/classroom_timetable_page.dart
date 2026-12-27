import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../data/schedule_time_format.dart';
import '../l10n/l10n.dart';
import '../models/classroom_availability.dart';
import '../services/njust_jwc_service.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/student_affairs_widgets.dart';
import 'campus_map_page.dart';

/// What happens in one classroom during a whole week.
class ClassroomTimetablePage extends StatefulWidget {
  const ClassroomTimetablePage({
    super.key,
    required this.roomName,
    required this.semester,
    required this.campusId,
    required this.buildingId,
    required this.initialWeek,
    this.inJiangyin = false,
  });

  final String roomName;
  final String semester;
  final String campusId;

  /// Empty if unknown, which makes the school send the whole campus.
  final String buildingId;
  final int initialWeek;
  final bool inJiangyin;

  @override
  State<ClassroomTimetablePage> createState() => _ClassroomTimetablePageState();
}

class _ClassroomTimetablePageState extends State<ClassroomTimetablePage> {
  late int _week = widget.initialWeek;
  final Map<int, ClassroomWeek> _loaded = {};
  final Map<int, GlobalKey<XgLoaderState<ClassroomWeek>>> _loaders = {};

  Future<ClassroomWeek> _load(int week) async =>
      _loaded[week] ??
      await NjustJwcService(AppScope.of(context).session).fetchClassroomWeek(
        semester: widget.semester,
        campusId: widget.campusId,
        buildingId: widget.buildingId,
        week: week,
        roomName: widget.roomName,
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final totalWeeks =
        AppScope.of(context).settingsViewModel.settings.totalWeeks;
    final week = _week;
    return XgScaffold(
      title: widget.roomName,
      actions: [
        IconButton(
          tooltip: l10n.roomOnMap,
          icon: const Icon(Icons.map_outlined),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => CampusMapPage(
                classroom: widget.roomName,
                classroomInJiangyin: widget.inJiangyin,
              ),
            ),
          ),
        ),
      ],
      body: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: l10n.roomPreviousWeek,
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: week > 1 ? () => setState(() => _week--) : null,
              ),
              Text(
                l10n.roomWeek(week),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              IconButton(
                tooltip: l10n.roomNextWeek,
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed:
                    week < totalWeeks ? () => setState(() => _week++) : null,
              ),
            ],
          ),
          Expanded(
            child: XgLoader<ClassroomWeek>(
              key: _loaders.putIfAbsent(week, GlobalKey.new),
              load: () => _load(week),
              onLoaded: (data) => _loaded[week] = data,
              onRefresh: () async {
                _loaded.remove(week);
                await _loaders[week]?.currentState?.reload();
              },
              loginHint: l10n.emptyRoom31,
              builder: (context, data) => ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 28),
                children: [
                  if (data.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 48),
                      child: Text(l10n.roomNoData, textAlign: TextAlign.center),
                    )
                  else ...[
                    LiquidGlassCard(
                      enabled: AppScope.of(context)
                          .settingsViewModel
                          .settings
                          .liquidGlass,
                      padding: const EdgeInsets.fromLTRB(2, 4, 6, 8),
                      child: _WeekGrid(
                        days: data,
                        isThisWeek: week == _currentWeek(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.roomHint,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  int _currentWeek() {
    final controller = AppScope.of(context);
    final settings = controller.settingsViewModel.settings;
    final schedule = controller.scheduleViewModel.schedule;
    return schedule.currentWeekForDate(
      ScheduleTimeFormat.nowBeijing(),
      overrideStart: schedule.effectiveSemesterStart(
        overrideStart: settings.semesterStartDate,
      ),
      maxWeeks: settings.totalWeeks,
    );
  }
}

class _WeekGrid extends StatelessWidget {
  const _WeekGrid({required this.days, required this.isThisWeek});

  final ClassroomWeek days;
  final bool isThisWeek;

  static const double _periodWidth = 38;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final today = isThisWeek ? ScheduleTimeFormat.nowBeijing().weekday : 0;
    return Table(
      columnWidths: const {0: FixedColumnWidth(_periodWidth)},
      defaultVerticalAlignment: TableCellVerticalAlignment.intrinsicHeight,
      children: [
        TableRow(
          children: [
            const SizedBox.shrink(),
            for (var day = 1; day <= 7; day++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    context.l10n.weekdayShort(day),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          day == today ? FontWeight.w800 : FontWeight.w500,
                      color: day == today ? scheme.primary : null,
                    ),
                  ),
                ),
              ),
          ],
        ),
        for (var i = 0; i < ClassroomStatus.bigSectionDefs.length; i++)
          TableRow(
            children: [
              _periodLabel(context, i),
              for (var day = 1; day <= 7; day++)
                _slot(context, day, days[day]?.slots[i]),
            ],
          ),
      ],
    );
  }

  Widget _periodLabel(BuildContext context, int index) {
    final def = ClassroomStatus.bigSectionDefs[index];
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${def.start}-${def.end}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              ScheduleTimeFormat.sectionAt(def.start).start,
              style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  Widget _slot(BuildContext context, int day, ClassroomSlotStatus? slot) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final free = slot?.isFree ?? false;
    final occupied = slot != null && !slot.isFree && !slot.isUnknown;
    final label = free
        ? l10n.emptyRoom40
        : occupied
            ? slot.occupiedText.split('\n').first
            : l10n.emptyRoomUnknown;
    return Padding(
      padding: const EdgeInsets.all(1.5),
      child: Material(
        color: free
            ? Colors.green.withValues(alpha: 0.15)
            : occupied
                ? scheme.primaryContainer
                : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: occupied ? () => _showLesson(context, day, slot) : null,
          child: Container(
            constraints: const BoxConstraints(minHeight: 84),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
            child: Text(
              label,
              maxLines: 5,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                height: 1.25,
                fontWeight: occupied ? FontWeight.w600 : FontWeight.w500,
                color: free
                    ? (dark ? Colors.green.shade200 : Colors.green.shade800)
                    : occupied
                        ? scheme.onPrimaryContainer
                        : scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showLesson(BuildContext context, int day, ClassroomSlotStatus slot) {
    final lines = slot.occupiedText.split('\n');
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                lines.first,
                style: Theme.of(ctx)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                '${ctx.l10n.weekdayShort(day)} · '
                '${ScheduleTimeFormat.timeRangeFor(slot.startSection, slot.endSection)}',
                style: TextStyle(
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                ),
              ),
              for (final line in lines.skip(1))
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(line),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
