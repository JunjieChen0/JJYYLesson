import 'package:flutter/foundation.dart';

import '../l10n/l10n.dart';

import '../models/cet_score_entry.dart';
import '../models/score_entry.dart';
import '../repositories/scores_repository.dart';
import '../services/njust_jwc_service.dart';

enum ScoreAttributeFilter {
  all,
  requiredCourse,
  electiveCourse,
  failed,
}

extension ScoreAttributeFilterX on ScoreAttributeFilter {
  String get label => switch (this) {
        ScoreAttributeFilter.all => appL10n.scoreFilterAll,
        ScoreAttributeFilter.requiredCourse => appL10n.scoreFilterRequired,
        ScoreAttributeFilter.electiveCourse => appL10n.scoreFilterElective,
        ScoreAttributeFilter.failed => appL10n.scoreFilterFailed,
      };
}

enum ScoreSortMode {
  defaultOrder,
  scoreDesc,
  scoreAsc,
  creditDesc,
}

extension ScoreSortModeX on ScoreSortMode {
  String get label => switch (this) {
        ScoreSortMode.defaultOrder => appL10n.scoreSortDefault,
        ScoreSortMode.scoreDesc => appL10n.scoreSortScoreDesc,
        ScoreSortMode.scoreAsc => appL10n.scoreSortScoreAsc,
        ScoreSortMode.creditDesc => appL10n.scoreSortCreditDesc,
      };

  String get shortLabel => switch (this) {
        ScoreSortMode.defaultOrder => appL10n.scoreSortDefaultShort,
        ScoreSortMode.scoreDesc => appL10n.scoreSortScoreDescShort,
        ScoreSortMode.scoreAsc => appL10n.scoreSortScoreAscShort,
        ScoreSortMode.creditDesc => appL10n.scoreSortCreditDescShort,
      };
}

class ScoresViewModel extends ChangeNotifier {
  ScoresViewModel({required this._repository});

  final ScoresRepository _repository;

  List<ScoreEntry> _scores = [];
  List<CetScoreEntry> _cetScores = [];
  /// Semester-filter value meaning "every semester" (UI label comes from l10n).
  static const String allSemesters = '全部';

  /// Internal grouping key for entries with no semester string (UI label comes from l10n).
  static const String otherSemester = '其他学期';

  String _selectedSemester = allSemesters;
  String _searchQuery = '';
  ScoreAttributeFilter _attributeFilter = ScoreAttributeFilter.all;
  ScoreSortMode _sortMode = ScoreSortMode.defaultOrder;

  /// True while demo data is shown: edits stay in memory and never reach disk.
  bool _inMemoryOnly = false;

  Future<void> _persist(Future<void> Function() write) async {
    if (_inMemoryOnly) return;
    await write();
  }
  /// Semesters start collapsed; these were opened by the user.
  final Set<String> _expandedSemesters = {};

  List<ScoreEntry> get baseScores => List.unmodifiable(_scores);
  List<CetScoreEntry> get cetScores => List.unmodifiable(_cetScores);
  CetScoreSummary get cetSummary => CetScoreSummary.compute(_cetScores);
  String get selectedSemester => _selectedSemester;
  String get searchQuery => _searchQuery;
  ScoreAttributeFilter get attributeFilter => _attributeFilter;
  ScoreSortMode get sortMode => _sortMode;

  bool get hasActiveSubFilter =>
      _searchQuery.trim().isNotEmpty ||
      _attributeFilter != ScoreAttributeFilter.all ||
      _sortMode != ScoreSortMode.defaultOrder;

  List<String> get semesters {
    final unique = <String>{};
    for (final s in _scores) {
      final sem = s.semester.trim();
      if (sem.isNotEmpty) unique.add(sem);
    }
    final sorted = unique.toList()..sort(_compareSemesterDesc);
    return [allSemesters, ...sorted];
  }

  static int _compareSemesterDesc(String a, String b) {
    if (a == b) return 0;
    if (a == otherSemester) return 1;
    if (b == otherSemester) return -1;
    return b.compareTo(a);
  }

