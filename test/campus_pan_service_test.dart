import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:njust_schedule/services/campus_pan_client_config.dart';
import 'package:njust_schedule/services/campus_pan_service.dart';
import 'package:njust_schedule/services/diagnostic_log.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:pointycastle/asn1.dart';
import 'package:pointycastle/export.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _appSecret = 'test-app-secret';
const _accessKey = 'test-access';
const _secretKey = 'test-secret';

final AsymmetricKeyPair<PublicKey, PrivateKey> _keys = () {
  final random = FortunaRandom()
    ..seed(KeyParameter(Uint8List.fromList(List.filled(32, 7))));
  return (RSAKeyGenerator()
        ..init(
          ParametersWithRandom(
            RSAKeyGeneratorParameters(BigInt.from(65537), 1024, 32),
            random,
          ),
        ))
      .generateKeyPair();
}();

String _publicPem() {
  final key = _keys.publicKey as RSAPublicKey;
  final numbers = ASN1Sequence(
    elements: [ASN1Integer(key.modulus), ASN1Integer(key.exponent)],
  ).encode();
  final spki = ASN1Sequence(
    elements: [
      ASN1Sequence(
        elements: [
          ASN1ObjectIdentifier.fromName('rsaEncryption'),
          ASN1Null(),
        ],
      ),
      ASN1BitString(stringValues: numbers),
    ],
  ).encode();
  return '-----BEGIN PUBLIC KEY-----${base64Encode(spki)}'
      '-----END PUBLIC KEY-----';
}

Uint8List _aes(bool encrypt, String key, String iv, List<int> input) =>
    (PaddedBlockCipherImpl(PKCS7Padding(), CBCBlockCipher(AESEngine()))
          ..init(
            encrypt,
            PaddedBlockCipherParameters<ParametersWithIV<KeyParameter>, Null>(
              ParametersWithIV(
                KeyParameter(utf8.encode(key)),
                utf8.encode(iv),
              ),
              null,
            ),
          ))
        .process(Uint8List.fromList(input));

String _hmac(String text) => crypto.Hmac(
      crypto.sha1,
      utf8.encode('$_secretKey$_appSecret'),
    ).convert(utf8.encode(text)).toString();

/// Behaves like pan.njust.edu.cn, including its checks.
class _FakePan {
  String version = '6.1.9';
  bool casSignedIn = true;

  /// The school's gateway sends the sign-in to its own error page.
  bool isDown = false;
  int logins = 0;
  int scriptLoads = 0;
  bool keysExpired = false;
  int? listError;
  (int, String)? loginError;
  bool loginErrorOnce = false;
  bool givesTicket = true;
  final loginBodies = <Map<String, dynamic>>[];
  final devices = <String?>{};
  final urls = <Uri>[];

  late final http.Client client = MockClient(_handle);

  http.Response _json(int code, Object? content, [String message = 'ok']) =>
      http.Response.bytes(
        utf8.encode(
          jsonEncode({'Code': code, 'Content': content, 'DisplayMsg': message}),
        ),
        200,
      );

  Future<http.Response> _handle(http.Request request) async {
    final url = request.url;
    urls.add(url);
    if (url.host == 'ids.njust.edu.cn') {
      if (!casSignedIn) return http.Response('<form id="pwdFromId">', 200);
      // Over https, CAS also turns the return address into https.
      final service = url.queryParameters['service']!
          .replaceFirst('http://', '${url.scheme}://');
      return http.Response('', 302, headers: {
        'location': '$service?ticket=ST-raw',
      });
    }
    if (url.host == 'pan.njust.edu.cn' && url.scheme == 'https') {
      throw const HandshakeException('the drive only speaks http');
    }
    if (url.port != 8081) {
      if (url.path == '/') {
        return http.Response(
          '<script src="frontend/main.0a1b.js"></script>',
          200,
        );
      }
      scriptLoads++;
      return http.Response(
        '${'x="y";' * 40000}e.AppId="app",e.AppSecret="$_appSecret",'
        'e.AppType=1,e.AppVersion="$version",e.AppServerKey="${_publicPem()}",'
        'e.HiddenLangIdx=2',
        200,
      );
    }
    switch (url.path) {
      case '/v3.php/Cassso/beautify' when isDown:
        return http.Response('', 302, headers: {
          'location': 'https://error.njust.edu.cn/errorpage/errorTips502.html',
        });
      case '/v3.php/Cassso/beautify':
        return http.Response('', 302, headers: {
          'location': 'http://pan.njust.edu.cn/#/loginTransfer'
              '?ticket=${givesTicket ? 'ST-1' : 'empty'}&service=http://pan.njust.edu.cn:8081/x',
        });
      case '/v3.php/account/login':
        return _login(request);
      case '/v3.php/file/list':
        return _list(request);
    }
    return http.Response('not found', 404);
  }

