import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/degree_plan.dart';

/// Keeps the degree plan and the student's goals on this device, for each
/// account.
class DegreePlanRepository {
  const DegreePlanRepository();

  static String _planKey(String studentId) => 'njust_degree_plan_v1_$studentId';

  static String _goalsKey(String studentId) =>
      'njust_degree_goals_v1_$studentId';

  Future<DegreePlan?> loadPlan(String studentId) =>
      _read(_planKey(studentId), DegreePlan.fromJson);

  Future<void> savePlan(String studentId, DegreePlan plan) =>
      _write(_planKey(studentId), plan.toJson());

  Future<PlanGoals> loadGoals(String studentId) async =>
      await _read(_goalsKey(studentId), PlanGoals.fromJson) ??
      const PlanGoals();

  Future<void> saveGoals(String studentId, PlanGoals goals) =>
      _write(_goalsKey(studentId), goals.toJson());

  Future<void> clear(String studentId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_planKey(studentId));
    await prefs.remove(_goalsKey(studentId));
  }

  /// Null if there is nothing, or nothing readable.
  static Future<T?> _read<T>(
    String key,
    T Function(Map<String, dynamic> json) fromJson,
  ) async {
    final text = (await SharedPreferences.getInstance()).getString(key);
    if (text == null) return null;
    try {
      return fromJson(jsonDecode(text) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> _write(String key, Map<String, dynamic> json) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(json));
  }
}
