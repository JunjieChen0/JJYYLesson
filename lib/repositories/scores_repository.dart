import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/cet_score_entry.dart';
import '../models/score_entry.dart';
import 'json_list_store.dart';

class ScoresRepository {
  static const String _keyScores = 'njust_scores_v1';
  static const String _keyCetScores = 'njust_cet_scores_v1';

  /// Left over from the GPA simulation and calculation options of v2.3.2.
  static const List<String> _retiredKeys = [
    'njust_scores_sim_v1',
    'njust_scores_level_standard_v1',
    'njust_scores_best_attempt_only_v1',
  ];

  Future<void> removeRetiredData() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in _retiredKeys) {
      if (prefs.containsKey(key)) await prefs.remove(key);
    }
  }

  Future<List<ScoreEntry>> loadScores() async =>
      JsonListStore.load(_keyScores, ScoreEntry.fromJson);

  Future<void> saveScores(List<ScoreEntry> scores) async =>
      _saveList(_keyScores, scores.map((s) => s.toJson()).toList());

  Future<List<CetScoreEntry>> loadCetScores() async =>
      JsonListStore.load(_keyCetScores, CetScoreEntry.fromJson);

  Future<void> saveCetScores(List<CetScoreEntry> entries) async =>
      _saveList(_keyCetScores, entries.map((e) => e.toJson()).toList());

  Future<void> _saveList(String key, List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(items));
  }
}