  http.Response _login(http.Request request) {
    if (request.headers['S-Ver'] != '$version:1') {
      return _json(403014, null, 'banned');
    }
    expect(request.url.queryParameters['ticket'], 'ST-1');
    logins++;
    if (loginError case (final code, final message)?) {
      if (loginErrorOnce) loginError = null;
      return _json(code, null, message);
    }
    keysExpired = false;
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    final rsa = PKCS1Encoding(RSAEngine())
      ..init(false, PrivateKeyParameter<RSAPrivateKey>(
        _keys.privateKey as RSAPrivateKey,
      ));
    final aes = jsonDecode(
      utf8.decode(
        rsa.process(base64Decode(Uri.decodeComponent(body['Data'] as String))),
      ),
    ) as Map<String, dynamic>;
    final key = aes['K'] as String;
    final iv = aes['I'] as String;
    loginBodies.add(
      jsonDecode(
        utf8.decode(
          _aes(
            false,
            key,
            iv,
            base64Decode(Uri.decodeComponent(body['Info'] as String)),
          ),
        ),
      ) as Map<String, dynamic>,
    );
    return _json(200000, {
      'Data': base64Encode(
        _aes(
          true,
          key,
          iv,
          utf8.encode(
            jsonEncode({'AccessKey': _accessKey, 'SecretKey': _secretKey}),
          ),
        ),
      ),
    });
  }

  http.Response _list(http.Request request) {
    final headers = request.headers;
    if (headers['S-Ver'] != '$version:1') return _json(403014, null, 'banned');
    if (listError case final code?) return _json(code, null, '拒绝访问');
    if (keysExpired) return _json(403002, null, 'expired');
    devices.add(headers['S-Cid']);
    // The order the real page uses, checked against its own requests.
    final signed = [
      'GET',
      headers['S-Aid'],
      headers['S-Cid'],
      headers['S-Content-Md5'],
      headers['S-Date'],
      headers['S-Ver'],
      '/file/list?${request.url.query}',
    ].join(r'$');
    expect(headers['Authorization'], '$_accessKey:${_hmac(signed)}');
    expect(headers['S-Date'], matches(r'^\w{3}, \d\d \w{3} \d{4} [\d:]{8} GMT$'));
    return _json(200000, {
      'TotalCount': 2,
      'List': [
        {
          'Id': 5,
          'FileName': '资料',
          'FileType': 1,
          'FileSize': 0,
          'LastModifyTime': 1700000000,
          'CanDownload': true,
        },
        {
          'Id': 6,
          'FileName': 'a.pdf',
          'FileType': 0,
          'FileSize': 2048,
          'LastModifyTime': 1700000000,
          'CanDownload': false,
        },
      ],
    });
  }
}