  List<ScoreEntry> get semesterScopedScores {
    if (_selectedSemester == allSemesters) return _scores;
    return _scores
        .where((s) => s.semester.trim() == _selectedSemester)
        .toList();
  }

  int get failedCountInSelectedSemester =>
      semesterScopedScores.where((s) => s.isFailed).length;

  List<ScoreEntry> get filteredScores {
    final query = _searchQuery.trim().toLowerCase();
    final list = semesterScopedScores.where((entry) {
      if (!_matchesAttributeFilter(entry)) return false;
      if (query.isEmpty) return true;
      return entry.courseName.toLowerCase().contains(query) ||
          entry.courseCode.toLowerCase().contains(query) ||
          entry.semester.toLowerCase().contains(query) ||
          entry.courseAttribute.toLowerCase().contains(query) ||
          entry.courseNature.toLowerCase().contains(query) ||
          entry.scoreText.toLowerCase().contains(query);
    }).toList();

    if (_sortMode != ScoreSortMode.defaultOrder) {
      list.sort(_compareScores);
    }
    return list;
  }

  bool _matchesAttributeFilter(ScoreEntry entry) {
    switch (_attributeFilter) {
      case ScoreAttributeFilter.all:
        return true;
      case ScoreAttributeFilter.requiredCourse:
        return entry.courseAttribute.contains('必修') ||
            entry.courseNature.contains('必修');
      case ScoreAttributeFilter.electiveCourse:
        return entry.courseAttribute.contains('选修') ||
            entry.courseAttribute.contains('任选') ||
            entry.courseAttribute.contains('公选') ||
            entry.courseNature.contains('选修') ||
            entry.courseNature.contains('任选') ||
            entry.courseNature.contains('公选');
      case ScoreAttributeFilter.failed:
        return entry.isFailed;
    }
  }

  int _compareScores(ScoreEntry a, ScoreEntry b) {
    switch (_sortMode) {
      case ScoreSortMode.defaultOrder:
        return 0;
      case ScoreSortMode.scoreDesc:
        final sa = _sortMetric(a);
        final sb = _sortMetric(b);
        final cmp = sb.compareTo(sa);
        if (cmp != 0) return cmp;
        return b.credit.compareTo(a.credit);
      case ScoreSortMode.scoreAsc:
        final sa = _sortMetric(a);
        final sb = _sortMetric(b);
        final cmp = sa.compareTo(sb);
        if (cmp != 0) return cmp;
        return b.credit.compareTo(a.credit);
      case ScoreSortMode.creditDesc:
        final cmp = b.credit.compareTo(a.credit);
        if (cmp != 0) return cmp;
        return _sortMetric(b).compareTo(_sortMetric(a));
    }
  }

  double _sortMetric(ScoreEntry entry) {
    final numeric = entry.numericScore;
    if (numeric != null) return numeric;
    if (entry.effectiveGpa != null) return 60.0 + entry.effectiveGpa! * 10.0;
    if (GpaCalculator.isTwoLevelPass(entry.scoreText)) return 60.0;
    if (entry.isDeferred) return -0.5;
    return -1.0;
  }

  /// Filtered scores grouped by semester (sorted newest semester first).
  List<MapEntry<String, List<ScoreEntry>>> get groupedFilteredScores {
    final map = <String, List<ScoreEntry>>{};
    for (final entry in filteredScores) {
      final sem =
          entry.semester.trim().isEmpty ? otherSemester : entry.semester.trim();
      (map[sem] ??= []).add(entry);
    }
    final keys = map.keys.toList()..sort(_compareSemesterDesc);
    return [for (final k in keys) MapEntry(k, map[k]!)];
  }

  /// Search and filter results always show, or they would look empty.
  bool isSemesterCollapsed(String semester) =>
      _searchQuery.trim().isEmpty &&
      _attributeFilter == ScoreAttributeFilter.all &&
      !_expandedSemesters.contains(semester);

  void toggleSemesterCollapsed(String semester) {
    if (!_expandedSemesters.add(semester)) {
      _expandedSemesters.remove(semester);
    }
    notifyListeners();
  }

  GpaSummary summaryFor(Iterable<ScoreEntry> entries) =>
      GpaCalculator.compute(entries);

