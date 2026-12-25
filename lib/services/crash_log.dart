import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'diagnostic_log.dart';

/// Keeps the last unexpected errors on this device, so the diagnostic page can
/// still show them after a restart. Nothing is sent anywhere.
class CrashLog {
  const CrashLog._();

  static const String storageKey = 'jjyy_crash_log_v1';
  static const int maxEntries = 5;
  static const int maxMessageLength = 300;
  static const int maxStackLines = 12;
  static const String _category = 'CRASH';

  /// The last error of this run.
  static String? _lastMessage;

  @visibleForTesting
  static void simulateRestart() => _lastMessage = null;

  /// Never throws: it runs inside the global error handlers.
  static Future<void> record(
    Object error,
    StackTrace? stack, {
    DiagnosticLog? log,
  }) async {
    try {
      final message = describe(error);
      // A broken layout reports the same error on every frame.
      if (message == _lastMessage) return;
      _lastMessage = message;
      final detail =
          '${stack ?? ''}'.trim().split('\n').take(maxStackLines).join('\n');
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(storageKey) ?? const [];
      log?.error(_category, message, detail: detail);
      final entry = jsonEncode({
        'time': DateTime.now().toIso8601String(),
        'message': message,
        'detail': DiagnosticLog.sanitize(detail),
      });
      final kept = [
        for (final raw in saved)
          if (_decode(raw)?.message != message) raw,
        entry,
      ];
      await prefs.setStringList(
        storageKey,
        kept.length > maxEntries
            ? kept.sublist(kept.length - maxEntries)
            : kept,
      );
    } catch (e) {
      logIgnoredError('CrashLog.record', e);
    }
  }

  /// [error] as text that is safe to show and share.
  static String describe(Object error) {
    final text = DiagnosticLog.sanitize('$error');
    return text.length > maxMessageLength
        ? '${text.substring(0, maxMessageLength)}…'
        : text;
  }

  /// Adds the errors of earlier runs to [log].
  static Future<void> restoreInto(DiagnosticLog log) async {
    final prefs = await SharedPreferences.getInstance();
    for (final raw in prefs.getStringList(storageKey) ?? const <String>[]) {
      final entry = _decode(raw);
      if (entry == null) continue;
      log.error(
        _category,
        '[${entry.time}] ${entry.message}',
        detail: entry.detail,
      );
    }
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);
  }

  static ({String time, String message, String detail})? _decode(String raw) {
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return (
        time: map['time'] as String,
        message: map['message'] as String,
        detail: map['detail'] as String,
      );
    } catch (_) {
      return null;
    }
  }
}
