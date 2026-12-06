import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../data/schedule_time_format.dart';
import '../models/exam_entry.dart';
import '../services/chinese_calendar_service.dart';
import 'calendar_day_cell.dart';
import '../l10n/l10n.dart';

const int kPerpetualMinYear = 1901;
const int kPerpetualMaxYear = 2099;
const double _monthSwipeVelocity = 250;

/// 年月跳转对话框，返回所选月份的 1 号；取消返回 null。
Future<DateTime?> showYearMonthPickerDialog(
  BuildContext context,
  DateTime initial,
) {
  var year = initial.year.clamp(kPerpetualMinYear, kPerpetualMaxYear);
  var month = initial.month;
  return showDialog<DateTime>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: Text(context.l10n.perpetualCalendarSheet7),
        content: Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: year,
                menuMaxHeight: 320,
                decoration: InputDecoration(labelText: context.l10n.perpetualCalendarSheet8),
                items: [
                  for (var y = kPerpetualMinYear; y <= kPerpetualMaxYear; y++)
                    DropdownMenuItem(value: y, child: Text('$y')),
                ],
                onChanged: (v) => setDialogState(() => year = v ?? year),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: month,
                menuMaxHeight: 320,
                decoration: InputDecoration(labelText: context.l10n.perpetualCalendarSheet9),
                items: [
                  for (var m = 1; m <= 12; m++)
                    DropdownMenuItem(value: m, child: Text('$m')),
                ],
                onChanged: (v) => setDialogState(() => month = v ?? month),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.perpetualCalendarSheet10),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, DateTime(year, month, 1)),
            child: Text(context.l10n.perpetualCalendarSheet11),
          ),
        ],
      ),
    ),
  );
}

/// 选中日期详情里的标签：放假/调休、节气、节日、考试。
List<({String text, Color color})> calendarDayTags(
  ChineseDayInfo info,
  ColorScheme scheme, {
  int examCount = 0,
}) {
  return [
    if (info.dayStatus == HolidayDayStatus.rest)
      (text: appL10n.perpetualCalendarSheet12(info.holidayName), color: CalendarDayCell.restColor),
    if (info.dayStatus == HolidayDayStatus.work)
      (text: appL10n.perpetualCalendarSheet13(info.holidayName), color: CalendarDayCell.workColor),
    if (info.solarTerm.isNotEmpty)
      (text: appL10n.perpetualCalendarSheet14(info.solarTerm), color: scheme.primary),
    for (final f in info.festivals) (text: f, color: scheme.tertiary),
    if (examCount > 0) (text: appL10n.perpetualCalendarSheet15(examCount), color: scheme.error),
  ];
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// 课表页"按日期查看"使用的万年历底部面板。
///
/// 可浏览 1901–2099 任意月份，显示农历、节气、节日、休/班与考试标记；
/// 仅本学期内的日期可以跳转到当天课表。
class PerpetualCalendarSheet extends StatefulWidget {
  const PerpetualCalendarSheet({
    super.key,
    required this.initialDate,
    required this.today,
    required this.semesterStart,
    required this.totalWeeks,
    this.exams = const [],
    this.hasClassOn,
  });

  final DateTime initialDate;
  final DateTime today;
  final DateTime semesterStart;
  final int totalWeeks;
  final List<ExamEntry> exams;
  final bool Function(DateTime date)? hasClassOn;

  static Future<DateTime?> show(
    BuildContext context, {
    required DateTime initialDate,
    required DateTime semesterStart,
    required int totalWeeks,
    DateTime? today,
    List<ExamEntry> exams = const [],
    bool Function(DateTime date)? hasClassOn,
  }) {
    final now = today ?? ScheduleTimeFormat.nowBeijing();
    return showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => PerpetualCalendarSheet(
        initialDate: initialDate,
        today: DateTime(now.year, now.month, now.day),
        semesterStart: semesterStart,
        totalWeeks: totalWeeks,
        exams: exams,
        hasClassOn: hasClassOn,
      ),
    );
  }

  @override
  State<PerpetualCalendarSheet> createState() => _PerpetualCalendarSheetState();
}

