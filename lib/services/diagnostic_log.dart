import 'package:flutter/foundation.dart';

enum DiagnosticLevel { info, warn, error }

class DiagnosticEntry {
  const DiagnosticEntry({
    required this.timestamp,
    required this.level,
    required this.category,
    required this.message,
    this.detail,
  });

  final DateTime timestamp;
  final DiagnosticLevel level;
  final String category;
  final String message;
  final String? detail;
}

/// Thread-safe in-memory sanitized diagnostic log ring buffer.
class DiagnosticLog extends ChangeNotifier {
  DiagnosticLog({this.maxEntries = 200});

  final int maxEntries;
  final List<DiagnosticEntry> _entries = [];

  List<DiagnosticEntry> get entries => List.unmodifiable(_entries);

  void info(String category, String message, {String? detail}) {
    _add(DiagnosticLevel.info, category, message, detail: detail);
  }

  void warn(String category, String message, {String? detail}) {
    _add(DiagnosticLevel.warn, category, message, detail: detail);
  }

  void error(String category, String message, {String? detail}) {
    _add(DiagnosticLevel.error, category, message, detail: detail);
  }

  void clear() {
    _entries.clear();
    notifyListeners();
  }

  void _add(
    DiagnosticLevel level,
    String category,
    String message, {
    String? detail,
  }) {
    if (_entries.length >= maxEntries) {
      _entries.removeAt(0);
    }
    _entries.add(
      DiagnosticEntry(
        timestamp: DateTime.now(),
        level: level,
        category: category,
        message: sanitize(message),
        detail: detail == null ? null : sanitize(detail),
      ),
    );
    notifyListeners();
  }

  /// Redacts sensitive credential, identity, and cookie values before storing logs.
  static String sanitize(String input) {
    var out = input.replaceAllMapped(
      RegExp(r'((?:set-)?cookie)["\x27]?\s*[:=][^\r\n]*', caseSensitive: false),
      (m) => '${m.group(1)}=<REDACTED>',
    );
    out = out.replaceAllMapped(
      RegExp(
        r'(password|passwd|pwd|username|student_?id|user_?id|jg0101id|jx0404id|zpf|xh|token|uuid|jsessionid|sid|ticket|execution|policy|signature|authorization|synjones-auth)["\x27]?(?:\s*[:=]|\s*%3[dD])\s*(?:"[^"]*"|\x27[^\x27]*\x27|["\x27]?(?:(?:bearer|basic)\s+)?[^\s;&,)"\x27]+)',
        caseSensitive: false,
      ),
      (m) => '${m.group(1)}=<REDACTED>',
    );
    // Student IDs and phone numbers without a label.
    out = out.replaceAll(RegExp(r'(?<!\d)\d{9,}(?!\d)'), '<REDACTED>');
    return out;
  }

  String exportText() {
    final buf = StringBuffer();
    for (final e in _entries) {
      final ts = e.timestamp.toIso8601String();
      buf.writeln('[$ts][${e.level.name.toUpperCase()}][${e.category}] ${e.message}');
      if (e.detail != null && e.detail!.isNotEmpty) {
        buf.writeln('  ${e.detail}');
      }
    }
    return buf.toString();
  }
}

/// Reports an error that is deliberately not surfaced to the user (platform
/// channel hiccups, best-effort background steps) so it still shows up in
/// logcat instead of disappearing in an empty `catch`.
void logIgnoredError(String where, Object error) {
  debugPrint('[JJYY] $where ignored: ${DiagnosticLog.sanitize('$error')}');
}
