import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/cet_score_entry.dart';
import '../models/score_entry.dart';

class ScoresRepository {
  static const String _keyScores = 'njust_scores_v1';
  static const String _keySimScores = 'njust_scores_sim_v1';
  static const String _keyCetScores = 'njust_cet_scores_v1';
  static const String _keyLevelStandard = 'njust_scores_level_standard_v1';
  static const String _keyBestAttemptOnly = 'njust_scores_best_attempt_only_v1';

  Future<bool> loadBestAttemptOnly() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyBestAttemptOnly) ?? false;
  }

  Future<void> saveBestAttemptOnly(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyBestAttemptOnly, value);
  }

  Future<LevelScoreStandard> loadLevelStandard() async {
    final prefs = await SharedPreferences.getInstance();
    return LevelScoreStandardX.fromStorageKey(prefs.getString(_keyLevelStandard));
  }

  Future<void> saveLevelStandard(LevelScoreStandard standard) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLevelStandard, standard.storageKey);
  }

  Future<List<ScoreEntry>> loadScores() async =>
      _loadList(_keyScores, ScoreEntry.fromJson);

  Future<void> saveScores(List<ScoreEntry> scores) async =>
      _saveList(_keyScores, scores.map((s) => s.toJson()).toList());

  Future<List<ScoreEntry>> loadSimulatedOverrides() async =>
      _loadList(_keySimScores, ScoreEntry.fromJson);

  Future<void> saveSimulatedOverrides(List<ScoreEntry> entries) async =>
      _saveList(_keySimScores, entries.map((s) => s.toJson()).toList());

  Future<List<CetScoreEntry>> loadCetScores() async =>
      _loadList(_keyCetScores, CetScoreEntry.fromJson);

  Future<void> saveCetScores(List<CetScoreEntry> entries) async =>
      _saveList(_keyCetScores, entries.map((e) => e.toJson()).toList());

  Future<List<T>> _loadList<T>(
    String key,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.whereType<Map<String, dynamic>>().map(fromJson).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveList(String key, List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(items));
  }
}
