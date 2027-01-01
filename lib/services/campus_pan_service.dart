import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:pointycastle/asn1.dart';
import 'package:pointycastle/export.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/l10n.dart';
import '../models/campus_pan_models.dart';
import 'body_timeout.dart';
import 'campus_pan_client_config.dart';
import 'njust_session.dart';

/// The cloud drive answered with an error code.
class PanApiException implements Exception {
  const PanApiException(this.code, this.message);

  final int code;
  final String message;

  /// The server no longer accepts the client version we present.
  bool get isClientRejected => code == CampusPanService.clientRejectedCode;

  @override
  String toString() => message;
}

/// CAS accepted the student, but the drive did not let them in. Most likely
/// they never opened an account there.
class PanAccountRefusedException implements Exception {
  const PanAccountRefusedException(this.message);

  /// The drive's own words; empty when it gave none.
  final String message;

  /// Whether the drive says outright that there is no such account.
  bool get isUnregistered =>
      _noAccount.hasMatch(message) && !_aboutTicket.hasMatch(message);

  static final _noAccount = RegExp(
    '不存在|未注册|没有注册|未开通|没有开通|未激活|not exist|not registered',
    caseSensitive: false,
  );
  static final _aboutTicket = RegExp('ticket|票据', caseSensitive: false);

  @override
  String toString() => message;
}

class _PanCredentials {
  const _PanCredentials(this.accessKey, this.secretKey);

  final String accessKey;
  final String secretKey;
}

/// Read-only access to the student's own files in the campus cloud drive
/// (pan.njust.edu.cn), signed in through the existing CAS session.
///
/// The drive only speaks plain HTTP. Its keys stay in memory.
class CampusPanService {
  CampusPanService(
    this.session, {
    http.Client? client,
    Random? random,
    DateTime Function()? now,
  })  : _client = client ?? http.Client(),
        _random = random ?? Random.secure(),
        _now = now ?? DateTime.now;

  final NjustSession session;
  final http.Client _client;
  final Random _random;
  final DateTime Function() _now;

  static const int rootFolderId = 0;
  static const int pageSize = 50;
  static const int clientRejectedCode = 403014;

  /// Codes after which the drive's own page signs in again.
  static const Set<int> _signInCodes = {
    400100, 403001, 403002, 403010, 403011, 403102, //
  };

  /// Codes about the request itself, which say nothing about the account.
  static const Set<int> _badRequestCodes = {403002, 403010, 403011};

  /// Where the school lets students open an account for the drive.
  static final Uri activationUri = Uri.parse(
    'https://ehall.njust.edu.cn/xgfw/sys/pubwpzcapp/index.do'
    '?EMAP_LANG=zh#/wpzc',
  );
  static const String _api = 'http://pan.njust.edu.cn:8081/v3.php';
  static const String _service = '$_api/Cassso/beautify';
  static const String _deviceKey = 'jjyy_pan_device_v1';
  static const Duration _timeout = Duration(seconds: 25);
  static const Duration _linkLifetime = Duration(hours: 1);

  /// The CAS page for the drive. Its own link uses http for this page, which
  /// would send the CAS cookies over an unencrypted connection. Only for use
  /// with [session]: browsers follow CAS back to an address that cannot load.
  @visibleForTesting
  static final Uri signInUri = Uri.parse(
    'https://ids.njust.edu.cn/authserver/login'
    '?service=${Uri.encodeComponent(_service)}',
  );

  PanClientConfig? _config;
  _PanCredentials? _credentials;
  String? _deviceId;

  /// Forgets the drive's keys, for example after another account signed in.
  void resetSession() => _credentials = null;

  void close() => _client.close();

  Future<PanFolderPage> listFolder(int folderId, {int offset = 0}) async {
    final content = await _authorized(
      () => _signedGet('/file/list', {
        'R': '${_random.nextInt(1000000)}',
        'Limit': '$pageSize',
        'Offset': '$offset',
        'FileId': '$folderId',
        'Order': '0',
        'Sort': '0',
      }),
    );
    if (content is! Map<String, dynamic>) {
      throw FormatException(appL10n.panBadResponse);
    }
    return PanFolderPage.fromJson(content);
  }

  /// A temporary link to the file. It contains the access key, so it must not
  /// be shown or logged.
  Future<Uri> createDownloadUri(int fileId) =>
      _authorized(() async => _presign(fileId));

  /// Runs [action] signed in, signing in again once when the keys expired and
  /// rereading the client settings once when the server rejects them.
  Future<T> _authorized<T>(Future<T> Function() action) async {
    var renewed = false;
    var refreshed = false;
    while (true) {
      try {
        _config ??= await PanClientConfig.load(_client);
        if (_credentials == null) {
          renewed = true;
          await _signInWithRetry();
        }
        return await action();
      } on PanApiException catch (e) {
        if (e.isClientRejected && !refreshed) {
          refreshed = true;
          _config = await PanClientConfig.load(_client, refresh: true);
        } else if (_signInCodes.contains(e.code) && !renewed) {
          _credentials = null;
        } else {
          rethrow;
        }
      }
    }
  }

