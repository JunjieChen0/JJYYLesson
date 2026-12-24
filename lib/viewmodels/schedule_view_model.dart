import 'package:flutter/foundation.dart';

import '../l10n/l10n.dart';

import '../data/schedule_time_format.dart';
import '../models/course_adjustment.dart';
import '../models/course_block_data.dart';
import '../models/course_category_catalog.dart';
import '../models/schedule_result.dart';
import '../repositories/schedule_repository.dart';
import '../services/njust_jwc_service.dart';
import '../services/schedule_xls_parser.dart';

enum ScheduleViewMode {
  day,
  week,
  semester;

  String get label => switch (this) {
        ScheduleViewMode.day => appL10n.scheduleModeDay,
        ScheduleViewMode.week => appL10n.scheduleModeWeek,
        ScheduleViewMode.semester => appL10n.scheduleModeSemester,
      };
}

class ScheduleViewModel extends ChangeNotifier {
  ScheduleViewModel({
    required this._repository,
    this._catalog = CourseCategoryCatalog.empty,
  });

  final ScheduleRepository _repository;
  CourseCategoryCatalog _catalog;

  ScheduleResult _schedule = const ScheduleResult(semester: '', courses: []);
  List<CourseBlockData> _customCourses = [];
  List<CourseAdjustment> _adjustments = [];
  int _selectedWeek = 1;
  ScheduleViewMode _viewMode = ScheduleViewMode.week;
  int _selectedWeekday = ScheduleTimeFormat.todayBeijing().weekday.clamp(1, 7);

  /// True while demo data is shown: edits stay in memory and never reach disk.
  bool _inMemoryOnly = false;

  Future<void> _persist(Future<void> Function() write) async {
    if (_inMemoryOnly) return;
    await write();
  }

  ScheduleResult get schedule => _schedule;
  List<CourseBlockData> get customCourses => List.unmodifiable(_customCourses);
  List<CourseAdjustment> get adjustments => List.unmodifiable(_adjustments);
  int get selectedWeek => _selectedWeek;
  ScheduleViewMode get viewMode => _viewMode;
  bool get isDayView => _viewMode == ScheduleViewMode.day;
  bool get isWeekView => _viewMode == ScheduleViewMode.week;
  bool get isSemesterView => _viewMode == ScheduleViewMode.semester;
  int get selectedWeekday => _selectedWeekday;
  CourseCategoryCatalog get catalog => _catalog;

  List<CourseBlockData> get allBaseCourses => [
        ..._schedule.courses,
        ..._customCourses,
      ];

  void updateCatalog(CourseCategoryCatalog catalog) {
    _catalog = catalog;
    notifyListeners();
  }

  Future<void> initialize({
    DateTime? overrideStart,
    int totalWeeks = 20,
    DateTime? now,
    bool preserveSelection = false,
  }) async {
    _inMemoryOnly = false;
    final saved = await _repository.loadSchedule();
    _customCourses = await _repository.loadCustomCourses();
    _adjustments = await _repository.loadAdjustments();

    _schedule = saved ?? const ScheduleResult(semester: '', courses: []);

    if (preserveSelection) {
      // Keep the week/day the user is looking at (e.g. after a background reload).
      _selectedWeek = _selectedWeek.clamp(1, totalWeeks);
      notifyListeners();
      return;
    }

    final today = now ?? ScheduleTimeFormat.nowBeijing();
    _selectedWeek = _schedule
        .currentWeekForDate(
          today,
          overrideStart: overrideStart,
          maxWeeks: totalWeeks,
        )
        .clamp(1, totalWeeks);
    _selectedWeekday = today.weekday.clamp(1, 7);
    notifyListeners();
  }

  void selectWeek(int week, {int totalWeeks = 20}) {
    final clamped = week.clamp(1, totalWeeks);
    if (_selectedWeek == clamped) return;
    _selectedWeek = clamped;
    notifyListeners();
  }

  void setViewMode(ScheduleViewMode mode) {
    if (_viewMode == mode) return;
    _viewMode = mode;
    notifyListeners();
  }

