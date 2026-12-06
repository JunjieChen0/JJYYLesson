import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../services/campus_balance_service.dart';

class SettingsRepository {
  static const String _keySettings = 'njust_settings_v1';
  static const String _keyCookies = 'njust_session_cookies';
  static const String _keyStudentId = 'njust_student_id';
  static const String _keyLoggedIn = 'jjyy_is_logged_in';
  static const String _keyCampusBalancesPrefix = 'jjyy_campus_balances_v1_';

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keySettings);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keySettings, jsonEncode(settings.toJson()));
  }

  Future<String> loadSessionCookies() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyCookies) ?? '';
  }

  Future<void> saveSessionCookies(String json) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCookies, json);
  }

  Future<String> loadLastStudentId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyStudentId) ?? '';
  }

  Future<void> saveLastStudentId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyStudentId, id);
  }

  Future<bool> loadIsLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyLoggedIn) ?? false;
  }

  Future<void> saveIsLoggedIn(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLoggedIn, value);
  }

  Future<({CampusBalances balances, DateTime cachedAt})?>
      loadCampusBalancesCache(String studentId) async {
    final trimmed = studentId.trim();
    if (trimmed.isEmpty) return null;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_keyCampusBalancesPrefix$trimmed');
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return null;
      final cachedAt = DateTime.tryParse('${map['cachedAt'] ?? ''}');
      final balancesRaw = map['balances'];
      if (cachedAt == null || balancesRaw is! Map) return null;
      final balances = CampusBalances.fromJson(
        Map<String, dynamic>.from(balancesRaw),
      );
      if (balances.card == null && balances.network == null) return null;
      return (balances: balances, cachedAt: cachedAt);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveCampusBalancesCache(
    String studentId,
    CampusBalances balances, {
    DateTime? cachedAt,
  }) async {
    final trimmed = studentId.trim();
    if (trimmed.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final key = '$_keyCampusBalancesPrefix$trimmed';
    var merged = balances;
    if (balances.card == null || balances.network == null) {
      final raw = prefs.getString(key);
      if (raw != null && raw.isNotEmpty) {
        try {
          final map = jsonDecode(raw);
          final balancesRaw =
              map is Map<String, dynamic> ? map['balances'] : null;
          if (balancesRaw is Map) {
            final previous = CampusBalances.fromJson(
              Map<String, dynamic>.from(balancesRaw),
            );
            merged = CampusBalances(
              card: balances.card ?? previous.card,
              network: balances.network ?? previous.network,
            );
          }
        } catch (_) {}
      }
    }
    await prefs.setString(
      key,
      jsonEncode({
        'cachedAt': (cachedAt ?? DateTime.now()).toIso8601String(),
        'balances': merged.toJson(),
      }),
    );
  }

  Future<void> clearCampusBalancesCache(String studentId) async {
    final trimmed = studentId.trim();
    if (trimmed.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_keyCampusBalancesPrefix$trimmed');
  }
}
