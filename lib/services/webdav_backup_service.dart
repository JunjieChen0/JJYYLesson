import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/l10n.dart';

class WebDavConfig {
  const WebDavConfig({
    this.serverUrl = jianguoyunUrl,
    this.username = '',
    this.remoteDir = 'JJYYLesson',
    this.lastSyncIso = '',
  });

  static const String jianguoyunUrl = 'https://dav.jianguoyun.com/dav/';

  final String serverUrl;
  final String username;
  final String remoteDir;
  final String lastSyncIso;

  bool get isConfigured =>
      serverUrl.trim().isNotEmpty && username.trim().isNotEmpty;

  String get normalizedBaseUrl {
    var url = serverUrl.trim();
    if (!url.endsWith('/')) url = '$url/';
    return url;
  }

  String get normalizedRemoteDir =>
      remoteDir.trim().replaceAll(RegExp(r'^/+|/+$'), '');

  WebDavConfig copyWith({
    String? serverUrl,
    String? username,
    String? remoteDir,
    String? lastSyncIso,
  }) {
    return WebDavConfig(
      serverUrl: serverUrl ?? this.serverUrl,
      username: username ?? this.username,
      remoteDir: remoteDir ?? this.remoteDir,
      lastSyncIso: lastSyncIso ?? this.lastSyncIso,
    );
  }

  Map<String, dynamic> toJson() => {
        'serverUrl': serverUrl,
        'username': username,
        'remoteDir': remoteDir,
        'lastSyncIso': lastSyncIso,
      };

  factory WebDavConfig.fromJson(Map<String, dynamic> json) {
    return WebDavConfig(
      serverUrl: (json['serverUrl'] as String?) ?? jianguoyunUrl,
      username: (json['username'] as String?) ?? '',
      remoteDir: (json['remoteDir'] as String?) ?? 'JJYYLesson',
      lastSyncIso: (json['lastSyncIso'] as String?) ?? '',
    );
  }
}

class WebDavRemoteFile {
  const WebDavRemoteFile({
    required this.name,
    required this.href,
    this.sizeBytes = 0,
    this.lastModified = '',
  });

  final String name;
  final String href;
  final int sizeBytes;
  final String lastModified;
}

class WebDavException implements Exception {
  const WebDavException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() =>
      statusCode != null ? 'WebDAV ($statusCode): $message' : message;
}

/// Pure-Dart WebDAV client supporting PROPFIND / MKCOL / PUT / GET / DELETE
/// (verified compatible with Jianguoyun, Nextcloud, Alist, and Synology WebDAV).
class WebDavBackupService {
  WebDavBackupService({http.Client? client})
      : _client = client ?? http.Client();

  static const String _prefsKey = 'jjyy_webdav_config_v1';
  final http.Client _client;

