import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'diagnostic_log.dart';
import 'njust_session.dart';

/// A WeChat login still waiting for confirmation, kept across reloads: iPhones
/// may drop the page while the user is in WeChat. Only the web app saves it.
class PendingQrLogin {
  const PendingQrLogin({required this.request, required this.cookies});

  static const String storageKey = 'pending_qr_login_v1';
  static const Duration lifetime = Duration(minutes: 10);

  final QrLoginRequest request;

  /// The cookies the school tied to [request], as JSON.
  final String cookies;

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      jsonEncode({
        'savedAt': DateTime.now().millisecondsSinceEpoch,
        'uuid': request.uuid,
        'loginUri': '${request.loginUri}',
        'fields': request.fields,
        'cookies': cookies,
      }),
    );
  }

  /// Returns null when nothing recent enough is stored.
  static Future<PendingQrLogin?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null) return null;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final savedAt =
          DateTime.fromMillisecondsSinceEpoch(data['savedAt'] as int);
      if (DateTime.now().difference(savedAt) < lifetime) {
        return PendingQrLogin(
          request: QrLoginRequest(
            uuid: data['uuid'] as String,
            loginUri: Uri.parse(data['loginUri'] as String),
            fields: Map<String, String>.from(data['fields'] as Map),
          ),
          cookies: data['cookies'] as String,
        );
      }
    } catch (e) {
      logIgnoredError('PendingQrLogin.load', e);
    }
    await clear();
    return null;
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);
  }
}
