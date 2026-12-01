import 'package:flutter/foundation.dart';

import '../models/score_entry.dart';
import '../repositories/scores_repository.dart';
import '../services/njust_jwc_service.dart';

class ScoresViewModel extends ChangeNotifier {
  ScoresViewModel({required ScoresRepository repository})
      : _repository = repository;

  final ScoresRepository _repository;

  List<ScoreEntry> _scores = [];
  List<ScoreEntry> _simulated = [];
  String _selectedSemester = '全部';
  bool _simulationMode = false;

  List<ScoreEntry> get baseScores => List.unmodifiable(_scores);
  List<ScoreEntry> get simulatedEntries => List.unmodifiable(_simulated);
  String get selectedSemester => _selectedSemester;
  bool get simulationMode => _simulationMode;

  List<ScoreEntry> get effectiveScores => [
        ..._scores,
        if (_simulationMode) ..._simulated,
      ];

  List<String> get semesters {
    final set = <String>{'全部'};
    for (final s in effectiveScores) {
      if (s.semester.trim().isNotEmpty) set.add(s.semester.trim());
    }
    return set.toList();
  }

  List<ScoreEntry> get filteredScores {
    if (_selectedSemester == '全部') return effectiveScores;
    return effectiveScores
        .where((s) => s.semester.trim() == _selectedSemester)
        .toList();
  }

  GpaSummary get overallSummary => GpaCalculator.compute(effectiveScores);
  GpaSummary get filteredSummary => GpaCalculator.compute(filteredScores);

  Future<void> initialize() async {
    _scores = await _repository.loadScores();
    _simulated = await _repository.loadSimulatedOverrides();
    notifyListeners();
  }

  void selectSemester(String semester) {
    _selectedSemester = semester;
    notifyListeners();
  }

  void toggleSimulationMode([bool? enabled]) {
    _simulationMode = enabled ?? !_simulationMode;
    notifyListeners();
  }

  Future<void> setScores(List<ScoreEntry> scores) async {
    _scores = List.of(scores);
    _selectedSemester = '全部';
    await _repository.saveScores(_scores);
    notifyListeners();
  }

  Future<void> clearAll() async {
    _scores = [];
    _simulated = [];
    _selectedSemester = '全部';
    _simulationMode = false;
    await _repository.saveScores(const []);
    await _repository.saveSimulatedOverrides(const []);
    notifyListeners();
  }

  Future<List<ScoreEntry>> importFromHtml(String html) async {
    final parsed = NjustJwcService.parseScoresHtml(html);
    if (parsed.isEmpty) {
      throw const FormatException('HTML 中未解析到成绩记录');
    }
    await setScores(parsed);
    return parsed;
  }

  Future<void> toggleIncluded(String id) async {
    _scores = [
      for (final s in _scores)
        if (s.id == id) s.copyWith(included: !s.included) else s,
    ];
    _simulated = [
      for (final s in _simulated)
        if (s.id == id) s.copyWith(included: !s.included) else s,
    ];
    await _repository.saveScores(_scores);
    await _repository.saveSimulatedOverrides(_simulated);
    notifyListeners();
  }

  Future<void> updateEntryScore(String id, String newScoreText) async {
    _scores = [
      for (final s in _scores)
        if (s.id == id)
          s.copyWith(scoreText: newScoreText, clearGpa: true)
        else
          s,
    ];
    _simulated = [
      for (final s in _simulated)
        if (s.id == id)
          s.copyWith(scoreText: newScoreText, clearGpa: true)
        else
          s,
    ];
    await _repository.saveScores(_scores);
    await _repository.saveSimulatedOverrides(_simulated);
    notifyListeners();
  }

  Future<void> addSimulatedScore(ScoreEntry entry) async {
    _simulationMode = true;
    _simulated = [..._simulated, entry.copyWith(isSimulated: true)];
    await _repository.saveSimulatedOverrides(_simulated);
    notifyListeners();
  }

  Future<void> deleteSimulatedScore(String id) async {
    _simulated = _simulated.where((s) => s.id != id).toList();
    await _repository.saveSimulatedOverrides(_simulated);
    notifyListeners();
  }

  Future<void> resetSimulations() async {
    _scores = [for (final s in _scores) s.copyWith(included: true)];
    _simulated = [];
    await _repository.saveScores(_scores);
    await _repository.saveSimulatedOverrides(_simulated);
    notifyListeners();
  }
}