  /// A refusal can also be a passing failure, so it counts only the second
  /// time, unless the drive says that there is no account.
  Future<void> _signInWithRetry() async {
    try {
      await _signIn();
    } on PanAccountRefusedException catch (e) {
      if (e.isUnregistered) rethrow;
      await _signIn();
    }
  }

  Future<void> _signIn() async {
    final result = await session.getResponse(signInUri, bypassWebVpn: true);
    if (result.errorPageStatus case final status?) {
      throw PanApiException(status, appL10n.schoolSiteHttpError(status));
    }
    final ticket = ticketFrom(result.finalUri);
    if (ticket == null) {
      if (result.finalUri.host == PanClientConfig.siteUri.host) {
        session.log.warn('PAN', '统一认证已通过，但云盘没有给出登录票据');
        throw const PanAccountRefusedException('');
      }
      session.log.warn('PAN', '未取得云盘登录票据，需要重新登录统一认证');
      throw IdsLoginException(appL10n.panSignInExpired);
    }
    final config = _config!;
    final deviceId = await _loadDeviceId();
    final aesKey = _randomText(16);
    final aesIv = _randomText(16);
    final reply = await _sendSignIn(
      http.Request(
        'POST',
        Uri.parse(
          '$_api/account/login?ticket=${Uri.encodeQueryComponent(ticket)}'
          '&service=${Uri.encodeQueryComponent(_service)}',
        ),
      )
        ..headers.addAll({
          ..._clientHeaders(config, deviceId),
          'Content-Type': 'application/json',
        })
        ..body = jsonEncode({
          // The page sends these placeholders for a CAS sign-in.
          'Captcha': '11',
          'CC': '11',
          'Data': Uri.encodeComponent(
            _rsaEncrypt(
              config.serverKey,
              jsonEncode({'K': aesKey, 'I': aesIv}),
            ),
          ),
          'Info': Uri.encodeComponent(
            base64Encode(
              _aes(
                true,
                aesKey,
                aesIv,
                utf8.encode(
                  jsonEncode({
                    'U': 'undefined',
                    'P': 'undefined',
                    'DevInfo': {
                      'Info': <String, String>{},
                      'Name': 'web',
                      'Type': config.appType,
                      'Verification': _hmac(deviceId, config.appSecret),
                      'AppId': config.appId,
                    },
                  }),
                ),
              ),
            ),
          ),
          'RememberMe': '0',
        }),
    );
    final encrypted = reply is Map<String, dynamic> ? reply['Data'] : null;
    if (encrypted is! String) throw FormatException(appL10n.panBadResponse);
    final data = jsonDecode(
      utf8.decode(_aes(false, aesKey, aesIv, base64Decode(encrypted))),
    ) as Map<String, dynamic>;
    final accessKey = data['AccessKey'];
    final secretKey = data['SecretKey'];
    if (accessKey is! String || secretKey is! String) {
      throw FormatException(appL10n.panBadResponse);
    }
    _credentials = _PanCredentials(accessKey, secretKey);
    session.log.info('PAN', '云盘登录成功');
  }

  /// The ticket the drive hands to its page: `/#/loginTransfer?ticket=…`.
  @visibleForTesting
  static String? ticketFrom(Uri uri) {
    if (uri.host.toLowerCase() != PanClientConfig.siteUri.host) return null;
    final query = uri.fragment.indexOf('?');
    if (query < 0) return null;
    final ticket =
        Uri.splitQueryString(uri.fragment.substring(query + 1))['ticket'];
    return ticket == null || ticket.isEmpty || ticket == 'empty'
        ? null
        : ticket;
  }

  Map<String, String> _clientHeaders(PanClientConfig config, String deviceId) =>
      {
        'S-Aid': config.appId,
        'S-Cid': deviceId,
        'S-Ver': '${config.appVersion}:${config.appType}',
        'Accept-Language': 'zh-CN',
      };

  Future<Object?> _signedGet(String path, Map<String, String> query) async {
    final config = _config!;
    final keys = _credentials!;
    final target = '$path?${Uri(queryParameters: query).query}';
    final signed = {
      ..._clientHeaders(config, await _loadDeviceId()),
      'S-Content-Md5': crypto.md5.convert(utf8.encode('{}')).toString(),
      'S-Date': _httpDate(),
    };
    final names = signed.keys.where((k) => k.startsWith('S-')).toList()..sort();
    final signature = _hmac(
      ['GET', for (final name in names) signed[name], target].join(r'$'),
      '${keys.secretKey}${config.appSecret}',
    );
    return _send(
      http.Request('GET', Uri.parse('$_api$target'))
        ..headers.addAll({
          ...signed,
          'Authorization': '${keys.accessKey}:$signature',
        }),
    );
  }

