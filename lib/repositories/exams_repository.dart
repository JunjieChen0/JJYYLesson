import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/exam_entry.dart';
import 'json_list_store.dart';

class ExamsRepository {
  static const String _keySynced = 'exam_entries';
  static const String _keyCustom = 'custom_exams';

  Future<List<ExamEntry>> loadSyncedExams() => _loadList(_keySynced);

  Future<void> saveSyncedExams(List<ExamEntry> entries) =>
      _saveList(_keySynced, entries);

  Future<List<ExamEntry>> loadCustomExams() => _loadList(_keyCustom);

  Future<void> saveCustomExams(List<ExamEntry> entries) =>
      _saveList(_keyCustom, entries);

  Future<List<ExamEntry>> _loadList(String key) =>
      JsonListStore.load(key, ExamEntry.fromJson);

  Future<void> _saveList(String key, List<ExamEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      key,
      jsonEncode(entries.map((e) => e.toJson()).toList()),
    );
  }
}
