import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/l10n.dart';
import 'body_timeout.dart';

/// How the cloud drive's own web page identifies itself to the server.
///
/// Read from the page's public script instead of being written into this
/// repository, so it also follows the school's upgrades.
class PanClientConfig {
  const PanClientConfig({
    required this.appId,
    required this.appSecret,
    required this.appType,
    required this.appVersion,
    required this.serverKey,
  });

  final String appId;
  final String appSecret;
  final int appType;
  final String appVersion;

  /// RSA public key that protects the sign-in request.
  final String serverKey;

  static final Uri siteUri = Uri.parse('http://pan.njust.edu.cn/');
  static const String _prefKey = 'jjyy_pan_client_v1';
  static const Duration _timeout = Duration(seconds: 25);

  /// Finds the settings in [script], or null when they are not all there yet.
  static PanClientConfig? parse(String script) {
    String? value(String name) =>
        RegExp('\\.$name="([^"]+)"').firstMatch(script)?.group(1);
    final appId = value('AppId');
    final appSecret = value('AppSecret');
    final appVersion = value('AppVersion');
    final serverKey = value('AppServerKey');
    final appType =
        RegExp(r'\.AppType=(\d+)').firstMatch(script)?.group(1);
    if (appId == null ||
        appSecret == null ||
        appVersion == null ||
        serverKey == null ||
        appType == null) {
      return null;
    }
    return PanClientConfig(
      appId: appId,
      appSecret: appSecret,
      appType: int.parse(appType),
      appVersion: appVersion,
      serverKey: serverKey,
    );
  }

  static Future<PanClientConfig> load(
    http.Client client, {
    bool refresh = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (!refresh) {
      final cached = _decode(prefs.getString(_prefKey));
      if (cached != null) return cached;
    }
    final fetched = await _fetch(client);
    await prefs.setString(_prefKey, jsonEncode(fetched._toJson()));
    return fetched;
  }

  static Future<PanClientConfig> _fetch(http.Client client) async {
    final index = await readResponse(
      await client.send(http.Request('GET', siteUri)).timeout(_timeout),
      _timeout,
    );
    final script = RegExp(r'src="([^"]*\bmain\.[0-9a-z]+\.js)"')
        .firstMatch(index.body)
        ?.group(1);
    if (index.statusCode != 200 || script == null) {
      throw FormatException(appL10n.panConfigMissing);
    }
    final response = await client
        .send(http.Request('GET', siteUri.resolve(script)))
        .timeout(_timeout);
    final config = await _scan(response.stream);
    if (config == null) throw FormatException(appL10n.panConfigMissing);
    return config;
  }

  /// Reads the 6 MB script only as far as the settings.
  static Future<PanClientConfig?> _scan(Stream<List<int>> stream) async {
    final text = StringBuffer();
    final parts = StreamIterator(stream);
    try {
      while (await parts.moveNext().timeout(_timeout)) {
        final chunk = latin1.decode(parts.current);
        text.write(chunk);
        // The settings block ends with the server key.
        if (!chunk.contains('"')) continue;
        final all = text.toString();
        final start = all.indexOf('.AppId="');
        if (start < 0) {
          // Keep only a tail that may hold the start of the block.
          if (all.length > _overlap) {
            text
              ..clear()
              ..write(all.substring(all.length - _overlap));
          }
          continue;
        }
        final config = parse(all.substring(start));
        if (config != null) return config;
      }
    } finally {
      unawaited(parts.cancel());
    }
    return null;
  }

  static const int _overlap = 64;

  Map<String, dynamic> _toJson() => {
        'id': appId,
        'secret': appSecret,
        'type': appType,
        'version': appVersion,
        'key': serverKey,
      };

  static PanClientConfig? _decode(String? raw) {
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return PanClientConfig(
        appId: json['id'] as String,
        appSecret: json['secret'] as String,
        appType: json['type'] as int,
        appVersion: json['version'] as String,
        serverKey: json['key'] as String,
      );
    } catch (_) {
      return null;
    }
  }
}
