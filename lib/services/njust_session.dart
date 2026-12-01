import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;
import 'package:pointycastle/export.dart';

import 'diagnostic_log.dart';
import 'session_cookie_jar.dart';
import 'webvpn_service.dart';

class IdsLoginException implements Exception {
  const IdsLoginException(this.message, {this.needsCaptcha = false});

  final String message;
  final bool needsCaptcha;

  @override
  String toString() => message;
}

@visibleForTesting
class PreparedIdsForm {
  const PreparedIdsForm({
    required this.actionUri,
    required this.hiddenFields,
    required this.salt,
    required this.captchaVisible,
    this.captchaFieldName = 'captcha',
  });

  final Uri actionUri;
  final Map<String, String> hiddenFields;
  final String salt;
  final bool captchaVisible;
  final String captchaFieldName;
}

/// Manages authenticated HTTP sessions against NJUST IDS CAS & bkjw/WebVPN.
class NjustSession {
  NjustSession({
    SessionCookieJar? cookieJar,
    DiagnosticLog? log,
    http.Client? client,
  })  : cookieJar = cookieJar ?? SessionCookieJar(),
        log = log ?? DiagnosticLog(),
        _client = client ?? http.Client();

  static const String userAgent =
      'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36';
  static final Uri idsLoginBase =
      Uri.parse('https://ids.njust.edu.cn/authserver/login');
  static final Uri jwcSsoService =
      Uri.parse('https://bkjw.njust.edu.cn/njlgdx/indexsso.jsp');
  static final Uri webVpnCasLogin =
      Uri.parse('https://webvpn.njust.edu.cn/login?cas_login=true');

  final SessionCookieJar cookieJar;
  final DiagnosticLog log;
  final http.Client _client;

  bool useWebVpn = false;
  String proxyBaseUrl = '';
  String currentStudentId = '';

  PreparedIdsForm? _pendingForm;
  Uri? _pendingLoginUri;

  static const String _aesChars =
      'ABCDEFGHJKMNPQRSTWXYZabcdefhijkmnprstwxyz2345678';

  void resetPendingLogin() {
    _pendingForm = null;
    _pendingLoginUri = null;
  }

  /// Standard Wisedu (金智) CAS AES-128-CBC password encryption:
  /// Base64(AES_CBC_PKCS7(random(64) + password, key=salt, iv=random(16))).
  static String encryptIdsPassword(
    String password,
    String salt, {
    Random? random,
  }) {
    final trimmedSalt = salt.trim();
    if (trimmedSalt.isEmpty) return password;

    final rng = random ?? Random.secure();
    String randomString(int len) => List.generate(
          len,
          (_) => _aesChars[rng.nextInt(_aesChars.length)],
        ).join();

    final plainText = '${randomString(64)}$password';
    final ivStr = randomString(16);
    final keyBytes = Uint8List.fromList(utf8.encode(trimmedSalt));
    final ivBytes = Uint8List.fromList(utf8.encode(ivStr));
    final inputBytes = Uint8List.fromList(utf8.encode(plainText));

    final cipher = PaddedBlockCipherImpl(
      PKCS7Padding(),
      CBCBlockCipher(AESEngine()),
    )..init(
        true,
        PaddedBlockCipherParameters<ParametersWithIV<KeyParameter>, Null>(
          ParametersWithIV<KeyParameter>(KeyParameter(keyBytes), ivBytes),
          null,
        ),
      );

    final encrypted = cipher.process(inputBytes);
    return base64Encode(encrypted);
  }

  /// Resolves a campus [uri] through WebVPN / proxy settings when enabled.
  Uri resolveTargetUri(Uri uri) {
    final effective = useWebVpn ? WebVpnService.toWebVpnUri(uri) : uri;
    final proxy = proxyBaseUrl.trim();
    if (proxy.isEmpty) return effective;
    final normalizedProxy = proxy.endsWith('/') ? proxy : '$proxy/';
    return Uri.parse(
      '$normalizedProxy?url=${Uri.encodeComponent(effective.toString())}',
    );
  }

