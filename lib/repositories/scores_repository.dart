import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/score_entry.dart';

class ScoresRepository {
  static const String _keyScores = 'njust_scores_v1';
  static const String _keySimScores = 'njust_scores_sim_v1';

  Future<List<ScoreEntry>> loadScores() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyScores);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(ScoreEntry.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveScores(List<ScoreEntry> scores) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyScores,
      jsonEncode(scores.map((s) => s.toJson()).toList()),
    );
  }

  Future<List<ScoreEntry>> loadSimulatedOverrides() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keySimScores);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(ScoreEntry.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSimulatedOverrides(List<ScoreEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keySimScores,
      jsonEncode(entries.map((s) => s.toJson()).toList()),
    );
  }
}