  GpaSummary get overallSummary => summaryFor(_scores);
  GpaSummary get filteredSummary => summaryFor(filteredScores);

  Future<void> initialize() async {
    _inMemoryOnly = false;
    _scores = await _repository.loadScores();
    _cetScores = await _repository.loadCetScores();
    await _repository.removeRetiredData();
    notifyListeners();
  }

  void selectSemester(String semester) {
    _selectedSemester = semester;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setAttributeFilter(ScoreAttributeFilter filter) {
    if (_attributeFilter == filter) return;
    _attributeFilter = filter;
    notifyListeners();
  }

  void setSortMode(ScoreSortMode mode) {
    if (_sortMode == mode) return;
    _sortMode = mode;
    notifyListeners();
  }

  void clearSubFilters() {
    _searchQuery = '';
    _attributeFilter = ScoreAttributeFilter.all;
    _sortMode = ScoreSortMode.defaultOrder;
    notifyListeners();
  }

  /// Replaces the synced transcript while keeping what the user set up:
  /// GPA ticks, the selected semester and expanded groups.
  Future<void> setScores(
    List<ScoreEntry> scores, {
    bool keepUserChoices = true,
  }) async {
    _scores = keepUserChoices
        ? ScoreEntry.carryOverInclusion(_scores, scores)
        : List.of(scores);
    if (!semesters.contains(_selectedSemester)) {
      _selectedSemester = allSemesters;
    }
    await _persist(() => _repository.saveScores(_scores));
    notifyListeners();
  }

  Future<void> setCetScores(List<CetScoreEntry> entries) async {
    _cetScores = List.of(entries);
    await _persist(() => _repository.saveCetScores(_cetScores));
    notifyListeners();
  }

  Future<void> replaceAll({
    required List<ScoreEntry> scores,
    required List<CetScoreEntry> cetScores,
  }) async {
    _scores = List.of(scores);
    _cetScores = List.of(cetScores);
    if (!semesters.contains(_selectedSemester)) {
      _selectedSemester = allSemesters;
    }
    _searchQuery = '';
    _attributeFilter = ScoreAttributeFilter.all;
    _sortMode = ScoreSortMode.defaultOrder;
    _expandedSemesters.clear();
    await _persist(() => _repository.saveScores(_scores));
    await _persist(() => _repository.saveCetScores(_cetScores));
    notifyListeners();
  }

  /// Populates temporary demo grades in memory without overwriting real transcripts.
  void setDemoScoresInMemory({
    required List<ScoreEntry> scores,
    required List<CetScoreEntry> cetScores,
  }) {
    _inMemoryOnly = true;
    _scores = List.of(scores);
    _cetScores = List.of(cetScores);
    _selectedSemester = allSemesters;
    _searchQuery = '';
    _expandedSemesters.clear();
    notifyListeners();
  }

  Future<void> clearAll() async {
    _scores = [];
    _cetScores = [];
    _selectedSemester = allSemesters;
    _searchQuery = '';
    _attributeFilter = ScoreAttributeFilter.all;
    _sortMode = ScoreSortMode.defaultOrder;
    _expandedSemesters.clear();
    await _persist(() => _repository.saveScores(const []));
    await _persist(() => _repository.saveCetScores(const []));
    notifyListeners();
  }

  Future<List<ScoreEntry>> importFromHtml(String html) async {
    final parsed = NjustJwcService.parseScoresHtml(html);
    if (parsed.isEmpty) {
      throw FormatException(appL10n.vmScores17);
    }
    await setScores(parsed);
    return parsed;
  }

  Future<List<CetScoreEntry>> importCetFromHtml(String html) async {
    final parsed = NjustJwcService.parseCetScoresHtml(html);
    if (parsed.isEmpty) {
      throw FormatException(appL10n.vmScores18);
    }
    await setCetScores(parsed);
    return parsed;
  }

  Future<void> toggleIncluded(String id) async {
    _scores = [
      for (final s in _scores)
        if (s.id == id) s.copyWith(included: !s.included) else s,
    ];
    notifyListeners();
    await _persist(() => _repository.saveScores(_scores));
  }
}
