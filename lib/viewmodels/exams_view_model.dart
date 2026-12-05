import 'package:flutter/foundation.dart';

import '../models/exam_entry.dart';
import '../repositories/exams_repository.dart';
import '../services/njust_jwc_service.dart';
import '../l10n/l10n.dart';

class ExamsViewModel extends ChangeNotifier {
  ExamsViewModel({required ExamsRepository repository})
      : _repository = repository;

  final ExamsRepository _repository;

  List<ExamEntry> _syncedExams = [];
  List<ExamEntry> _customExams = [];

  /// True while demo data is shown: edits stay in memory and never reach disk.
  bool _inMemoryOnly = false;

  Future<void> _persist(Future<void> Function() write) async {
    if (_inMemoryOnly) return;
    await write();
  }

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
    _inMemoryOnly = false;
    _syncedExams = await _repository.loadSyncedExams();
    _customExams = await _repository.loadCustomExams();
    notifyListeners();
  }

  Future<void> setSyncedExams(List<ExamEntry> exams) async {
    _syncedExams = List.of(exams);
    await _persist(() => _repository.saveSyncedExams(_syncedExams));
    notifyListeners();
  }

  Future<void> clearAll() async {
    _syncedExams = [];
    _customExams = [];
    await _persist(() => _repository.saveSyncedExams(const []));
    await _persist(() => _repository.saveCustomExams(const []));
    notifyListeners();
  }

  Future<List<ExamEntry>> importFromHtml(String html) async {
    final parsed = NjustJwcService.parseExamsHtml(html);
    if (parsed.isEmpty) {
      throw FormatException(appL10n.vmExams0);
    }
    await setSyncedExams(parsed);
    return parsed;
  }

  Future<void> addCustomExam(ExamEntry exam) async {
    _customExams = [..._customExams, exam.copyWith(isCustom: true)];
    await _persist(() => _repository.saveCustomExams(_customExams));
    notifyListeners();
  }

  Future<void> updateCustomExam(ExamEntry exam) async {
    _customExams = [
      for (final e in _customExams)
        if (e.id == exam.id) exam.copyWith(isCustom: true) else e,
    ];
    await _persist(() => _repository.saveCustomExams(_customExams));
    notifyListeners();
  }

  Future<void> deleteExam(String id) async {
    _customExams = _customExams.where((e) => e.id != id).toList();
    _syncedExams = _syncedExams.where((e) => e.id != id).toList();
    await _persist(() => _repository.saveCustomExams(_customExams));
    await _persist(() => _repository.saveSyncedExams(_syncedExams));
    notifyListeners();
  }

  Future<void> replaceAll({
    required List<ExamEntry> synced,
    required List<ExamEntry> custom,
  }) async {
    _syncedExams = List.of(synced);
    _customExams = List.of(custom);
    await _persist(() => _repository.saveSyncedExams(_syncedExams));
    await _persist(() => _repository.saveCustomExams(_customExams));
    notifyListeners();
  }

  /// Populates temporary demo exams in memory without modifying disk storage.
  void setDemoExamsInMemory(List<ExamEntry> exams) {
    _inMemoryOnly = true;
    _syncedExams = List.of(exams);
    _customExams = [];
    notifyListeners();
  }
}
