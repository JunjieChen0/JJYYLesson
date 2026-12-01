import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/exam_entry.dart';

class ExamsRepository {
  static const String _keySynced = 'exam_entries';
  static const String _keyCustom = 'custom_exams';

  Future<List<ExamEntry>> loadSyncedExams() => _loadList(_keySynced);

  Future<void> saveSyncedExams(List<ExamEntry> entries) =>
      _saveList(_keySynced, entries);

  Future<List<ExamEntry>> loadCustomExams() => _loadList(_keyCustom);

  Future<void> saveCustomExams(List<ExamEntry> entries) =>
      _saveList(_keyCustom, entries);

  Future<List<ExamEntry>> _loadList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(ExamEntry.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveList(String key, List<ExamEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      key,
      jsonEncode(entries.map((e) => e.toJson()).toList()),
    );
  }
}