  void cycleViewMode() {
    final modes = ScheduleViewMode.values;
    setViewMode(modes[(_viewMode.index + 1) % modes.length]);
  }

  void toggleDayView([bool? value]) {
    final next = value == null
        ? (_viewMode == ScheduleViewMode.day
            ? ScheduleViewMode.week
            : ScheduleViewMode.day)
        : (value ? ScheduleViewMode.day : ScheduleViewMode.week);
    setViewMode(next);
  }

  void selectWeekday(int weekday) {
    _selectedWeekday = weekday.clamp(1, 7);
    notifyListeners();
  }

  void jumpToToday({
    DateTime? overrideStart,
    int totalWeeks = 20,
    DateTime? now,
  }) {
    final today = now ?? ScheduleTimeFormat.nowBeijing();
    final mapped = _schedule.weekAndDayForDate(
      today,
      overrideStart: overrideStart,
      maxWeeks: totalWeeks,
    );
    _selectedWeek = mapped.week;
    _selectedWeekday = mapped.weekday;
    notifyListeners();
  }

  /// Moves on to [today] after midnight if [previousToday] (or its week, in
  /// the week view) was on screen; any other selection is left alone.
  void followDayChange({
    required DateTime previousToday,
    required DateTime today,
    DateTime? overrideStart,
    int totalWeeks = 20,
  }) {
    final previous = _schedule.weekAndDayForDate(
      previousToday,
      overrideStart: overrideStart,
      maxWeeks: totalWeeks,
    );
    if (_selectedWeek != previous.week) return;
    if (isDayView && _selectedWeekday != previous.weekday) return;
    jumpToToday(
      overrideStart: overrideStart,
      totalWeeks: totalWeeks,
      now: today,
    );
  }

  void selectDate(
    DateTime date, {
    DateTime? overrideStart,
    int totalWeeks = 20,
  }) {
    final mapped = _schedule.weekAndDayForDate(
      date,
      overrideStart: overrideStart,
      maxWeeks: totalWeeks,
    );
    _selectedWeek = mapped.week;
    _selectedWeekday = mapped.weekday;
    notifyListeners();
  }

  void stepDay(int delta, {int totalWeeks = 20}) {
    final currentIdx = (_selectedWeek - 1) * 7 + (_selectedWeekday - 1);
    final nextIdx = (currentIdx + delta).clamp(0, totalWeeks * 7 - 1);
    _selectedWeek = (nextIdx ~/ 7) + 1;
    _selectedWeekday = (nextIdx % 7) + 1;
    notifyListeners();
  }

  List<CourseBlockData> coursesForWeek(
    int week, {
    bool includeInactive = false,
  }) {
    return CourseAdjustmentResolver.resolveForWeek(
      baseCourses: allBaseCourses,
      adjustments: _adjustments,
      week: week,
      includeInactive: includeInactive,
    );
  }

  Future<void> setSchedule(
    ScheduleResult result, {
    DateTime? overrideStart,
    int totalWeeks = 20,
    DateTime? now,
  }) async {
    final today = now ?? ScheduleTimeFormat.nowBeijing();
    _schedule = result;
    _selectedWeek = result
        .currentWeekForDate(
          today,
          overrideStart: overrideStart,
          maxWeeks: totalWeeks,
        )
        .clamp(1, totalWeeks);
    _selectedWeekday = today.weekday.clamp(1, 7);
    await _persist(() => _repository.saveSchedule(result));
    notifyListeners();
  }

  Future<void> clearAll() async {
    _schedule = const ScheduleResult(semester: '', courses: []);
    _customCourses = [];
    _adjustments = [];
    _selectedWeek = 1;
    await _persist(() => _repository.saveSchedule(_schedule));
    await _persist(() => _repository.saveCustomCourses(const []));
    await _persist(() => _repository.saveAdjustments(const []));
    notifyListeners();
  }

