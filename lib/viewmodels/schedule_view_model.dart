import 'package:flutter/foundation.dart';

import '../models/course_adjustment.dart';
import '../models/course_block_data.dart';
import '../models/course_category_catalog.dart';
import '../models/schedule_result.dart';
import '../repositories/schedule_repository.dart';
import '../services/njust_jwc_service.dart';
import '../services/schedule_xls_parser.dart';

class ScheduleViewModel extends ChangeNotifier {
  ScheduleViewModel({
    required ScheduleRepository repository,
    CourseCategoryCatalog catalog = CourseCategoryCatalog.empty,
  })  : _repository = repository,
        _catalog = catalog;

  final ScheduleRepository _repository;
  CourseCategoryCatalog _catalog;

  ScheduleResult _schedule = const ScheduleResult(semester: '', courses: []);
  List<CourseBlockData> _customCourses = [];
  List<CourseAdjustment> _adjustments = [];
  int _selectedWeek = 1;
  bool _isDayView = false;
  int _selectedWeekday = DateTime.now().weekday.clamp(1, 7);

  ScheduleResult get schedule => _schedule;
  List<CourseBlockData> get customCourses => List.unmodifiable(_customCourses);
  List<CourseAdjustment> get adjustments => List.unmodifiable(_adjustments);
  int get selectedWeek => _selectedWeek;
  bool get isDayView => _isDayView;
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

  Future<void> initialize({DateTime? overrideStart, int totalWeeks = 20}) async {
    final saved = await _repository.loadSchedule();
    _customCourses = await _repository.loadCustomCourses();
    _adjustments = await _repository.loadAdjustments();

    _schedule = saved ?? const ScheduleResult(semester: '', courses: []);

    _selectedWeek = _schedule
        .currentWeekForDate(DateTime.now(), overrideStart: overrideStart)
        .clamp(1, totalWeeks);
    notifyListeners();
  }

  void selectWeek(int week, {int totalWeeks = 20}) {
    final clamped = week.clamp(1, totalWeeks);
    if (_selectedWeek == clamped) return;
    _selectedWeek = clamped;
    notifyListeners();
  }

  void toggleDayView([bool? value]) {
    _isDayView = value ?? !_isDayView;
    notifyListeners();
  }

  void selectWeekday(int weekday) {
    _selectedWeekday = weekday.clamp(1, 7);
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

  Future<void> setSchedule(ScheduleResult result) async {
    _schedule = result;
    _selectedWeek = result.currentWeekForDate(DateTime.now());
    await _repository.saveSchedule(result);
    notifyListeners();
  }

  Future<void> clearAll() async {
    _schedule = const ScheduleResult(semester: '', courses: []);
    _customCourses = [];
    _adjustments = [];
    _selectedWeek = 1;
    await _repository.saveSchedule(_schedule);
    await _repository.saveCustomCourses(const []);
    await _repository.saveAdjustments(const []);
    notifyListeners();
  }

  Future<ScheduleResult> importFromXlsBytes(
    Uint8List bytes, {
    String fileName = 'schedule.xls',
  }) async {
    final parsed = ScheduleXlsParser.parseBytes(
      bytes,
      catalog: _catalog,
      fileName: fileName,
    );
    await setSchedule(parsed);
    return parsed;
  }

  Future<ScheduleResult> importFromHtml(String html) async {
    final parsed = NjustJwcService.parseScheduleHtml(
      html,
      catalog: _catalog,
      source: 'html-import',
    );
    if (parsed.courses.isEmpty) {
      throw const FormatException('HTML 中未解析到课程数据');
    }
    await setSchedule(parsed);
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
    await _repository.saveCustomCourses(_customCourses);
    notifyListeners();
  }

  Future<void> updateCustomCourse(CourseBlockData course) async {
    _customCourses = [
      for (final c in _customCourses)
        if (c.id == course.id) course.copyWith(isCustom: true) else c,
    ];
    await _repository.saveCustomCourses(_customCourses);
    notifyListeners();
  }

  Future<void> deleteCustomCourse(String id) async {
    _customCourses = _customCourses.where((c) => c.id != id).toList();
    await _repository.saveCustomCourses(_customCourses);
    notifyListeners();
  }

  Future<void> addAdjustment(CourseAdjustment adj) async {
    _adjustments = [..._adjustments, adj];
    await _repository.saveAdjustments(_adjustments);
    notifyListeners();
  }

  Future<void> removeAdjustment(String id) async {
    _adjustments = _adjustments.where((a) => a.id != id).toList();
    await _repository.saveAdjustments(_adjustments);
    notifyListeners();
  }

  Future<void> replaceAll({
    ScheduleResult? schedule,
    required List<CourseBlockData> customCourses,
    required List<CourseAdjustment> adjustments,
  }) async {
    if (schedule != null) {
      _schedule = schedule;
      await _repository.saveSchedule(schedule);
    }
    _customCourses = List.of(customCourses);
    _adjustments = List.of(adjustments);
    await _repository.saveCustomCourses(_customCourses);
    await _repository.saveAdjustments(_adjustments);
    notifyListeners();
  }
}
