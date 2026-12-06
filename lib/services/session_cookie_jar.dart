import 'dart:convert';

/// Stored HTTP cookie with domain/path scoping.
class StoredCookie {
  StoredCookie({
    required this.name,
    required this.value,
    required this.domain,
    String path = '/',
    this.expires,
    this.secure = false,
    this.hostOnly = false,
  }) : path = normalizePath(path);

  final String name;
  final String value;
  final String domain;
  final String path;
  final DateTime? expires;
  final bool secure;
  final bool hostOnly;

  static String normalizePath(String rawPath) {
    var p = rawPath.trim();
    if (p.isEmpty) return '/';
    if (!p.startsWith('/')) p = '/$p';
    while (p.length > 1 && p.endsWith('/')) {
      p = p.substring(0, p.length - 1);
    }
    return p;
  }

  bool get isExpired =>
      expires != null && !DateTime.now().toUtc().isBefore(expires!.toUtc());

  bool matches(Uri uri) {
    if (isExpired) return false;
    if (secure && uri.scheme != 'https') return false;
    final host = uri.host.toLowerCase();
    final dom = domain.toLowerCase().replaceFirst(RegExp(r'^\.'), '');
    if (dom.isEmpty) return false;
    final domainMatches =
        hostOnly ? host == dom : (host == dom || host.endsWith('.$dom'));
    if (!domainMatches) return false;
    final reqPath = uri.path.isEmpty ? '/' : uri.path;
    final normPath = normalizePath(path);
    return normPath == '/' ||
        reqPath == normPath ||
        reqPath.startsWith('$normPath/');
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'value': value,
        'domain': domain,
        'path': path,
        'expires': expires?.toIso8601String(),
        'secure': secure,
        'hostOnly': hostOnly,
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
        hostOnly: (json['hostOnly'] as bool?) ?? false,
      );
}

/// Pure-Dart cookie jar supporting multi-hop redirects and persistence.
class SessionCookieJar {
  final List<StoredCookie> _cookies = [];

  List<StoredCookie> get cookies => List.unmodifiable(_cookies);

  bool get isEmpty => _cookies.isEmpty;

  void clear() => _cookies.clear();

  /// Drops cookies scoped exactly to [host] (and any CAS login ticket), forcing
  /// the next CAS visit to show the login form instead of reusing a session.
  void removeForHost(String host) {
    final target = host.toLowerCase();
    _cookies.removeWhere((c) {
      final dom = c.domain.toLowerCase().replaceFirst(RegExp(r'^\.'), '');
      return dom == target || c.name == 'CASTGC';
    });
  }

