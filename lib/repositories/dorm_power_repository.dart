import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/dorm_power.dart';

/// Keeps the room and its last reading on this device, for each account.
class DormPowerRepository {
  const DormPowerRepository();

  static String _key(String studentId) => 'njust_dorm_power_v1_$studentId';

  static String _warningKey(String studentId) =>
      'njust_dorm_power_warning_v1_$studentId';

  Future<DormPower?> load(String studentId) async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final json = jsonDecode(prefs.getString(_key(studentId)) ?? 'null');
      return json is Map<String, dynamic> ? DormPower.fromJson(json) : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> save(String studentId, DormPower power) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(studentId), jsonEncode(power.toJson()));
    if (!power.isLow || !power.alertEnabled) await saveWarning(studentId, null);
  }

  /// What the last warning was about, or null once there is power again.
  ///
  /// Kept apart because only background sync uses it: the app would write back
  /// what it had read before.
  Future<String?> loadWarning(String studentId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_warningKey(studentId));
  }

  Future<void> saveWarning(String studentId, String? warning) async {
    final prefs = await SharedPreferences.getInstance();
    await (warning == null
        ? prefs.remove(_warningKey(studentId))
        : prefs.setString(_warningKey(studentId), warning));
  }

  Future<void> clear(String studentId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(studentId));
    await prefs.remove(_warningKey(studentId));
  }
}
