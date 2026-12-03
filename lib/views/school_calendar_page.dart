import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/app_scope.dart';
import '../data/schedule_time_format.dart';
import '../models/course_block_data.dart';
import '../models/exam_entry.dart';
import '../models/teaching_calendar.dart';
import '../services/chinese_calendar_service.dart';
import '../services/njust_jwc_service.dart';
import '../services/njust_session.dart';
import '../widgets/calendar_day_cell.dart';
import '../widgets/liquid_glass.dart';
import 'login_page.dart';

class SchoolCalendarPage extends StatefulWidget {
  const SchoolCalendarPage({super.key});

  @override
  State<SchoolCalendarPage> createState() => _SchoolCalendarPageState();
}

class _SchoolCalendarPageState extends State<SchoolCalendarPage> {
  static const String _cacheKey = 'cached_teaching_calendar_v1';

  int _modeIndex = 0; // 0 = 月历视图, 1 = 学期周历
  late DateTime _visibleMonth;
  late DateTime _selectedDate;
  TeachingCalendarData? _syncedCalendar;
  bool _syncing = false;
  bool _initialized = false;

  static const List<String> _weekdays = ['一', '二', '三', '四', '五', '六', '日'];

  @override
  void initState() {
    super.initState();
    final now = ScheduleTimeFormat.nowBeijing();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _visibleMonth = DateTime(now.year, now.month, 1);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadCachedAndMaybeSync();
    });
  }

  Future<void> _loadCachedAndMaybeSync() async {
    TeachingCalendarData? cached;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw != null && raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          cached = TeachingCalendarData.fromJson(decoded);
        }
      }
    } catch (_) {}

    if (mounted && cached != null) {
      setState(() => _syncedCalendar = cached);
    }

    if (!mounted) return;
    final controller = AppScope.of(context);
    final isStale =
        cached == null ||
        DateTime.now().difference(cached.fetchedAt).inDays >= 7;
    if (isStale && controller.loginViewModel.hasSessionCookies) {
      await _syncFromJwc(silent: true);
    }
  }

  Future<void> _saveCalendarCache(TeachingCalendarData cal) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(cal.toJson()));
    } catch (_) {}
  }

  Future<void> _syncFromJwc({String? semester, bool silent = false}) async {
    final controller = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!controller.loginViewModel.hasSessionCookies) {
      if (!silent) _promptLogin(messenger);
      return;
    }

    setState(() => _syncing = true);
    try {
      final jwc = NjustJwcService(controller.session);
      final cal = await jwc.fetchTeachingCalendar(semester: semester);
      await _saveCalendarCache(cal);
      if (!mounted) return;
      setState(() {
        _syncedCalendar = cal;
        _syncing = false;
      });
      final start = cal.firstWeekMonday;
      if (start != null) {
        final s = controller.settingsViewModel.settings;
        final currentStart = controller.scheduleViewModel.schedule
            .effectiveSemesterStart(overrideStart: s.semesterStartDate);
        final diffDays = start.difference(currentStart).inDays.abs();
        if (diffDays > 0 && s.semesterStartDate == null) {
          await controller.settingsViewModel.update(
            s.copyWith(semesterStartDate: start),
          );
          if (!mounted) return;
        }
        if (!silent) {
          messenger.hideCurrentSnackBar();
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                '已同步 ${cal.semester.isNotEmpty ? cal.semester : '当前学期'} 校历（开学周一 ${DateFormat('yyyy-MM-dd').format(start)}）',
              ),
              action: diffDays > 0 && s.semesterStartDate != null
                  ? SnackBarAction(
                      label: '应用开学日期',
                      onPressed: () {
                        controller.settingsViewModel.update(
                          s.copyWith(semesterStartDate: start),
                        );
                      },
                    )
                  : null,
            ),
          );
        }
      } else if (!silent) {
        messenger.showSnackBar(
          SnackBar(content: Text('已刷新教学周历（${cal.weeks.length} 周）')),
        );
      }
    } on IdsLoginException catch (e) {
      if (!mounted) return;
      setState(() => _syncing = false);
      if (!silent) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: Text(e.message),
            action: SnackBarAction(label: '去登录', onPressed: _openLogin),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _syncing = false);
      if (!silent) {
        messenger.showSnackBar(SnackBar(content: Text('校历同步失败: $e')));
      }
    }
  }

  void _promptLogin(ScaffoldMessengerState messenger) {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('请先登录统一身份认证后同步教务校历'),
        action: SnackBarAction(label: '去登录', onPressed: _openLogin),
      ),
    );
  }

  Future<void> _openLogin() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const LoginPage()),
    );
    if (mounted && AppScope.of(context).loginViewModel.hasSessionCookies) {
      await _syncFromJwc();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final scheduleVm = controller.scheduleViewModel;
    final settingsVm = controller.settingsViewModel;
    final examsVm = controller.examsViewModel;

    return ListenableBuilder(
      listenable: Listenable.merge([scheduleVm, settingsVm, examsVm]),
      builder: (context, _) {
        final s = settingsVm.settings;
        final liquidGlass = s.liquidGlass;
        final scheme = Theme.of(context).colorScheme;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final totalWeeks = s.totalWeeks;
        final effectiveStart =
            _syncedCalendar?.firstWeekMonday ??
            scheduleVm.schedule.effectiveSemesterStart(
              overrideStart: s.semesterStartDate,
            );

        final now = ScheduleTimeFormat.nowBeijing();
        final today = DateTime(now.year, now.month, now.day);
        final currentWeek = scheduleVm.schedule
            .currentWeekForDate(
              today,
              overrideStart: effectiveStart,
              maxWeeks: totalWeeks,
            )
            .clamp(1, totalWeeks);
        final semesterLabel = (_syncedCalendar?.semester.isNotEmpty ?? false)
            ? _syncedCalendar!.semester
            : (scheduleVm.schedule.semester.isNotEmpty
                  ? scheduleVm.schedule.semester
                  : '当前学期');

        final dateFmt = DateFormat('yyyy-MM-dd');
        final shortFmt = DateFormat('M/d');

        return Stack(
          fit: StackFit.expand,
          children: [
            if (liquidGlass) const LiquidGlassBackdrop(),
            Scaffold(
              backgroundColor: liquidGlass ? Colors.transparent : null,
              appBar: AppBar(
                flexibleSpace: liquidGlass
                    ? const LiquidGlassAppBarBackground()
                    : null,
                title: const Text('校历查询'),
                actions: [
                  IconButton(
                    tooltip: '回到今天',
                    icon: const Icon(Icons.today_rounded),
                    onPressed: () {
                      setState(() {
                        _selectedDate = today;
                        _visibleMonth = DateTime(today.year, today.month, 1);
                      });
                    },
                  ),
                  IconButton(
                    tooltip: '同步教务校历',
                    icon: _syncing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sync_rounded),
                    onPressed: _syncing ? null : () => _syncFromJwc(),
                  ),
                ],
              ),
              body: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  LiquidGlassCard(
                    enabled: liquidGlass,
                    borderRadius: 20,
                    tintColor: scheme.primaryContainer.withValues(
                      alpha: isDark ? 0.42 : 0.48,
                    ),
                    accentColor: scheme.primary,
                    cardColor: scheme.primaryContainer,
                    cardShape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '$semesterLabel · 第 $currentWeek 周',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: scheme.onPrimaryContainer,
                                      ),
                                ),
                              ),
                              if (_syncedCalendar != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.primary,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '已同步教务',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.onPrimary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '今天 ${dateFmt.format(today)} 周${_weekdays[today.weekday - 1]} · 开学第一周周一 ${dateFmt.format(effectiveStart)}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: scheme.onPrimaryContainer.withValues(
                                    alpha: 0.85,
                                  ),
                                ),
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: (currentWeek / totalWeeks).clamp(0.0, 1.0),
                              minHeight: 7,
                              backgroundColor: scheme.surface.withValues(
                                alpha: 0.45,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '学期进度 $currentWeek / $totalWeeks 周',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: scheme.onPrimaryContainer.withValues(
                                    alpha: 0.8,
                                  ),
                                ),
                              ),
                              Text(
                                '还剩 ${(totalWeeks - currentWeek).clamp(0, totalWeeks)} 周',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.onPrimaryContainer,
                                ),
                              ),
                            ],
                          ),
                          if (_syncedCalendar != null &&
                              _syncedCalendar!.availableSemesters.length >
                                  1) ...[
                            const SizedBox(height: 10),
                            DropdownButtonFormField<String>(
                              initialValue: _syncedCalendar!.semester.isNotEmpty
                                  ? _syncedCalendar!.semester
                                  : null,
                              decoration: const InputDecoration(
                                isDense: true,
                                labelText: '切换教务校历学期',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              items: [
                                for (final sem
                                    in _syncedCalendar!.availableSemesters)
                                  DropdownMenuItem<String>(
                                    value: sem,
                                    child: Text(sem),
                                  ),
                              ],
                              onChanged: (sem) {
                                if (sem != null && !_syncing) {
                                  _syncFromJwc(semester: sem);
                                }
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment<int>(
                        value: 0,
                        icon: Icon(Icons.calendar_view_month_outlined),
                        label: Text('月历视图'),
                      ),
                      ButtonSegment<int>(
                        value: 1,
                        icon: Icon(Icons.view_list_outlined),
                        label: Text('学期周历'),
                      ),
                    ],
                    selected: {_modeIndex},
                    onSelectionChanged: (sel) =>
                        setState(() => _modeIndex = sel.first),
                  ),
                  const SizedBox(height: 12),
                  if (_modeIndex == 0)
                    ..._buildMonthSection(
                      context,
                      effectiveStart: effectiveStart,
                      totalWeeks: totalWeeks,
                      today: today,
                      exams: examsVm.allExams,
                      liquidGlass: liquidGlass,
                      scheme: scheme,
                      dateFmt: dateFmt,
                    )
                  else
                    ..._buildWeekListSection(
                      context,
                      effectiveStart: effectiveStart,
                      totalWeeks: totalWeeks,
                      currentWeek: currentWeek,
                      exams: examsVm.allExams,
                      liquidGlass: liquidGlass,
                      scheme: scheme,
                      shortFmt: shortFmt,
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  static const double _monthSwipeVelocity = 250;
  static const int _minPickerYear = 1901;
  static const int _maxPickerYear = 2099;

  void _shiftMonth(int delta) {
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + delta, 1);
    if (next.year < _minPickerYear || next.year > _maxPickerYear) return;
    setState(() => _visibleMonth = next);
  }

  void _selectDate(DateTime d) {
    setState(() {
      _selectedDate = d;
      _visibleMonth = DateTime(d.year, d.month, 1);
    });
  }

  Future<void> _pickYearMonth() async {
    var year = _visibleMonth.year.clamp(_minPickerYear, _maxPickerYear);
    var month = _visibleMonth.month;
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('跳转到年月'),
          content: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: year,
                  menuMaxHeight: 320,
                  decoration: const InputDecoration(labelText: '年'),
                  items: [
                    for (var y = _minPickerYear; y <= _maxPickerYear; y++)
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
                  decoration: const InputDecoration(labelText: '月'),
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
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, DateTime(year, month, 1)),
              child: const Text('跳转'),
            ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _visibleMonth = picked);
  }

  List<Widget> _buildMonthSection(
    BuildContext context, {
    required DateTime effectiveStart,
    required int totalWeeks,
    required DateTime today,
    required List<ExamEntry> exams,
    required bool liquidGlass,
    required ColorScheme scheme,
    required DateFormat dateFmt,
  }) {
    final scheduleVm = AppScope.of(context).scheduleViewModel;
    final firstDayOfMonth = DateTime(
      _visibleMonth.year,
      _visibleMonth.month,
      1,
    );
    final offsetDays = firstDayOfMonth.weekday - DateTime.monday;
    // 用日历加减而非 Duration，避免历史夏令时（如 1986–1991）导致错位一天
    final gridStart = DateTime(
      _visibleMonth.year,
      _visibleMonth.month,
      1 - offsetDays,
    );

    final lastDayOfMonth = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + 1,
      0,
    );
    final trailingDays = DateTime.sunday - lastDayOfMonth.weekday;
    final rowCount = ((offsetDays + lastDayOfMonth.day + trailingDays) / 7)
        .ceil();

    final selectedMapped = scheduleVm.schedule.weekAndDayForDate(
      _selectedDate,
      overrideStart: effectiveStart,
      maxWeeks: totalWeeks,
    );
    final isInSemester =
        !_selectedDate.isBefore(effectiveStart) &&
        _selectedDate.isBefore(
          effectiveStart.add(Duration(days: totalWeeks * 7)),
        );
    final dayCourses = isInSemester
        ? scheduleVm
              .coursesForWeek(selectedMapped.week)
              .where((c) => c.weekday == selectedMapped.weekday)
              .toList()
        : const <CourseBlockData>[];
    final dayExams = exams
        .where(
          (e) =>
              e.startDateTime != null &&
              e.startDateTime!.year == _selectedDate.year &&
              e.startDateTime!.month == _selectedDate.month &&
              e.startDateTime!.day == _selectedDate.day,
        )
        .toList();

    final weekNote = !isInSemester
        ? ''
        : _syncedCalendar?.weeks
                  .where((w) => w.weekNumber == selectedMapped.week)
                  .map((w) => w.remark)
                  .firstWhere((r) => r.isNotEmpty, orElse: () => '') ??
              '';

    final selectedInfo = ChineseCalendarService.dayInfo(_selectedDate);
    final selectedTags = <({String text, Color color})>[
      if (selectedInfo.dayStatus == HolidayDayStatus.rest)
        (
          text: '${selectedInfo.holidayName} 放假',
          color: CalendarDayCell.restColor,
        ),
      if (selectedInfo.dayStatus == HolidayDayStatus.work)
        (
          text: '${selectedInfo.holidayName} 调休上班',
          color: CalendarDayCell.workColor,
        ),
      if (selectedInfo.solarTerm.isNotEmpty)
        (text: '节气 · ${selectedInfo.solarTerm}', color: scheme.primary),
      for (final f in selectedInfo.festivals) (text: f, color: scheme.tertiary),
      if (dayExams.isNotEmpty)
        (text: '${dayExams.length} 场考试', color: scheme.error),
    ];

    return [
      LiquidGlassCard(
        enabled: liquidGlass,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
        // 左右滑动切换月份（万年历）
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragEnd: (details) {
            final v = details.primaryVelocity ?? 0;
            if (v < -_monthSwipeVelocity) {
              _shiftMonth(1);
            } else if (v > _monthSwipeVelocity) {
              _shiftMonth(-1);
            }
          },
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: '上个月',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () => _shiftMonth(-1),
                  ),
                  Expanded(
                    child: Center(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: _pickYearMonth,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${_visibleMonth.year}年 ${_visibleMonth.month}月',
                                style: Theme.of(context).textTheme.titleMedium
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
                    tooltip: '下个月',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: () => _shiftMonth(1),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  SizedBox(
                    width: 30,
                    child: Center(
                      child: Text(
                        '周',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  for (final w in _weekdays)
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
              ),
              const SizedBox(height: 6),
              for (var r = 0; r < rowCount; r++)
                Builder(
                  builder: (context) {
                    final monday = DateTime(
                      gridStart.year,
                      gridStart.month,
                      gridStart.day + r * 7,
                    );
                    final weekDiff = monday.difference(effectiveStart).inDays;
                    final weekNum = (weekDiff ~/ 7) + 1;
                    final validWeek = weekDiff >= 0 && weekNum <= totalWeeks;

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 30,
                            child: Center(
                              child: Text(
                                validWeek ? 'W$weekNum' : '-',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: validWeek
                                      ? scheme.primary
                                      : scheme.outline,
                                ),
                              ),
                            ),
                          ),
                          for (var c = 0; c < 7; c++)
                            Expanded(
                              child: Builder(
                                builder: (context) {
                                  final d = DateTime(
                                    monday.year,
                                    monday.month,
                                    monday.day + c,
                                  );
                                  final inMonth =
                                      d.month == _visibleMonth.month;
                                  final isToday = d == today;
                                  final isSelected = d == _selectedDate;
                                  final hasExam = exams.any((e) {
                                    final dt = e.startDateTime;
                                    return dt != null &&
                                        dt.year == d.year &&
                                        dt.month == d.month &&
                                        dt.day == d.day;
                                  });
                                  final hasClass =
                                      validWeek &&
                                      scheduleVm
                                          .coursesForWeek(weekNum)
                                          .any(
                                            (course) => course.weekday == c + 1,
                                          );

                                  return CalendarDayCell(
                                    date: d,
                                    info: ChineseCalendarService.dayInfo(d),
                                    inMonth: inMonth,
                                    isToday: isToday,
                                    isSelected: isSelected,
                                    hasExam: hasExam,
                                    hasClass: hasClass,
                                    onTap: () => _selectDate(d),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 12,
                runSpacing: 4,
                children: [
                  _CalendarLegendItem(dotColor: scheme.primary, label: '有课'),
                  _CalendarLegendItem(boxColor: scheme.error, label: '考试'),
                  const _CalendarLegendItem(
                    boxColor: CalendarDayCell.restColor,
                    label: '休',
                  ),
                  const _CalendarLegendItem(
                    boxColor: CalendarDayCell.workColor,
                    label: '班',
                  ),
                  _CalendarLegendItem(
                    boxColor: scheme.primaryContainer.withValues(alpha: 0.7),
                    label: '今天',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      LiquidGlassCard(
        enabled: liquidGlass,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${dateFmt.format(_selectedDate)} 周${_weekdays[_selectedDate.weekday - 1]}'
                    '${isInSemester ? ' · 第 ${selectedMapped.week} 周' : ' · 非本学期教学周'}',
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  '${dayCourses.length} 节课 · ${dayExams.length} 场考',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '农历 ${selectedInfo.fullLunarText}',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
            if (selectedTags.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final tag in selectedTags)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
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
                    ),
                ],
              ),
            ],
            if (weekNote.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                '校历备注：$weekNote',
                style: TextStyle(fontSize: 12, color: scheme.primary),
              ),
            ],
            const SizedBox(height: 8),
            if (dayExams.isEmpty && dayCourses.isEmpty)
              Text(
                '当日暂无课程或考试安排',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            for (final exam in dayExams)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '[考试] ${exam.courseName} · ${exam.clockRangeText} (${exam.roomAndSeatText})',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: scheme.error,
                  ),
                ),
              ),
            for (final c in dayCourses)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '· ${c.name} (${ScheduleTimeFormat.formatSectionSummary(c.startSection, c.endSection)}'
                  '${c.classroom.isNotEmpty ? ' @${c.classroom}' : ''})',
                  style: const TextStyle(fontSize: 13),
                ),
              ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildWeekListSection(
    BuildContext context, {
    required DateTime effectiveStart,
    required int totalWeeks,
    required int currentWeek,
    required List<ExamEntry> exams,
    required bool liquidGlass,
    required ColorScheme scheme,
    required DateFormat shortFmt,
  }) {
    final syncedMap = {
      for (final w in _syncedCalendar?.weeks ?? const <TeachingCalendarWeek>[])
        w.weekNumber: w,
    };
    final maxWeek = syncedMap.keys.isEmpty
        ? totalWeeks
        : syncedMap.keys.reduce((a, b) => a > b ? a : b);
    final count = maxWeek > totalWeeks ? maxWeek : totalWeeks;

    return [
      for (var w = 1; w <= count; w++)
        Builder(
          builder: (context) {
            final synced = syncedMap[w];
            final start =
                synced?.startDate ??
                DateTime(
                  effectiveStart.year,
                  effectiveStart.month,
                  effectiveStart.day + (w - 1) * 7,
                );
            final end =
                synced?.endDate ??
                DateTime(start.year, start.month, start.day + 6);
            final isCurrent = w == currentWeek;
            final examCount = exams.where((e) {
              final dt = e.startDateTime;
              if (dt == null) return false;
              final d = DateTime(dt.year, dt.month, dt.day);
              return !d.isBefore(start) && !d.isAfter(end);
            }).length;

            return LiquidGlassCard(
              enabled: liquidGlass,
              tintColor: isCurrent
                  ? scheme.primaryContainer.withValues(alpha: 0.50)
                  : null,
              accentColor: isCurrent ? scheme.primary : null,
              child: ListTile(
                leading: CircleAvatar(
                  radius: 18,
                  backgroundColor: isCurrent
                      ? scheme.primary
                      : scheme.surfaceContainerHighest,
                  foregroundColor: isCurrent
                      ? scheme.onPrimary
                      : scheme.onSurfaceVariant,
                  child: Text(
                    '$w',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Row(
                  children: [
                    Text(
                      '第 $w 周',
                      style: TextStyle(
                        fontWeight: isCurrent
                            ? FontWeight.bold
                            : FontWeight.w600,
                      ),
                    ),
                    if (isCurrent) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '本周',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: scheme.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                subtitle: Text(
                  '${shortFmt.format(start)} - ${shortFmt.format(end)}'
                  '${synced != null && synced.remark.isNotEmpty ? ' · ${synced.remark}' : ''}',
                ),
                trailing: examCount > 0
                    ? Chip(
                        label: Text(
                          '$examCount 场考试',
                          style: TextStyle(fontSize: 11, color: scheme.error),
                        ),
                      )
                    : null,
                onTap: () {
                  setState(() {
                    _selectedDate = start;
                    _visibleMonth = DateTime(start.year, start.month, 1);
                    _modeIndex = 0;
                  });
                },
              ),
            );
          },
        ),
    ];
  }
}

class _CalendarLegendItem extends StatelessWidget {
  const _CalendarLegendItem({
    required this.label,
    this.dotColor,
    this.boxColor,
  });

  final String label;
  final Color? dotColor;
  final Color? boxColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dotColor != null)
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          )
        else if (boxColor != null)
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: boxColor,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
