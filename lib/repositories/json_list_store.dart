import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../services/diagnostic_log.dart';

/// Reads lists kept as JSON text in `SharedPreferences`.
///
/// An unreadable item is skipped instead of failing the whole list, which the
/// next save would then overwrite. The original text is kept under
/// `<key>_damaged`, so that nothing is lost for good.
class JsonListStore {
  const JsonListStore._();

  static const String _damagedSuffix = '_damaged';

  /// [itemsOf] finds the items when the stored value may not be a plain list.
  static Future<List<T>> load<T>(
    String key,
    T Function(Map<String, dynamic>) fromJson, {
    List<Object?> Function(Object? decoded)? itemsOf,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return [];

    final result = <T>[];
    Object? firstError;
    try {
      final decoded = jsonDecode(raw);
      final items = itemsOf?.call(decoded) ?? decoded as List<dynamic>;
      for (final item in items) {
        try {
          result.add(fromJson(item as Map<String, dynamic>));
        } catch (e) {
          firstError ??= e;
        }
      }
    } catch (e) {
      firstError = e;
    }
    if (firstError != null) {
      logIgnoredError('JsonListStore.load($key)', firstError);
      await prefs.setString('$key$_damagedSuffix', raw);
    }
    return result;
  }

  /// Removes the kept originals along with the user's other data.
  static Future<void> discardDamagedCopies() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().toList()) {
      if (key.endsWith(_damagedSuffix)) await prefs.remove(key);
    }
  }
}