class _PerpetualCalendarSheetState extends State<PerpetualCalendarSheet> {
  late DateTime _selected;
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    final d = widget.initialDate;
    _selected = DateTime(d.year, d.month, d.day);
    _visibleMonth = DateTime(d.year, d.month, 1);
  }

  /// 本学期第几周；不在本学期返回 null。用 UTC 计算天数，避免夏令时误差。
  int? _semesterWeekOf(DateTime d) {
    final s = widget.semesterStart;
    final days = DateTime.utc(d.year, d.month, d.day)
        .difference(DateTime.utc(s.year, s.month, s.day))
        .inDays;
    if (days < 0 || days >= widget.totalWeeks * 7) return null;
    return days ~/ 7 + 1;
  }

  int _examCountOn(DateTime d) => widget.exams.where((e) {
        final dt = e.startDateTime;
        return dt != null && _sameDay(dt, d);
      }).length;

  void _shiftMonth(int delta) {
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + delta, 1);
    if (next.year < kPerpetualMinYear || next.year > kPerpetualMaxYear) return;
    setState(() => _visibleMonth = next);
  }

  void _select(DateTime d) {
    setState(() {
      _selected = d;
      _visibleMonth = DateTime(d.year, d.month, 1);
    });
  }

  Future<void> _pickYearMonth() async {
    final picked = await showYearMonthPickerDialog(context, _visibleMonth);
    if (picked == null || !mounted) return;
    setState(() => _visibleMonth = picked);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHeader(context),
          const SizedBox(height: 4),
          _buildWeekdayRow(scheme),
          const SizedBox(height: 4),
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragEnd: (details) {
              final v = details.primaryVelocity ?? 0;
              if (v < -_monthSwipeVelocity) {
                _shiftMonth(1);
              } else if (v > _monthSwipeVelocity) {
                _shiftMonth(-1);
              }
            },
            child: _buildGrid(),
          ),
          const SizedBox(height: 12),
          _buildDetail(context, scheme),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: context.l10n.perpetualCalendarSheet16,
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: () => _shiftMonth(-1),
        ),
        Expanded(
          child: Center(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: _pickYearMonth,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n.perpetualCalendarSheet17(_visibleMonth.year, _visibleMonth.month),
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const Icon(Icons.arrow_drop_down_rounded),
                  ],
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: context.l10n.perpetualCalendarSheet18,
          icon: const Icon(Icons.chevron_right_rounded),
          onPressed: () => _shiftMonth(1),
        ),
      ],
    );
  }

  Widget _buildWeekdayRow(ColorScheme scheme) {
    return Row(
      children: [
        for (final w in [
          for (var d = 1; d <= 7; d++) context.l10n.weekdayChip(d),
        ])
          Expanded(
            child: Center(
              child: Text(
                w,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildGrid() {
    final y = _visibleMonth.year;
    final m = _visibleMonth.month;
    final offsetDays = DateTime(y, m, 1).weekday - DateTime.monday;
    final daysInMonth = DateTime(y, m + 1, 0).day;
    final rowCount = ((offsetDays + daysInMonth) / 7).ceil();
    return Column(
      children: [
        for (var r = 0; r < rowCount; r++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: _buildCell(
                      DateTime(y, m, 1 - offsetDays + r * 7 + c),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildCell(DateTime d) {
    final inSemester = _semesterWeekOf(d) != null;
    return CalendarDayCell(
      date: d,
      info: ChineseCalendarService.dayInfo(d),
      inMonth: d.month == _visibleMonth.month,
      isToday: _sameDay(d, widget.today),
      isSelected: _sameDay(d, _selected),
      hasExam: _examCountOn(d) > 0,
      hasClass: inSemester && (widget.hasClassOn?.call(d) ?? false),
      onTap: () => _select(d),
    );
  }

  Widget _buildDetail(BuildContext context, ColorScheme scheme) {
    final week = _semesterWeekOf(_selected);
    final info = ChineseCalendarService.dayInfo(_selected);
    final tags = calendarDayTags(
      info,
      scheme,
      examCount: _examCountOn(_selected),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          week != null
              ? context.l10n.perpetualDayInSemester(
                  DateFormat('yyyy-MM-dd').format(_selected),
                  context.l10n.weekdayShort(_selected.weekday),
                  week,
                )
              : context.l10n.perpetualDayOutside(
                  DateFormat('yyyy-MM-dd').format(_selected),
                  context.l10n.weekdayShort(_selected.weekday),
                ),
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          context.l10n.perpetualCalendarSheet20(info.fullLunarText),
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
        if (tags.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [for (final tag in tags) CalendarTagChip(tag: tag)],
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            TextButton.icon(
              icon: const Icon(Icons.today_rounded, size: 18),
              label: Text(context.l10n.perpetualCalendarSheet21),
              onPressed: () => _select(widget.today),
            ),
            const Spacer(),
            FilledButton(
              onPressed: week == null
                  ? null
                  : () => Navigator.pop(context, _selected),
              child: Text(context.l10n.perpetualCalendarSheet22),
            ),
          ],
        ),
      ],
    );
  }
}

/// 详情区的小标签。
class CalendarTagChip extends StatelessWidget {
  const CalendarTagChip({super.key, required this.tag});

  final ({String text, Color color}) tag;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: tag.color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        tag.text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: tag.color,
        ),
      ),
    );
  }
}