  void saveFromResponse(
    Uri uri,
    Map<String, String> headers, {
    List<String>? rawSetCookieHeaders,
  }) {
    final setCookies = <String>[];
    if (rawSetCookieHeaders != null) {
      for (final raw in rawSetCookieHeaders) {
        setCookies.addAll(_splitSetCookieHeader(raw));
      }
    } else {
      headers.forEach((key, value) {
        if (key.toLowerCase() == 'set-cookie') {
          setCookies.addAll(_splitSetCookieHeader(value));
        }
      });
    }

    for (final header in setCookies) {
      final parsed = _parseSetCookie(header, uri);
      if (parsed != null) {
        _upsert(parsed, requestScheme: uri.scheme);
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
    final ordered = _cookies.where((c) => c.matches(uri)).toList()
      ..sort((a, b) {
        final pathCmp = a.path.length.compareTo(b.path.length);
        if (pathCmp != 0) return pathCmp;
        return (a.hostOnly ? 1 : 0).compareTo(b.hostOnly ? 1 : 0);
      });
    final matched = <String, String>{};
    for (final cookie in ordered) {
      matched[cookie.name] = cookie.value;
    }
    return matched.entries.map((e) => '${e.key}=${e.value}').join('; ');
  }

  /// Returns only cookie names matching [uri] (never values) for safe logging.
  List<String> cookieNamesFor(Uri uri) {
    final names = <String>{};
    for (final cookie in _cookies) {
      if (cookie.matches(uri)) {
        names.add(cookie.name);
      }
    }
    return names.toList();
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

  static const Set<String> _publicSuffixes = {
    'edu.cn',
    'com.cn',
    'net.cn',
    'org.cn',
    'gov.cn',
    'ac.cn',
    'co.uk',
    'org.uk',
    'ac.uk',
    'co.jp',
    'com.hk',
    'edu.hk',
    'com.tw',
    'edu.tw',
    'github.io',
    'githubusercontent.com',
  };

  static bool _isPublicSuffix(String domain) =>
      !domain.contains('.') || _publicSuffixes.contains(domain);

  static bool _isIpLiteral(String host) =>
      RegExp(r'^\d{1,3}(?:\.\d{1,3}){3}$').hasMatch(host) ||
      host.contains(':');

  static bool _domainsOverlap(String a, String b) =>
      a == b || a.endsWith('.$b') || b.endsWith('.$a');

  static bool _pathsOverlap(String a, String b) =>
      a == '/' ||
      b == '/' ||
      a == b ||
      a.startsWith('$b/') ||
      b.startsWith('$a/');

  static StoredCookie? _parseSetCookie(String header, Uri uri) {
    final reqHost = uri.host.toLowerCase();
    if (reqHost.isEmpty) return null;
    final isHttps = uri.scheme.toLowerCase() == 'https';

    final segments = header.split(';');
    if (segments.isEmpty) return null;

    final firstPair = segments.first.trim();
    final eq = firstPair.indexOf('=');
    if (eq <= 0) return null;

    final name = firstPair.substring(0, eq).trim();
    final value = firstPair.substring(eq + 1).trim();
    if (name.isEmpty) return null;

    var domain = reqHost;
    var hasDomainAttr = false;
    var path = '/';
    var secure = false;
    DateTime? expires;
    var hasMaxAge = false;

    for (final rawAttr in segments.skip(1)) {
      final attr = rawAttr.trim();
      if (attr.isEmpty) continue;
      final attrEq = attr.indexOf('=');
      final key =
          (attrEq == -1 ? attr : attr.substring(0, attrEq)).trim().toLowerCase();
      final val = attrEq == -1 ? '' : attr.substring(attrEq + 1).trim();

      switch (key) {
        case 'domain':
          final normalized = val.replaceFirst(RegExp(r'^\.+'), '').toLowerCase();
          if (normalized.isNotEmpty) {
            if (_isPublicSuffix(normalized) && normalized != reqHost) {
              return null;
            }
            if (_isIpLiteral(reqHost) && normalized != reqHost) {
              return null;
            }
            if (reqHost != normalized && !reqHost.endsWith('.$normalized')) {
              return null;
            }
            if (!isHttps && normalized != reqHost) {
              return null;
            }
            domain = normalized;
            hasDomainAttr = true;
          }
          break;
        case 'path':
          if (val.isNotEmpty) {
            path = StoredCookie.normalizePath(val);
          }
          break;
        case 'max-age':
          final sec = int.tryParse(val);
          if (sec != null) {
            hasMaxAge = true;
            expires = sec <= 0
                ? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true)
                : DateTime.now().toUtc().add(Duration(seconds: sec));
          }
          break;
        case 'expires':
          if (!hasMaxAge && val.isNotEmpty) {
            expires = _tryParseHttpDate(val);
          }
          break;
        case 'secure':
          secure = true;
          break;
      }
    }

    if (secure && !isHttps) {
      return null;
    }

    return StoredCookie(
      name: name,
      value: value,
      domain: domain,
      path: path,
      expires: expires,
      secure: secure,
      hostOnly: !hasDomainAttr,
    );
  }

  static const Map<String, int> _months = {
    'jan': 1,
    'feb': 2,
    'mar': 3,
    'apr': 4,
    'may': 5,
    'jun': 6,
    'jul': 7,
    'aug': 8,
    'sep': 9,
    'oct': 10,
    'nov': 11,
    'dec': 12,
  };

  static DateTime? _tryParseHttpDate(String raw) {
    final m = RegExp(
      r'^(?:[A-Za-z]+,\s*)?(\d{1,2})[\s-]+([A-Za-z]{3})[\s-]+(\d{2,4})\s+(\d{2}):(\d{2}):(\d{2})(?:\s+(?:GMT|UTC))?$',
      caseSensitive: false,
    ).firstMatch(raw.trim());
    if (m == null) return null;
    final day = int.parse(m.group(1)!);
    final month = _months[m.group(2)!.toLowerCase()];
    if (month == null) return null;
    var year = int.parse(m.group(3)!);
    if (year < 100) year += year >= 70 ? 1900 : 2000;
    final hour = int.parse(m.group(4)!);
    final minute = int.parse(m.group(5)!);
    final second = int.parse(m.group(6)!);
    return DateTime.utc(year, month, day, hour, minute, second);
  }

  void _upsert(StoredCookie cookie, {String? requestScheme}) {
    final isNonHttps = requestScheme != null &&
        requestScheme.toLowerCase() != 'https';
    if (isNonHttps) {
      final blocksSecure = _cookies.any(
        (c) =>
            c.secure &&
            c.name == cookie.name &&
            _domainsOverlap(c.domain, cookie.domain) &&
            _pathsOverlap(c.path, cookie.path),
      );
      if (blocksSecure) return;
    }

    final shouldDelete = cookie.value.isEmpty || cookie.isExpired;
    _cookies.removeWhere((c) {
      if (c.name != cookie.name) return false;
      final sameDomain = c.domain == cookie.domain;
      if (shouldDelete && sameDomain && (cookie.path == '/' || c.path == cookie.path)) {
        return true;
      }
      return sameDomain && c.path == cookie.path;
    });
    if (!shouldDelete) {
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
