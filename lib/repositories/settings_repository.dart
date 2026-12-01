import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

class SettingsRepository {
  static const String _keySettings = 'njust_settings_v1';
  static const String _keyCookies = 'njust_session_cookies';
  static const String _keyStudentId = 'njust_student_id';
  static const String _keyLoggedIn = 'jjyy_is_logged_in';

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
}
