import 'package:flutter/foundation.dart';

import '../data/schedule_time_format.dart';
import '../models/exam_entry.dart';
import '../repositories/exams_repository.dart';
import '../services/njust_jwc_service.dart';
import '../l10n/l10n.dart';

class ExamsViewModel extends ChangeNotifier {
  ExamsViewModel({required this._repository});

  final ExamsRepository _repository;

  List<ExamEntry> _syncedExams = [];
  List<ExamEntry> _customExams = [];

  List<ExamEntry> get syncedExams => List.unmodifiable(_syncedExams);
  List<ExamEntry> get customExams => List.unmodifiable(_customExams);

  /// True while demo data is shown: edits stay in memory and never reach disk.
  bool _inMemoryOnly = false;

  Future<void> _persist(Future<void> Function() write) async {
    if (_inMemoryOnly) return;
    await write();
  }

  List<ExamEntry> get allExams {
    final now = ScheduleTimeFormat.nowBeijing();
    final list = [..._syncedExams, ..._customExams]
        .where((e) => !e.isFinishedAt(now))
        .toList();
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

  bool hasFinishedExams([DateTime? now]) {
    final clock = now ?? ScheduleTimeFormat.nowBeijing();
    return _syncedExams.any((e) => e.isFinishedAt(clock)) ||
        _customExams.any((e) => e.isFinishedAt(clock));
  }

  /// Deletes finished exams from memory and persisted storage.
  Future<void> pruneExpiredExams({DateTime? now}) async {
    final clock = now ?? ScheduleTimeFormat.nowBeijing();
    final nextSynced = ExamEntry.removeFinished(_syncedExams, now: clock);
    final nextCustom = ExamEntry.removeFinished(_customExams, now: clock);
    final syncedChanged = nextSynced.length != _syncedExams.length;
    final customChanged = nextCustom.length != _customExams.length;
    if (!syncedChanged && !customChanged) return;
    _syncedExams = nextSynced;
    _customExams = nextCustom;
    if (syncedChanged) {
      await _persist(() => _repository.saveSyncedExams(_syncedExams));
    }
    if (customChanged) {
      await _persist(() => _repository.saveCustomExams(_customExams));
    }
    notifyListeners();
  }

  Future<void> initialize({DateTime? now}) async {
    _inMemoryOnly = false;
    final clock = now ?? ScheduleTimeFormat.nowBeijing();
    final loadedSynced = await _repository.loadSyncedExams();
    final loadedCustom = await _repository.loadCustomExams();
    _syncedExams = ExamEntry.removeFinished(loadedSynced, now: clock);
    _customExams = ExamEntry.removeFinished(loadedCustom, now: clock);
    if (_syncedExams.length != loadedSynced.length) {
      await _repository.saveSyncedExams(_syncedExams);
    }
    if (_customExams.length != loadedCustom.length) {
      await _repository.saveCustomExams(_customExams);
    }
    notifyListeners();
  }

  Future<void> setSyncedExams(
    List<ExamEntry> exams, {
    DateTime? now,
  }) async {
    final clock = now ?? ScheduleTimeFormat.nowBeijing();
    _syncedExams = ExamEntry.removeFinished(exams, now: clock);
    _customExams = ExamEntry.removeFinished(_customExams, now: clock);
    await _persist(() => _repository.saveSyncedExams(_syncedExams));
    await _persist(() => _repository.saveCustomExams(_customExams));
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

  Future<void> addCustomExam(
    ExamEntry exam, {
    DateTime? now,
  }) async {
    final clock = now ?? ScheduleTimeFormat.nowBeijing();
    _customExams = ExamEntry.removeFinished(
      [..._customExams, exam.copyWith(isCustom: true)],
      now: clock,
    );
    await _persist(() => _repository.saveCustomExams(_customExams));
    notifyListeners();
  }

  Future<void> updateCustomExam(
    ExamEntry exam, {
    DateTime? now,
  }) async {
    final clock = now ?? ScheduleTimeFormat.nowBeijing();
    _customExams = ExamEntry.removeFinished(
      [
        for (final e in _customExams)
          if (e.id == exam.id) exam.copyWith(isCustom: true) else e,
      ],
      now: clock,
    );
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
    DateTime? now,
  }) async {
    final clock = now ?? ScheduleTimeFormat.nowBeijing();
    _syncedExams = ExamEntry.removeFinished(synced, now: clock);
    _customExams = ExamEntry.removeFinished(custom, now: clock);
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
