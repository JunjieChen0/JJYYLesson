import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/sync_diff_models.dart';

/// Persists detected timetable/score/exam diff snapshots across syncs.
class SyncDiffRepository {
  static const String _historyKey = 'jjyy_sync_diff_history_v1';
  static const int maxHistoryCount = 30;

  Future<List<SyncDiffSnapshot>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((e) => SyncDiffSnapshot.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<SyncDiffSnapshot>> appendSnapshot(
    SyncDiffSnapshot snapshot,
  ) async {
    final current = await loadHistory();
    final updated = <SyncDiffSnapshot>[
      snapshot,
      ...current.where((item) => item.id != snapshot.id),
    ];
    if (updated.length > maxHistoryCount) {
      updated.removeRange(maxHistoryCount, updated.length);
    }
    await _saveHistory(updated);
    return updated;
  }

  Future<List<SyncDiffSnapshot>> markAllAcknowledged() async {
    final current = await loadHistory();
    final updated = current
        .map((e) => e.acknowledged ? e : e.copyWith(acknowledged: true))
        .toList();
    await _saveHistory(updated);
    return updated;
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }

  Future<void> replaceHistory(List<SyncDiffSnapshot> history) async {
    if (history.isEmpty) {
      await clearAll();
      return;
    }
    await _saveHistory(history);
  }

  Future<void> _saveHistory(List<SyncDiffSnapshot> history) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _historyKey,
      jsonEncode(history.map((e) => e.toJson()).toList()),
    );
  }
}
