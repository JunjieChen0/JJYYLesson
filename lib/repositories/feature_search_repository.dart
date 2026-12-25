import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/student_affairs_models.dart';

/// What the search on the tools page keeps on the phone: recent searches, and
/// the list of student affairs functions, so that they are found right away.
class FeatureSearchRepository {
  const FeatureSearchRepository();

  static const _keyHistory = 'jjyy_feature_search_history_v1';
  static const _keyXgPrefix = 'jjyy_xg_functions_v1_';
  static const maxHistory = 8;

  Future<List<String>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyHistory) ?? const [];
  }

  /// Puts [query] first and returns the new history.
  Future<List<String>> remember(String query) async {
    final history = [
      query,
      for (final old in await loadHistory())
        if (old.toLowerCase() != query.toLowerCase()) old,
    ].take(maxHistory).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyHistory, history);
    return history;
  }

  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyHistory);
  }

  Future<({List<XgFunction> functions, DateTime savedAt})?> loadXgFunctions(
    String studentId,
  ) async {
    if (studentId.isEmpty) return null;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_keyXgPrefix$studentId');
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return (
        functions: [
          for (final item in xgMaps(json['functions']))
            XgFunction.fromJson(item),
        ],
        savedAt: DateTime.fromMillisecondsSinceEpoch(json['savedAt'] as int),
      );
    } catch (_) {
      // Damaged; the next answer from the school replaces it.
      return null;
    }
  }

  Future<void> saveXgFunctions(
    String studentId,
    List<XgFunctionGroup> groups,
  ) async {
    if (studentId.isEmpty || groups.isEmpty) return;
    final byUrl = {
      for (final group in groups)
        for (final function in group.functions) function.url: function,
    };
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_keyXgPrefix$studentId',
      jsonEncode({
        'savedAt': DateTime.now().millisecondsSinceEpoch,
        'functions': [for (final function in byUrl.values) function.toJson()],
      }),
    );
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyHistory);
    for (final key in prefs.getKeys().toList()) {
      if (key.startsWith(_keyXgPrefix)) await prefs.remove(key);
    }
  }
}