  Future<bool> checkNeedCaptcha(String username) async {
    final base = Uri.parse(
      'https://ids.njust.edu.cn/authserver/checkNeedCaptcha.htl?username=${Uri.encodeQueryComponent(username)}&_=${DateTime.now().millisecondsSinceEpoch}',
    );
    try {
      final resp = await sendWithRedirects('GET', base);
      final trimmed = resp.body.trim();
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map) {
          final isNeed = decoded['isNeed'];
          if (isNeed is bool) return isNeed;
          if (isNeed is String) return isNeed.toLowerCase() == 'true';
        } else if (decoded is bool) {
          return decoded;
        }
      } catch (_) {
        // Fall back to plain-text boolean responses from legacy CAS versions.
      }
      return trimmed.toLowerCase() == 'true';
    } catch (e) {
      log.warn('IDS', '检查验证码状态失败: $e');
      return false;
    }
  }

  Future<Uint8List?> fetchCaptcha() async {
    final uri = Uri.parse(
      'https://ids.njust.edu.cn/authserver/getCaptcha.htl?${DateTime.now().millisecondsSinceEpoch}',
    );
    try {
      final resp = await sendWithRedirects('GET', uri);
      if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
        return resp.bodyBytes;
      }
    } catch (e) {
      log.warn('IDS', '获取验证码图片失败: $e');
    }
    return null;
  }

  /// Authenticates against IDS CAS and enters bkjw (via WebVPN if enabled).
  Future<void> login({
    required String username,
    required String password,
    String? captcha,
  }) async {
    final user = username.trim();
    if (user.isEmpty || password.isEmpty) {
      throw const IdsLoginException('请输入学号和密码');
    }

    log.info('IDS', '开始统一身份认证登录 (webvpn=$useWebVpn)');

    final casService = useWebVpn ? webVpnCasLogin : jwcSsoService;
    final loginUri = idsLoginBase.replace(
      queryParameters: {'service': casService.toString()},
    );

    PreparedIdsForm form;
    final canReusePending = _pendingForm != null &&
        _pendingLoginUri == loginUri &&
        !cookieJar.isEmpty;

    if (canReusePending) {
      form = _pendingForm!;
      log.info('IDS', '复用当前认证会话与表单凭证');
    } else {
      if (useWebVpn) {
        // Establish initial WebVPN cookies before requesting IDS CAS.
        await sendWithRedirects('GET', webVpnCasLogin);
      }

      final pageResp = await sendWithRedirects('GET', loginUri);
      if (!pageResp.body.contains('authserver') &&
          (pageResp.body.contains('kbtable') ||
              pageResp.body.contains('xskb_list'))) {
        resetPendingLogin();
        currentStudentId = user;
        log.info('IDS', '已有有效会话，跳过重复登录');
        return;
      }

      form = parseIdsForm(pageResp.body, loginUri);
      _pendingForm = form;
      _pendingLoginUri = loginUri;
    }

    final trimmedCaptcha = captcha?.trim() ?? '';
    final needsCaptcha = form.captchaVisible || await checkNeedCaptcha(user);
    if (needsCaptcha && trimmedCaptcha.isEmpty) {
      throw const IdsLoginException(
        '需要输入图形验证码',
        needsCaptcha: true,
      );
    }

    final encryptedPwd =
        form.salt.isNotEmpty ? encryptIdsPassword(password, form.salt) : password;

    final payload = <String, String>{
      ...form.hiddenFields,
      'username': user,
      'password': encryptedPwd,
      if (trimmedCaptcha.isNotEmpty) form.captchaFieldName: trimmedCaptcha,
    };
    payload.putIfAbsent('cllt', () => 'userNameLogin');
    payload.putIfAbsent('dllt', () => 'generalLogin');
    payload.putIfAbsent('_eventId', () => 'submit');
    payload.putIfAbsent('rmShown', () => '1');

    final postResp = await sendWithRedirects(
      'POST',
      form.actionUri,
      formBody: payload,
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
        'Origin': 'https://ids.njust.edu.cn',
        'Referer': loginUri.toString(),
      },
    );

    final body = postResp.body;
    final stillOnCasPage = body.contains('authserver') &&
        (body.contains('id="pwdFromId"') ||
            body.contains('id="casLoginForm"') ||
            body.contains('showErrorTip') ||
            body.contains('用户名或密码'));

    if (stillOnCasPage) {
      final doc = html_parser.parse(body);
      final msg = _extractCasError(doc) ?? '统一身份认证失败，请检查学号、密码或验证码';

      if (doc.querySelector('#pwdFromId, #casLoginForm, input[name="execution"]') !=
          null) {
        _pendingForm = parseIdsForm(body, loginUri);
        _pendingLoginUri = loginUri;
      } else {
        resetPendingLogin();
      }

      final triggerCaptcha = msg.contains('验证码') ||
          _pendingForm?.captchaVisible == true ||
          await checkNeedCaptcha(user);
      log.error('IDS', msg);
      throw IdsLoginException(msg, needsCaptcha: triggerCaptcha);
    }

    resetPendingLogin();
    if (useWebVpn) {
      await sendWithRedirects('GET', WebVpnService.toWebVpnUri(jwcSsoService));
    }

    currentStudentId = user;
    log.info('IDS', '统一身份认证成功，已建立教务会话');
  }

  Future<String> getHtml(Uri uri) async {
    final target = resolveTargetUri(uri);
    final resp = await sendWithRedirects('GET', target);
    return _decodeBody(resp);
  }

  Future<String> postFormHtml(Uri uri, Map<String, String> fields) async {
    final target = resolveTargetUri(uri);
    final resp = await sendWithRedirects(
      'POST',
      target,
      formBody: fields,
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
    );
    return _decodeBody(resp);
  }

  /// Executes an HTTP request with manual redirect handling so cookies are
  /// preserved across CAS / WebVPN / JWC hops.
  Future<http.Response> sendWithRedirects(
    String method,
    Uri initialUri, {
    Map<String, String>? formBody,
    Map<String, String>? headers,
    int maxRedirects = 10,
  }) async {
    var currentUri = initialUri;
    var currentMethod = method.toUpperCase();
    Map<String, String>? currentForm = formBody;

    for (var hop = 0; hop <= maxRedirects; hop++) {
      final req = http.Request(currentMethod, currentUri)
        ..followRedirects = false;
      req.headers['User-Agent'] = userAgent;
      if (headers != null && hop == 0) {
        req.headers.addAll(headers);
      }
      final cookieHdr = cookieJar.cookieHeaderFor(currentUri);
      if (cookieHdr.isNotEmpty) {
        req.headers['Cookie'] = cookieHdr;
      }
      if (currentMethod == 'POST' && currentForm != null) {
        req.bodyFields = currentForm;
      }

      log.info('HTTP', '$currentMethod $currentUri');
      final streamed = await _client.send(req).timeout(
            const Duration(seconds: 25),
          );
      final resp = await http.Response.fromStream(streamed);
      cookieJar.saveFromResponse(currentUri, resp.headers);

      if (resp.statusCode >= 300 && resp.statusCode < 400) {
        final location = resp.headers['location'];
        if (location == null || location.isEmpty) {
          return resp;
        }
        currentUri = currentUri.resolve(location);
        if (resp.statusCode != 307 && resp.statusCode != 308) {
          currentMethod = 'GET';
          currentForm = null;
        }
        continue;
      }
      return resp;
    }

    throw const IdsLoginException('重定向次数过多，请检查网络或代理设置');
  }

  @visibleForTesting
  static PreparedIdsForm parseIdsForm(String html, Uri pageUri) {
    final doc = html_parser.parse(html);
    final formEl = _selectPasswordLoginForm(doc);
    final actionAttr = formEl?.attributes['action'];
    var actionUri = (actionAttr != null && actionAttr.isNotEmpty)
        ? pageUri.resolve(actionAttr)
        : pageUri;
    if (pageUri.queryParameters.containsKey('service') &&
        !actionUri.queryParameters.containsKey('service')) {
      actionUri = actionUri.replace(
        queryParameters: {
          ...actionUri.queryParameters,
          'service': pageUri.queryParameters['service']!,
        },
      );
    }

    final hidden = <String, String>{};
    final inputs = formEl?.querySelectorAll('input') ??
        doc.querySelectorAll('input[type="hidden"]');
    for (final input in inputs) {
      final name = input.attributes['name'];
      final type = (input.attributes['type'] ?? '').toLowerCase();
      if (name == null || name.isEmpty) continue;
      if (type == 'hidden' ||
          name == 'lt' ||
          name == 'execution' ||
          name == '_eventId' ||
          name == 'cllt' ||
          name == 'dllt' ||
          name == 'rmShown' ||
          name == 'rememberMe') {
        hidden[name] = input.attributes['value'] ?? '';
      }
    }

    var salt = formEl?.querySelector('#pwdEncryptSalt')?.attributes['value'] ??
        doc.querySelector('#pwdEncryptSalt')?.attributes['value'] ??
        '';
    if (salt.isEmpty) {
      final jsMatch = RegExp(
        r'''pwdDefaultEncryptSalt\s*=\s*["']([^"']+)["']''',
      ).firstMatch(html);
      salt = jsMatch?.group(1) ?? '';
    }

    final captchaInput = formEl?.querySelector(
          '#captcha, input[name="captcha"], input[name="captchaResponse"]',
        ) ??
        doc.querySelector(
          '#captcha, input[name="captcha"], input[name="captchaResponse"]',
        );
    final rawFieldName = captchaInput?.attributes['name']?.trim();
    final captchaFieldName =
        (rawFieldName != null && rawFieldName.isNotEmpty)
            ? rawFieldName
            : 'captcha';

    final captchaVisible = _isCaptchaVisible(doc, formEl, html);

    return PreparedIdsForm(
      actionUri: actionUri,
      hiddenFields: hidden,
      salt: salt,
      captchaVisible: captchaVisible,
      captchaFieldName: captchaFieldName,
    );
  }

  static dom.Element? _selectPasswordLoginForm(dom.Document doc) {
    final byId = doc.querySelector('#pwdFromId, #casLoginForm');
    if (byId != null) return byId;

    for (final form in doc.querySelectorAll('form')) {
      if (form.querySelector(
            '#pwdEncryptSalt, #saltPassword, input[name="username"]',
          ) !=
          null) {
        return form;
      }
    }
    return doc.querySelector('form[action*="login"]');
  }

  static bool _isCaptchaVisible(
    dom.Document doc,
    dom.Element? formEl,
    String html,
  ) {
    if (RegExp(r'''var\s+needCaptcha\s*=\s*["']true["']''').hasMatch(html)) {
      return true;
    }

    final captchaDiv = formEl?.querySelector('#captchaDiv') ??
        doc.querySelector('#captchaDiv');
    if (captchaDiv != null) {
      final style =
          (captchaDiv.attributes['style'] ?? '').replaceAll(' ', '').toLowerCase();
      final isHidden = captchaDiv.classes.contains('hide') ||
          style.contains('display:none');
      return !isHidden;
    }

    final legacyImg = formEl?.querySelector('#captchaImg') ??
        doc.querySelector('#captchaImg');
    return legacyImg != null || html.contains('captchaResponse');
  }

  static String? _extractCasError(dom.Document doc) {
    const selectors = [
      '#pwdFromId #showErrorTip',
      '#pwdFromId #captchaErrorTip',
      '#pwdFromId #pwdErrorTip',
      '#showErrorTip',
      '#formErrorTip',
      '#msg',
      '.form-error',
      '.auth_error',
    ];
    for (final selector in selectors) {
      final text = doc.querySelector(selector)?.text.trim();
      if (text != null && text.isNotEmpty) {
        return text;
      }
    }
    return null;
  }

  static String _decodeBody(http.Response resp) {
    final ct = (resp.headers['content-type'] ?? '').toLowerCase();
    if (ct.contains('charset=utf-8')) {
      return utf8.decode(resp.bodyBytes, allowMalformed: true);
    }
    return utf8.decode(resp.bodyBytes, allowMalformed: true);
  }

  void dispose() => _client.close();
}