  Future<Uri> _presign(int fileId) async {
    const path = '/download/file';
    final config = _config!;
    final keys = _credentials!;
    final policy = base64Encode(
      utf8.encode(
        jsonEncode({
          'Ep': _linkLifetime.inSeconds,
          'Aat': -1,
          'Date': _httpDate(),
          'Aid': config.appId,
          'AK': keys.accessKey,
          'Cid': await _loadDeviceId(),
        }),
      ),
    );
    final signature = _hmac(
      [path, '$fileId', policy].join(r'$'),
      '${keys.secretKey}${config.appSecret}',
    );
    return Uri.parse(
      '$_api$path?FileId=$fileId&Policy=${Uri.encodeComponent(policy)}'
      '&Signature=$signature',
    );
  }

  Future<Object?> _sendSignIn(http.Request request) async {
    try {
      return await _send(request);
    } on PanApiException catch (e) {
      final isAboutAccount = e.code < 500000 &&
          !e.isClientRejected &&
          !_badRequestCodes.contains(e.code);
      if (!isAboutAccount) rethrow;
      throw PanAccountRefusedException(e.message);
    }
  }

  /// Returns the `Content` of a successful reply.
  Future<Object?> _send(http.Request request) async {
    final response = await readResponse(
      await _client.send(request).timeout(_timeout),
      _timeout,
    );
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw FormatException(appL10n.panHttpError(response.statusCode));
    }
    final code = json is Map<String, dynamic> ? json['Code'] : null;
    if (json is! Map<String, dynamic> || code is! int) {
      throw FormatException(appL10n.panHttpError(response.statusCode));
    }
    if (code >= 400000) {
      session.log.warn('PAN', '云盘返回错误 $code (${request.url.path})');
      final message = '${json['DisplayMsg'] ?? json['Message'] ?? ''}'.trim();
      throw PanApiException(code, message.isEmpty ? '$code' : message);
    }
    return json['Content'];
  }

  /// A random ID for this installation, so that the drive's device list does
  /// not grow with every visit.
  Future<String> _loadDeviceId() async {
    if (_deviceId case final id?) return id;
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_deviceKey);
    if (id == null) {
      final hex = [
        for (var i = 0; i < 16; i++)
          _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ].join();
      id = '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
          '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
          '${hex.substring(20)}';
      await prefs.setString(_deviceKey, id);
    }
    return _deviceId = id;
  }

  String _httpDate() => DateFormat("EEE, dd MMM yyyy HH:mm:ss 'GMT'", 'en_US')
      .format(_now().toUtc());

  String _randomText(int length) {
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    return [
      for (var i = 0; i < length; i++) chars[_random.nextInt(chars.length)],
    ].join();
  }

  static String _hmac(String message, String key) =>
      crypto.Hmac(crypto.sha1, utf8.encode(key))
          .convert(utf8.encode(message))
          .toString();

  static Uint8List _aes(bool encrypt, String key, String iv, List<int> input) {
    final cipher = PaddedBlockCipherImpl(
      PKCS7Padding(),
      CBCBlockCipher(AESEngine()),
    )..init(
        encrypt,
        PaddedBlockCipherParameters<ParametersWithIV<KeyParameter>, Null>(
          ParametersWithIV(
            KeyParameter(utf8.encode(key)),
            utf8.encode(iv),
          ),
          null,
        ),
      );
    return cipher.process(Uint8List.fromList(input));
  }

  String _rsaEncrypt(String pem, String text) {
    final der = base64Decode(
      pem.replaceAll(RegExp(r'-----[^-]+-----|\\[nr]|\s'), ''),
    );
    final outer = ASN1Parser(der).nextObject() as ASN1Sequence;
    final bits = outer.elements![1] as ASN1BitString;
    final numbers = ASN1Parser(Uint8List.fromList(bits.stringValues!))
        .nextObject() as ASN1Sequence;
    final key = RSAPublicKey(
      (numbers.elements![0] as ASN1Integer).integer!,
      (numbers.elements![1] as ASN1Integer).integer!,
    );
    final seed = Uint8List.fromList(
      [for (var i = 0; i < 32; i++) _random.nextInt(256)],
    );
    final cipher = PKCS1Encoding(RSAEngine())
      ..init(
        true,
        ParametersWithRandom(
          PublicKeyParameter<RSAPublicKey>(key),
          FortunaRandom()..seed(KeyParameter(seed)),
        ),
      );
    return base64Encode(cipher.process(utf8.encode(text)));
  }
}
