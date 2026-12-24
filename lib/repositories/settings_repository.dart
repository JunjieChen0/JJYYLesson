import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../services/campus_balance_service.dart';
import '../utils/native_platform.dart';

/// Encrypted native backing store for serialized session cookies.
abstract class SessionCookieVault {
  Future<String?> readCookies();
  Future<bool> saveCookies(String rawJson);
  Future<void> deleteCookies();
}

class MethodChannelSessionCookieVault implements SessionCookieVault {
  const MethodChannelSessionCookieVault();

  static const String cookieVaultKey = 'session_cookies_v1';
  static const MethodChannel _channel = MethodChannel(
    'com.junjie.jjyylesson/system_integration',
  );

  bool get _isAndroidNative => isRunningOnAndroidHost;

  @override
  Future<String?> readCookies() async {
    if (!_isAndroidNative) return null;
    try {
      return await _channel.invokeMethod<String>(
        'vaultRead',
        const <String, dynamic>{'key': cookieVaultKey},
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> saveCookies(String rawJson) async {
    if (!_isAndroidNative) return false;
    try {
      final saved = await _channel.invokeMethod<bool>(
        'vaultSave',
        <String, dynamic>{'key': cookieVaultKey, 'value': rawJson},
      );
      return saved ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> deleteCookies() async {
    if (!_isAndroidNative) return;
    try {
      await _channel.invokeMethod<void>(
        'vaultDelete',
        const <String, dynamic>{'key': cookieVaultKey},
      );
    } catch (_) {
      // Best-effort cleanup.
    }
  }
}

class SettingsRepository {
  SettingsRepository({SessionCookieVault? cookieVault})
      : _cookieVault = cookieVault ?? const MethodChannelSessionCookieVault();

  final SessionCookieVault _cookieVault;

  static const String _keySettings = 'njust_settings_v1';
  static const String _keyCookies = 'njust_session_cookies';
  static const String _keyStudentId = 'njust_student_id';
  static const String _keyLoggedIn = 'jjyy_is_logged_in';
  static const String _keySavedPasswordRejected =
      'njust_saved_password_rejected_v1';
  static const String _keyExpiryNoticeSent = 'njust_expiry_notice_sent_v1';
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
    final vaulted = await _cookieVault.readCookies();
    if (vaulted != null && vaulted.isNotEmpty) {
      if (prefs.containsKey(_keyCookies)) {
        await prefs.remove(_keyCookies);
      }
      return vaulted;
    }
    final legacy = prefs.getString(_keyCookies) ?? '';
    if (legacy.isNotEmpty && await _cookieVault.saveCookies(legacy)) {
      await prefs.remove(_keyCookies);
    }
    return legacy;
  }

  Future<void> saveSessionCookies(String json) async {
    final prefs = await SharedPreferences.getInstance();
    if (json.isEmpty) {
      await _cookieVault.deleteCookies();
      await prefs.remove(_keyCookies);
      return;
    }
    if (await _cookieVault.saveCookies(json)) {
      if (prefs.containsKey(_keyCookies)) {
        await prefs.remove(_keyCookies);
      }
      return;
    }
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

  /// Whether the school refused the saved password. Shared by the app and
  /// background sync: neither submits it again until a verified sign-in.
  Future<bool> loadSavedPasswordRejected() async {
    final prefs = await SharedPreferences.getInstance();
    // Background sync writes from another engine, which this cache misses.
    await prefs.reload();
    return prefs.getBool(_keySavedPasswordRejected) ?? false;
  }

  Future<void> saveSavedPasswordRejected(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keySavedPasswordRejected, value);
  }

  /// Whether background sync already told the user to sign in again.
  Future<bool> loadExpiryNoticeSent() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyExpiryNoticeSent) ?? false;
  }

  Future<void> saveExpiryNoticeSent(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyExpiryNoticeSent, value);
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