  Future<ScheduleResult> importFromXlsBytes(
    Uint8List bytes, {
    String fileName = 'schedule.xls',
    DateTime? overrideStart,
    int totalWeeks = 20,
    DateTime? now,
  }) async {
    final parsed = ScheduleXlsParser.parseBytes(
      bytes,
      catalog: _catalog,
      fileName: fileName,
    );
    await setSchedule(
      parsed,
      overrideStart: overrideStart,
      totalWeeks: totalWeeks,
      now: now,
    );
    return parsed;
  }

  Future<ScheduleResult> importFromHtml(
    String html, {
    DateTime? overrideStart,
    int totalWeeks = 20,
    DateTime? now,
  }) async {
    final parsed = NjustJwcService.parseScheduleHtml(
      html,
      catalog: _catalog,
      source: 'html-import',
    );
    if (parsed.courses.isEmpty) {
      throw FormatException(appL10n.vmSched0);
    }
    await setSchedule(
      parsed,
      overrideStart: overrideStart,
      totalWeeks: totalWeeks,
      now: now,
    );
    return parsed;
  }

  Future<void> addCustomCourse(CourseBlockData course) async {
    final withCat = course.category == null && course.courseCode.isNotEmpty
        ? course.copyWith(
            category: _catalog.resolveCategory(courseCode: course.courseCode),
            isCustom: true,
          )
        : course.copyWith(isCustom: true);
    _customCourses = [..._customCourses, withCat];
    await _persist(() => _repository.saveCustomCourses(_customCourses));
    notifyListeners();
  }

  Future<void> updateCustomCourse(CourseBlockData course) async {
    _customCourses = [
      for (final c in _customCourses)
        if (c.id == course.id) course.copyWith(isCustom: true) else c,
    ];
    await _persist(() => _repository.saveCustomCourses(_customCourses));
    notifyListeners();
  }

  Future<void> deleteCustomCourse(String id) async {
    _customCourses = _customCourses.where((c) => c.id != id).toList();
    await _persist(() => _repository.saveCustomCourses(_customCourses));
    notifyListeners();
  }

  Future<void> addAdjustment(CourseAdjustment adj) async {
    _adjustments = [..._adjustments, adj];
    await _persist(() => _repository.saveAdjustments(_adjustments));
    notifyListeners();
  }

  Future<void> removeAdjustment(String id) async {
    _adjustments = _adjustments.where((a) => a.id != id).toList();
    await _persist(() => _repository.saveAdjustments(_adjustments));
    notifyListeners();
  }

  Future<void> replaceAll({
    ScheduleResult? schedule,
    required List<CourseBlockData> customCourses,
    required List<CourseAdjustment> adjustments,
    DateTime? overrideStart,
    int? totalWeeks,
    DateTime? now,
    bool recalculateWeek = false,
  }) async {
    if (schedule != null) {
      _schedule = schedule;
      await _persist(() => _repository.saveSchedule(schedule));
    }
    _customCourses = List.of(customCourses);
    _adjustments = List.of(adjustments);
    await _persist(() => _repository.saveCustomCourses(_customCourses));
    await _persist(() => _repository.saveAdjustments(_adjustments));
    if (recalculateWeek || totalWeeks != null) {
      final effectiveTotalWeeks = (totalWeeks ?? 20).clamp(1, 30);
      final today = now ?? ScheduleTimeFormat.nowBeijing();
      _selectedWeek = _schedule
          .currentWeekForDate(
            today,
            overrideStart: overrideStart,
            maxWeeks: effectiveTotalWeeks,
          )
          .clamp(1, effectiveTotalWeeks);
      _selectedWeekday = today.weekday.clamp(1, 7);
    }
    notifyListeners();
  }

  /// Populates temporary sample courses in memory without touching disk storage.
  void setDemoScheduleInMemory(ScheduleResult schedule) {
    _inMemoryOnly = true;
    _schedule = schedule;
    _customCourses = [];
    _adjustments = [];
    final today = ScheduleTimeFormat.nowBeijing();
    _selectedWeek = _schedule
        .currentWeekForDate(today, maxWeeks: 20)
        .clamp(1, 20);
    _selectedWeekday = today.weekday.clamp(1, 7);
    notifyListeners();
  }
}
