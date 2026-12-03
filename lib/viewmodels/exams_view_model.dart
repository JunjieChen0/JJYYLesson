import 'package:flutter/foundation.dart';

import '../models/exam_entry.dart';
import '../repositories/exams_repository.dart';
import '../services/njust_jwc_service.dart';

class ExamsViewModel extends ChangeNotifier {
  ExamsViewModel({required ExamsRepository repository})
      : _repository = repository;

  final ExamsRepository _repository;

  List<ExamEntry> _syncedExams = [];
  List<ExamEntry> _customExams = [];

  List<ExamEntry> get allExams {
    final list = [..._syncedExams, ..._customExams];
    list.sort((a, b) {
      final at = a.startDateTime;
      final bt = b.startDateTime;
      if (at == null && bt == null) return a.courseName.compareTo(b.courseName);
      if (at == null) return 1;
      if (bt == null) return -1;
      return at.compareTo(bt);
    });
    return list;
  }

  Future<void> initialize() async {
    _syncedExams = await _repository.loadSyncedExams();
    _customExams = await _repository.loadCustomExams();
    notifyListeners();
  }

  Future<void> setSyncedExams(List<ExamEntry> exams) async {
    _syncedExams = List.of(exams);
    await _repository.saveSyncedExams(_syncedExams);
    notifyListeners();
  }

  Future<void> clearAll() async {
    _syncedExams = [];
    _customExams = [];
    await _repository.saveSyncedExams(const []);
    await _repository.saveCustomExams(const []);
    notifyListeners();
  }

  Future<List<ExamEntry>> importFromHtml(String html) async {
    final parsed = NjustJwcService.parseExamsHtml(html);
    if (parsed.isEmpty) {
      throw const FormatException('HTML 中未解析到考试安排');
    }
    await setSyncedExams(parsed);
    return parsed;
  }

  Future<void> addCustomExam(ExamEntry exam) async {
    _customExams = [..._customExams, exam.copyWith(isCustom: true)];
    await _repository.saveCustomExams(_customExams);
    notifyListeners();
  }

  Future<void> updateCustomExam(ExamEntry exam) async {
    _customExams = [
      for (final e in _customExams)
        if (e.id == exam.id) exam.copyWith(isCustom: true) else e,
    ];
    await _repository.saveCustomExams(_customExams);
    notifyListeners();
  }

  Future<void> deleteExam(String id) async {
    _customExams = _customExams.where((e) => e.id != id).toList();
    _syncedExams = _syncedExams.where((e) => e.id != id).toList();
    await _repository.saveCustomExams(_customExams);
    await _repository.saveSyncedExams(_syncedExams);
    notifyListeners();
  }

  Future<void> replaceAll({
    required List<ExamEntry> synced,
    required List<ExamEntry> custom,
  }) async {
    _syncedExams = List.of(synced);
    _customExams = List.of(custom);
    await _repository.saveSyncedExams(_syncedExams);
    await _repository.saveCustomExams(_customExams);
    notifyListeners();
  }

  /// Populates temporary demo exams in memory without modifying disk storage.
  void setDemoExamsInMemory(List<ExamEntry> exams) {
    _syncedExams = List.of(exams);
    _customExams = [];
    notifyListeners();
  }
}