void main() {
  late _FakePan pan;
  late NjustSession session;
  late CampusPanService service;

  CampusPanService create() =>
      CampusPanService(session, client: pan.client);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    pan = _FakePan();
    session = NjustSession(client: pan.client);
    service = create();
  });

  test('signs in through CAS and lists a folder with valid signatures',
      () async {
    final page = await service.listFolder(CampusPanService.rootFolderId);

    expect(page.total, 2);
    expect(page.entries.first.isFolder, isTrue);
    expect(page.entries.last.name, 'a.pdf');
    expect(page.entries.last.isFolder, isFalse);
    expect(page.entries.last.canDownload, isFalse);
    expect(
      page.entries.last.modifiedAt,
      DateTime.fromMillisecondsSinceEpoch(1700000000000),
    );
    expect(pan.logins, 1);
    expect((pan.loginBodies.single['DevInfo'] as Map)['Name'], 'web');
  });

  test('the CAS page is requested over https', () async {
    await service.listFolder(0);
    final cas = pan.urls.where((u) => u.host == 'ids.njust.edu.cn');
    expect(cas.map((u) => u.scheme), everyElement('https'));
  });

  test('keeps the keys for later requests and the device across visits',
      () async {
    await service.listFolder(0);
    await service.listFolder(5, offset: 50);
    await create().listFolder(0);

    expect(pan.logins, 2);
    expect(pan.scriptLoads, 1);
    expect(pan.devices, hasLength(1));
    final prefs = await SharedPreferences.getInstance();
    final stored = [for (final key in prefs.getKeys()) '${prefs.get(key)}'];
    expect(stored.join(), isNot(contains(_accessKey)));
    expect(stored.join(), isNot(contains(_secretKey)));
  });

  test('signs in again once when the keys expired', () async {
    await service.listFolder(0);
    pan.keysExpired = true;
    await service.listFolder(0);
    expect(pan.logins, 2);
  });

  test('a refused folder does not sign in forever', () async {
    await service.listFolder(0);
    pan.listError = 403001;
    await expectLater(
      service.listFolder(9),
      throwsA(isA<PanApiException>().having((e) => e.code, 'code', 403001)),
    );
    expect(pan.logins, 2);
  });

  test('rereads the client settings after the drive was upgraded', () async {
    await service.listFolder(0);
    pan.version = '6.2.0';
    await service.listFolder(0);
    expect(pan.scriptLoads, 2);
  });

  test('gives up when the drive keeps rejecting the client', () async {
    pan.listError = CampusPanService.clientRejectedCode;
    await expectLater(
      service.listFolder(0),
      throwsA(
        isA<PanApiException>()
            .having((e) => e.isClientRejected, 'rejected', isTrue),
      ),
    );
    expect(pan.scriptLoads, 2);
  });

  test('asks for a campus sign-in when CAS has expired', () async {
    pan.casSignedIn = false;
    await expectLater(
      service.listFolder(0),
      throwsA(isA<IdsLoginException>()),
    );
    expect(pan.logins, 0);
  });

  test('an outage is no expired sign-in', () async {
    pan.isDown = true;
    await expectLater(
      service.listFolder(0),
      throwsA(
        isA<PanApiException>()
            .having((e) => e.message, 'message', contains('502')),
      ),
    );
    expect(pan.logins, 0);
  });

  for (final (code, message, isUnregistered) in [
    (404001, '用户不存在', true),
    (403102, '用户未激活', true),
    (400100, '登录失败', false),
    (400000, 'ticket 不存在', false),
  ]) {
    test('an account the drive refuses does not sign in forever ($message)',
        () async {
      pan.loginError = (code, message);
      await expectLater(
        service.listFolder(0),
        throwsA(
          isA<PanAccountRefusedException>()
              .having((e) => e.isUnregistered, 'unregistered', isUnregistered),
        ),
      );
      expect(pan.logins, isUnregistered ? 1 : 2);
    });
  }

  test('a passing sign-in failure does not bother registered students',
      () async {
    pan
      ..loginError = (400100, '登录失败')
      ..loginErrorOnce = true;
    expect((await service.listFolder(0)).entries, hasLength(2));
    expect(pan.logins, 2);
  });

  test('signed in at CAS but no ticket means the drive refuses', () async {
    pan.givesTicket = false;
    await expectLater(
      service.listFolder(0),
      throwsA(isA<PanAccountRefusedException>()),
    );
  });

  test('server and signature errors say nothing about the account', () async {
    for (final code in [500001, 403002]) {
      pan.loginError = (code, '用户不存在');
      await expectLater(service.listFolder(0), throwsA(isA<PanApiException>()));
    }
    expect(pan.logins, 2);
  });

  test('the activation page is opened without anyone\'s identifiers', () {
    expect(CampusPanService.activationUri.queryParameters.keys, ['EMAP_LANG']);
  });

  test('download links carry a valid signature', () async {
    final uri = await service.createDownloadUri(6);
    final policy = uri.queryParameters['Policy']!;
    expect(uri.path, '/v3.php/download/file');
    expect(
      uri.queryParameters['Signature'],
      _hmac('/download/file\$6\$$policy'),
    );
    final fields = jsonDecode(utf8.decode(base64Decode(policy))) as Map;
    expect(fields['AK'], _accessKey);
    expect(fields['Aid'], 'app');
  });

  test('the diagnostic log hides download links and signatures', () {
    final text = DiagnosticLog.sanitize(
      'uri=http://pan/download/file?FileId=6&Policy=QUJD%3D&Signature=abc123 '
      'Authorization: test-access:abc123',
    );
    expect(text, isNot(contains('QUJD')));
    expect(text, isNot(contains('abc123')));
    expect(text, isNot(contains('test-access')));
  });

  test('ticketFrom ignores other hosts and empty tickets', () {
    String? ticket(String url) => CampusPanService.ticketFrom(Uri.parse(url));
    expect(ticket('http://pan.njust.edu.cn/#/loginTransfer?ticket=ST-1'), 'ST-1');
    expect(ticket('http://pan.njust.edu.cn/#/loginTransfer?ticket=empty'), isNull);
    expect(ticket('http://evil.example/#/loginTransfer?ticket=ST-1'), isNull);
    expect(ticket('https://ids.njust.edu.cn/authserver/login'), isNull);
  });

  test('client settings need every field', () {
    expect(PanClientConfig.parse('e.AppId="a",e.AppSecret="b"'), isNull);
  });
}