  static Future<WebDavConfig> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return const WebDavConfig();
    try {
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic>) {
        return WebDavConfig.fromJson(map);
      }
    } catch (_) {}
    return const WebDavConfig();
  }

  static Future<void> saveConfig(WebDavConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(config.toJson()));
  }

  Map<String, String> _authHeaders(WebDavConfig config, String password) {
    final token =
        base64Encode(utf8.encode('${config.username.trim()}:$password'));
    return {
      'Authorization': 'Basic $token',
    };
  }

  void _validateHttpsBase(Uri base) {
    if (base.scheme.toLowerCase() != 'https' || base.host.trim().isEmpty) {
      throw WebDavException(
        appL10n.svcDav0,
      );
    }
  }

  Uri _directoryUri(WebDavConfig config) {
    final base = Uri.parse(config.normalizedBaseUrl);
    _validateHttpsBase(base);
    final dir = config.normalizedRemoteDir;
    if (dir.isEmpty) return base;
    if (dir.contains('..')) {
      throw WebDavException(appL10n.svcDav1);
    }
    return base.resolve('$dir/');
  }

  Uri _fileUri(WebDavConfig config, String fileNameOrHref) {
    final base = Uri.parse(config.normalizedBaseUrl);
    _validateHttpsBase(base);
    final clean = fileNameOrHref.trim();
    final Uri target;
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      target = Uri.parse(clean);
    } else if (clean.startsWith('/')) {
      target = base.replace(path: clean);
    } else {
      target = _directoryUri(config).resolve(Uri.encodeComponent(clean));
    }
    if (target.scheme.toLowerCase() != 'https' ||
        target.host.toLowerCase() != base.host.toLowerCase() ||
        target.port != base.port ||
        target.path.contains('..')) {
      throw WebDavException(
        appL10n.svcDav2,
      );
    }
    return target;
  }

  Future<http.StreamedResponse> _send(
    String method,
    Uri uri, {
    required Map<String, String> headers,
    List<int>? bodyBytes,
  }) async {
    _validateHttpsBase(uri);
    final req = http.Request(method, uri);
    req.headers.addAll(headers);
    if (bodyBytes != null) {
      req.bodyBytes = bodyBytes;
    }
    return _client.send(req).timeout(const Duration(seconds: 20));
  }

  void _throwIfAuthError(int code) {
    if (code == 401 || code == 403) {
      throw WebDavException(
        appL10n.svcDav3,
        statusCode: code,
      );
    }
  }

  Future<void> testConnection(WebDavConfig config, String password) async {
    final baseUri = Uri.parse(config.normalizedBaseUrl);
    _validateHttpsBase(baseUri);
    final resp = await _send(
      'PROPFIND',
      baseUri,
      headers: {
        ..._authHeaders(config, password),
        'Depth': '0',
      },
    );
    await resp.stream.drain<void>();
    _throwIfAuthError(resp.statusCode);
    if (resp.statusCode != 207 &&
        resp.statusCode != 200 &&
        resp.statusCode != 204) {
      throw WebDavException(appL10n.svcDav4, statusCode: resp.statusCode);
    }
  }

  Future<void> ensureRemoteDirectory(
    WebDavConfig config,
    String password,
  ) async {
    final dir = config.normalizedRemoteDir;
    if (dir.isEmpty) return;

    var current = Uri.parse(config.normalizedBaseUrl);
    _validateHttpsBase(current);
    for (final segment in dir.split('/').where((s) => s.isNotEmpty)) {
      current = current.resolve('${Uri.encodeComponent(segment)}/');
      final check = await _send(
        'PROPFIND',
        current,
        headers: {
          ..._authHeaders(config, password),
          'Depth': '0',
        },
      );
      await check.stream.drain<void>();
      _throwIfAuthError(check.statusCode);
      if (check.statusCode == 207 || check.statusCode == 200) continue;

      final mk = await _send(
        'MKCOL',
        current,
        headers: _authHeaders(config, password),
      );
      await mk.stream.drain<void>();
      _throwIfAuthError(mk.statusCode);
      if (mk.statusCode != 201 &&
          mk.statusCode != 200 &&
          mk.statusCode != 204 &&
          mk.statusCode != 405 &&
          mk.statusCode != 301) {
        throw WebDavException(appL10n.svcDav5, statusCode: mk.statusCode);
      }
    }
  }

  Future<List<WebDavRemoteFile>> listBackups(
    WebDavConfig config,
    String password,
  ) async {
    await ensureRemoteDirectory(config, password);
    final dirUri = _directoryUri(config);
    final resp = await _send(
      'PROPFIND',
      dirUri,
      headers: {
        ..._authHeaders(config, password),
        'Depth': '1',
        'Content-Type': 'application/xml; charset=utf-8',
      },
      bodyBytes: utf8.encode(
        '<?xml version="1.0" encoding="utf-8"?>'
        '<D:propfind xmlns:D="DAV:"><D:prop>'
        '<D:displayname/><D:getcontentlength/><D:getlastmodified/>'
        '</D:prop></D:propfind>',
      ),
    );
    final xmlText = await resp.stream.bytesToString();
    _throwIfAuthError(resp.statusCode);
    if (resp.statusCode != 207 && resp.statusCode != 200) {
      throw WebDavException(appL10n.svcDav6, statusCode: resp.statusCode);
    }
    return parsePropfindXml(xmlText);
  }

  /// Parses namespace-prefixed WebDAV `207 Multi-Status` XML responses into `.jjyybackup` entries.
  static List<WebDavRemoteFile> parsePropfindXml(String xmlText) {
    final responseRegex = RegExp(
      r'<(?:\w+:)?response\b[^>]*>([\s\S]*?)</(?:\w+:)?response>',
      caseSensitive: false,
    );
    String? extractTag(String block, String localName) {
      final m = RegExp(
        '<([\\w-]+:)?$localName\\b[^>]*>([\\s\\S]*?)</(?:\\w+:)?$localName>',
        caseSensitive: false,
      ).firstMatch(block);
      return m?.group(2)?.trim();
    }

    final files = <WebDavRemoteFile>[];
    for (final m in responseRegex.allMatches(xmlText)) {
      final block = m.group(1) ?? '';
      final href = extractTag(block, 'href') ?? '';
      if (href.isEmpty || href.endsWith('/')) continue;
      final decodedHref = Uri.decodeFull(href);
      final name = decodedHref.split('/').last;
      if (!name.endsWith('.jjyybackup')) continue;

      final lenRaw = extractTag(block, 'getcontentlength') ?? '';
      final sizeBytes = int.tryParse(lenRaw) ?? 0;
      final lastMod = extractTag(block, 'getlastmodified') ?? '';
      files.add(
        WebDavRemoteFile(
          name: name,
          href: href,
          sizeBytes: sizeBytes,
          lastModified: lastMod,
        ),
      );
    }
    files.sort((a, b) => b.name.compareTo(a.name));
    return files;
  }

  Future<void> uploadBackup({
    required WebDavConfig config,
    required String password,
    required String fileName,
    required Uint8List bytes,
  }) async {
    await ensureRemoteDirectory(config, password);
    final target = _fileUri(config, fileName);
    final resp = await _send(
      'PUT',
      target,
      headers: {
        ..._authHeaders(config, password),
        'Content-Type': 'application/json; charset=utf-8',
      },
      bodyBytes: bytes,
    );
    await resp.stream.drain<void>();
    _throwIfAuthError(resp.statusCode);
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw WebDavException(appL10n.svcDav7, statusCode: resp.statusCode);
    }
  }

  Future<Uint8List> downloadBackup({
    required WebDavConfig config,
    required String password,
    required String hrefOrName,
  }) async {
    final target = _fileUri(config, hrefOrName);
    final resp = await _send(
      'GET',
      target,
      headers: _authHeaders(config, password),
    );
    final bytes = await resp.stream.toBytes();
    _throwIfAuthError(resp.statusCode);
    if (resp.statusCode != 200) {
      throw WebDavException(appL10n.svcDav8, statusCode: resp.statusCode);
    }
    return bytes;
  }

  Future<void> deleteBackup({
    required WebDavConfig config,
    required String password,
    required String hrefOrName,
  }) async {
    final target = _fileUri(config, hrefOrName);
    final resp = await _send(
      'DELETE',
      target,
      headers: _authHeaders(config, password),
    );
    await resp.stream.drain<void>();
    _throwIfAuthError(resp.statusCode);
    if (resp.statusCode != 200 &&
        resp.statusCode != 204 &&
        resp.statusCode != 202) {
      throw WebDavException(appL10n.svcDav9, statusCode: resp.statusCode);
    }
  }
}
