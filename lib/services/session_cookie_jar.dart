import 'dart:convert';
import 'dart:io';

/// Stored HTTP cookie with domain/path scoping.
class StoredCookie {
  StoredCookie({
    required this.name,
    required this.value,
    required this.domain,
    this.path = '/',
    this.expires,
    this.secure = false,
  });

  final String name;
  final String value;
  final String domain;
  final String path;
  final DateTime? expires;
  final bool secure;

  bool get isExpired =>
      expires != null && DateTime.now().toUtc().isAfter(expires!.toUtc());

  bool matches(Uri uri) {
    if (isExpired) return false;
    if (secure && uri.scheme != 'https') return false;
    final host = uri.host.toLowerCase();
    final dom = domain.toLowerCase().replaceFirst(RegExp(r'^\.'), '');
    if (dom.isEmpty) return false;
    final domainMatches = host == dom || host.endsWith('.$dom');
    if (!domainMatches) return false;
    final reqPath = uri.path.isEmpty ? '/' : uri.path;
    return reqPath.startsWith(path);
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'value': value,
        'domain': domain,
        'path': path,
        'expires': expires?.toIso8601String(),
        'secure': secure,
      };

  factory StoredCookie.fromJson(Map<String, dynamic> json) => StoredCookie(
        name: (json['name'] as String?) ?? '',
        value: (json['value'] as String?) ?? '',
        domain: (json['domain'] as String?) ?? '',
        path: (json['path'] as String?) ?? '/',
        expires: json['expires'] != null
            ? DateTime.tryParse(json['expires'].toString())
            : null,
        secure: (json['secure'] as bool?) ?? false,
      );
}

/// Pure-Dart cookie jar supporting multi-hop redirects and persistence.
class SessionCookieJar {
  final List<StoredCookie> _cookies = [];

  List<StoredCookie> get cookies => List.unmodifiable(_cookies);

  bool get isEmpty => _cookies.isEmpty;

  void clear() => _cookies.clear();

  void saveFromResponse(Uri uri, Map<String, String> headers,
      {List<String>? rawSetCookieHeaders}) {
    final setCookies = <String>[];
    if (rawSetCookieHeaders != null) {
      setCookies.addAll(rawSetCookieHeaders);
    } else {
      headers.forEach((key, value) {
        if (key.toLowerCase() == 'set-cookie') {
          setCookies.addAll(_splitSetCookieHeader(value));
        }
      });
    }

    for (final header in setCookies) {
      try {
        final parsed = Cookie.fromSetCookieValue(header);
        final domain = (parsed.domain ?? uri.host).toLowerCase();
        final path = (parsed.path == null || parsed.path!.isEmpty)
            ? '/'
            : parsed.path!;
        _upsert(
          StoredCookie(
            name: parsed.name,
            value: parsed.value,
            domain: domain,
            path: path,
            expires: parsed.expires,
            secure: parsed.secure,
          ),
        );
      } catch (_) {
        // Fallback minimal parser for non-standard Set-Cookie values.
        final firstSemi = header.indexOf(';');
        final pair = firstSemi == -1 ? header : header.substring(0, firstSemi);
        final eq = pair.indexOf('=');
        if (eq > 0) {
          _upsert(
            StoredCookie(
              name: pair.substring(0, eq).trim(),
              value: pair.substring(eq + 1).trim(),
              domain: uri.host.toLowerCase(),
            ),
          );
        }
      }
    }
  }

  /// Imports a raw `Cookie: a=1; b=2` header string for a target [domain].
  void importRawCookieHeader(String rawHeader, {required String domain}) {
    for (final part in rawHeader.split(';')) {
      final idx = part.indexOf('=');
      if (idx <= 0) continue;
      final name = part.substring(0, idx).trim();
      final value = part.substring(idx + 1).trim();
      if (name.isNotEmpty) {
        _upsert(StoredCookie(name: name, value: value, domain: domain));
      }
    }
  }

  String cookieHeaderFor(Uri uri) {
    final matched = <String, String>{};
    for (final cookie in _cookies) {
      if (cookie.matches(uri)) {
        matched[cookie.name] = cookie.value;
      }
    }
    return matched.entries.map((e) => '${e.key}=${e.value}').join('; ');
  }

  String toJsonString() =>
      jsonEncode(_cookies.map((c) => c.toJson()).toList());

  void loadFromJsonString(String raw) {
    _cookies.clear();
    if (raw.trim().isEmpty) return;
    final list = jsonDecode(raw);
    if (list is List<dynamic>) {
      for (final item in list.whereType<Map<String, dynamic>>()) {
        final cookie = StoredCookie.fromJson(item);
        if (!cookie.isExpired && cookie.name.isNotEmpty) {
          _cookies.add(cookie);
        }
      }
    }
  }

  void _upsert(StoredCookie cookie) {
    _cookies.removeWhere(
      (c) =>
          c.name == cookie.name &&
          c.domain == cookie.domain &&
          c.path == cookie.path,
    );
    if (cookie.value.isNotEmpty && !cookie.isExpired) {
      _cookies.add(cookie);
    }
  }

  /// Splits comma-joined `Set-Cookie` headers without breaking `Expires=Wed, ...`.
  static List<String> _splitSetCookieHeader(String header) {
    if (header.trim().isEmpty) return const [];
    final results = <String>[];
    var start = 0;
    var inExpires = false;
    for (var i = 0; i < header.length; i++) {
      final remaining = header.substring(i);
      if (remaining.toLowerCase().startsWith('expires=')) {
        inExpires = true;
      } else if (header[i] == ';') {
        inExpires = false;
      } else if (header[i] == ',' && !inExpires) {
        // Heuristic: a comma followed by `name=val` starts a new cookie.
        final after = header.substring(i + 1).trimLeft();
        final eq = after.indexOf('=');
        final semi = after.indexOf(';');
        if (eq > 0 && (semi == -1 || eq < semi)) {
          results.add(header.substring(start, i).trim());
          start = i + 1;
        }
      }
    }
    final tail = header.substring(start).trim();
    if (tail.isNotEmpty) results.add(tail);
    return results;
  }
}
