import 'dart:convert';
import 'dart:math';

import 'package:charset/charset.dart';
import 'package:flutter/foundation.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;
import 'package:pointycastle/export.dart';

import 'body_timeout.dart';
import 'diagnostic_log.dart';
import 'school_http_client.dart';
import 'session_cookie_jar.dart';
import 'webvpn_service.dart';
import '../l10n/l10n.dart';

class IdsLoginException implements Exception {
  const IdsLoginException(
    this.message, {
    this.needsCaptcha = false,
    this.credentialsRejected = false,
  });

  final String message;
  final bool needsCaptcha;

  /// True when the password was actually submitted and CAS refused it.
  final bool credentialsRejected;

  @override
  String toString() => message;
}

/// JWC failed on its side and sent the error page of the school instead.
///
/// It does this for a moment while the same account signs in again, so reading
/// once more usually works.
class JwcServerErrorException extends FormatException {
  const JwcServerErrorException(super.message);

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

/// Answers of the school's `qrCode/getStatus.htl`.
enum QrLoginStatus { waiting, confirmed, scanned, expired }

/// One pending QR / WeChat login created by [NjustSession.startQrLogin].
class QrLoginRequest {
  const QrLoginRequest({
    required this.uuid,
    required this.loginUri,
    required this.fields,
  });

  final String uuid;
  final Uri loginUri;
  final Map<String, String> fields;

  /// Whether confirming leads into WebVPN and not straight to the JWC.
  bool get usesWebVpn =>
      Uri.tryParse(loginUri.queryParameters['service'] ?? '')?.host ==
      WebVpnService.webVpnHost;

  /// What the school's QR code contains; opening it in WeChat equals scanning.
  Uri get link => Uri.https(
        'ids.njust.edu.cn',
        '/authserver/qrCode/qrCodeLogin.do',
        {'uuid': uuid},
      );
}

class HttpFetchResult {
  const HttpFetchResult({
    required this.response,
    required this.finalUri,
    this.redirectCount = 0,
  });

  final http.Response response;
  final Uri finalUri;
  final int redirectCount;

  /// The status in the address of the school's error page, such as
  /// errorTips502.html. Its gateway leads there when a site is down, and the
  /// page itself answers with 200. Null for any other page.
  int? get errorPageStatus {
    if (finalUri.host != 'error.njust.edu.cn') return null;
    final status = RegExp(r'errorTips(\d{3})\b').firstMatch(finalUri.path);
    return status == null ? null : int.parse(status.group(1)!);
  }
}

/// Manages authenticated HTTP sessions against NJUST IDS CAS & bkjw/WebVPN.
class NjustSession {
  NjustSession({
    SessionCookieJar? cookieJar,
    DiagnosticLog? log,
    http.Client? client,
  })  : cookieJar = cookieJar ?? SessionCookieJar(),
        log = log ?? DiagnosticLog(),
        _client = client ?? createSchoolHttpClient();

  /// How long to wait for the response, and for each further part of it.
  static const Duration _responseTimeout = Duration(seconds: 25);

  static const String userAgent =
      'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36';
  static const String desktopUserAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/146.0.0.0 Safari/537.36';
  static final Uri idsLoginBase =
      Uri.parse('https://ids.njust.edu.cn/authserver/login');
  static final Uri jwcSsoService =
      Uri.parse('https://bkjw.njust.edu.cn/njlgdx/indexsso.jsp');
  static final Uri webVpnCasLogin =
      Uri.parse('https://webvpn.njust.edu.cn/login?cas_login=true');

  static final Uri directProbeUri =
      Uri.parse('https://bkjw.njust.edu.cn/njlgdx/');
  static final Uri webVpnProbeUri = Uri.parse('https://webvpn.njust.edu.cn/');
  static const Duration _probeTimeout = Duration(seconds: 5);

  final SessionCookieJar cookieJar;
  final DiagnosticLog log;
  final http.Client _client;

  bool useWebVpn = false;
  String proxyBaseUrl = '';
  String currentStudentId = '';

  /// True only when the last [login] actually submitted the password to CAS and
  /// CAS accepted it. False when an existing session was reused, which proves
  /// nothing about the password or the account it belongs to.
  bool lastLoginVerifiedCredentials = false;

  PreparedIdsForm? _pendingForm;
  Uri? _pendingLoginUri;
  bool? _pendingUseWebVpn;

  static const String _aesChars =
      'ABCDEFGHJKMNPQRSTWXYZabcdefhijkmnprstwxyz2345678';

  void resetPendingLogin() {
    _pendingForm = null;
    _pendingLoginUri = null;
    _pendingUseWebVpn = null;
  }

  /// Decodes HTTP response bytes using explicit charset or UTF-8/GBK auto-detection.
  static String decodeResponseBytes(
    Uint8List bytes, {
    String? contentType,
  }) {
    if (bytes.isEmpty) return '';
    // Strip UTF-8 BOM if present (note: bkjw login page declares GBK header yet emits UTF-8 BOM + GBK).
    if (bytes.length >= 3 &&
        bytes[0] == 0xEF &&
        bytes[1] == 0xBB &&
        bytes[2] == 0xBF) {
      final withoutBom = Uint8List.sublistView(bytes, 3);
      final ct = (contentType ?? '').toLowerCase();
      if (!ct.contains('gbk') &&
          !ct.contains('gb2312') &&
          !ct.contains('gb18030')) {
        return utf8.decode(withoutBom, allowMalformed: true);
      }
      try {
        final decodedUtf8 = utf8.decode(withoutBom, allowMalformed: false);
        if (RegExp(r'[\u4e00-\u9fff]').hasMatch(decodedUtf8)) {
          return decodedUtf8;
        }
      } catch (_) {}
      return gbk.decode(withoutBom, allowMalformed: true);
    }

    final ct = (contentType ?? '').toLowerCase();
    if (ct.contains('gbk') ||
        ct.contains('gb2312') ||
        ct.contains('gb18030')) {
      try {
        final asUtf8 = utf8.decode(bytes, allowMalformed: false);
        if (RegExp(r'[\u4e00-\u9fff]').hasMatch(asUtf8)) {
          return asUtf8;
        }
      } catch (_) {}
      return gbk.decode(bytes, allowMalformed: true);
    }

    try {
      return utf8.decode(bytes, allowMalformed: false);
    } on FormatException {
      return gbk.decode(bytes, allowMalformed: true);
    }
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

  /// Milliseconds until [uri] answers, whatever it says; null if it does not.
  Future<int?> responseTime(Uri uri) async {
    final watch = Stopwatch()..start();
    try {
      final request = http.Request('HEAD', uri)..followRedirects = false;
      request.headers['User-Agent'] = userAgent;
      final response = await _client.send(request).timeout(_probeTimeout);
      await response.stream.drain<void>().timeout(_probeTimeout);
      return watch.elapsedMilliseconds;
    } catch (e) {
      log.info('网络', '${uri.host} 无响应 ${e.runtimeType}');
      return null;
    }
  }

  /// Whether the academic system can only be reached through WebVPN now; null
  /// when neither way works.
  Future<bool?> needsWebVpn() async {
    if (await responseTime(directProbeUri) != null) return false;
    return await responseTime(webVpnProbeUri) == null ? null : true;
  }

  /// Resolves a campus [uri] through WebVPN / proxy settings when enabled.
  Uri resolveTargetUri(Uri uri) {
    // IDS is open to everyone, and its ticket is only good at its own address.
    final effective = useWebVpn && uri.host != idsLoginBase.host
        ? WebVpnService.toWebVpnUri(uri)
        : uri;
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
      if (resp.statusCode != 200) {
        log.warn(
          'IDS',
          '检查验证码状态返回异常状态码 ${resp.statusCode}，按需验证码处理',
        );
        return true;
      }
      final trimmed = decodeResponseBytes(
        resp.bodyBytes,
        contentType: resp.headers['content-type'],
      ).trim();
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map) {
          final isNeed = decoded['isNeed'];
          if (isNeed is bool) return isNeed;
          if (isNeed is String) {
            final lower = isNeed.toLowerCase();
            if (lower == 'true') return true;
            if (lower == 'false') return false;
          }
        } else if (decoded is bool) {
          return decoded;
        }
      } catch (_) {
        // Fall back to plain-text boolean responses from legacy CAS versions.
      }
      final lower = trimmed.toLowerCase();
      if (lower == 'true') return true;
      if (lower == 'false') return false;
      log.warn('IDS', '检查验证码状态响应无法解析，按需验证码处理');
      return true;
    } catch (e) {
      log.warn('IDS', '检查验证码状态失败，按需验证码处理: $e');
      return true;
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
    bool forceIdsLogin = false,
    bool verifyCredentials = false,
  }) async {
    final user = username.trim();
    lastLoginVerifiedCredentials = false;
    if (user.isEmpty || password.isEmpty) {
      throw IdsLoginException(appL10n.svcIds2);
    }
    final hasPendingForm =
        _pendingForm != null && _pendingUseWebVpn == useWebVpn;
    if (verifyCredentials && !hasPendingForm) {
      // A still-valid IDS ticket would skip the password form entirely, so a
      // wrong password (or another account's session) would pass unnoticed.
      // A pending form (captcha retry) is kept: it is submitted either way.
      cookieJar.removeForHost('ids.njust.edu.cn');
      forceIdsLogin = true;
    }

    log.info('IDS', '开始统一身份认证登录 (webvpn=$useWebVpn, force=$forceIdsLogin)');

    late Uri loginUri;
    late PreparedIdsForm form;

    final canReusePending = _pendingForm != null &&
        _pendingLoginUri != null &&
        _pendingUseWebVpn == useWebVpn &&
        !cookieJar.isEmpty;

    if (canReusePending) {
      loginUri = _pendingLoginUri!;
      form = _pendingForm!;
      log.info('IDS', '复用当前认证会话与表单凭证');
    } else if (forceIdsLogin) {
      resetPendingLogin();
      final targetService = useWebVpn
          ? webVpnCasLogin.toString()
          : 'http://bkjw.njust.edu.cn/njlgdx/indexsso.jsp';
      final forcedUri = idsLoginBase.replace(
        queryParameters: {'service': targetService},
      );
      final entry = await _sendWithRedirectsDetailed('GET', forcedUri);
      final entryHtml = _decodeResponse(entry.response);

      if (isTrustedIdsUri(entry.finalUri) &&
          _isCasLoginHtml(entryHtml, entry.finalUri)) {
        loginUri = entry.finalUri;
        form = parseIdsForm(entryHtml, loginUri);
      } else {
        final verifiedRes = useWebVpn
            ? await _establishBkjwViaWebVpn()
            : await _followClientRedirectIfNeeded(entry);
        final verifiedHtml = _decodeResponse(verifiedRes.response);
        if (!_isSignedOutOrErrorHtml(verifiedHtml) &&
            !_looksLikeCasPageMarkers(verifiedHtml) &&
            !_isCasLoginHtml(verifiedHtml, verifiedRes.finalUri)) {
          currentStudentId = user;
          log.info(
            'IDS',
            '强制重登时已有有效统一认证与教务会话 (final=${verifiedRes.finalUri})',
          );
          return;
        }
        final fallbackRes =
            await _sendWithRedirectsDetailed('GET', forcedUri);
        final fallbackHtml = _decodeResponse(fallbackRes.response);
        if (isTrustedIdsUri(fallbackRes.finalUri) &&
            _isCasLoginHtml(fallbackHtml, fallbackRes.finalUri)) {
          loginUri = fallbackRes.finalUri;
          form = parseIdsForm(fallbackHtml, loginUri);
        } else {
          throw IdsLoginException(appL10n.svcIds6);
        }
      }

      _pendingForm = form;
      _pendingLoginUri = loginUri;
      _pendingUseWebVpn = useWebVpn;
    } else {
      resetPendingLogin();
      if (useWebVpn) {
        final entry = await _sendWithRedirectsDetailed('GET', webVpnCasLogin);
        final entryHtml = _decodeResponse(entry.response);

        if (entry.finalUri.host.toLowerCase() == WebVpnService.webVpnHost &&
            !entry.finalUri.path.contains('login') &&
            !_isCasLoginHtml(entryHtml, entry.finalUri)) {
          final vpnBkjw = await _establishBkjwViaWebVpn();
          final vpnHtml = _decodeResponse(vpnBkjw.response);
          if (!_isSignedOutOrErrorHtml(vpnHtml) &&
              !_looksLikeCasPageMarkers(vpnHtml) &&
              !_isCasLoginHtml(vpnHtml, vpnBkjw.finalUri)) {
            currentStudentId = user;
            log.info(
              'IDS',
              'WebVPN 会话已有效，已直接进入教务 (final=${vpnBkjw.finalUri}, cookies=${cookieJar.cookieNamesFor(vpnBkjw.finalUri)})',
            );
            return;
          }
          if (isTrustedIdsUri(vpnBkjw.finalUri) &&
              _isCasLoginHtml(vpnHtml, vpnBkjw.finalUri)) {
            loginUri = vpnBkjw.finalUri;
            form = parseIdsForm(vpnHtml, loginUri);
          } else {
            throw IdsLoginException(appL10n.svcIds8);
          }
        } else if (isTrustedIdsUri(entry.finalUri) &&
            _isCasLoginHtml(entryHtml, entry.finalUri)) {
          loginUri = entry.finalUri;
          form = parseIdsForm(entryHtml, loginUri);
        } else {
          final fallbackUri = idsLoginBase.replace(
            queryParameters: {'service': webVpnCasLogin.toString()},
          );
          final fallbackRes =
              await _sendWithRedirectsDetailed('GET', fallbackUri);
          if (!isTrustedIdsUri(fallbackRes.finalUri)) {
            throw IdsLoginException(appL10n.svcIds6);
          }
          loginUri = fallbackRes.finalUri;
          form = parseIdsForm(_decodeResponse(fallbackRes.response), loginUri);
        }
      } else {
        // Direct campus mode: discover exact CAS ?service= (e.g. http://bkjw...) from indexsso.jsp.
        final entry = await _sendWithRedirectsDetailed('GET', jwcSsoService);
        final entryHtml = _decodeResponse(entry.response);

        if (!isTrustedIdsUri(entry.finalUri) &&
            !isUnauthenticatedBkjwHtml(entryHtml) &&
            !_looksLikeCasPageMarkers(entryHtml) &&
            !_isCasLoginHtml(entryHtml, entry.finalUri) &&
            (entry.finalUri.path.contains('njlgdx') ||
                entryHtml.contains('kbtable') ||
                entryHtml.contains('xsMain') ||
                entryHtml.contains('xskb_list') ||
                entry.finalUri.path.contains('framework'))) {
          final resolvedEntry = await _followClientRedirectIfNeeded(entry);
          final resolvedHtml = _decodeResponse(resolvedEntry.response);
          if (!_isSignedOutOrErrorHtml(resolvedHtml) &&
              !_looksLikeCasPageMarkers(resolvedHtml) &&
              !_isCasLoginHtml(resolvedHtml, resolvedEntry.finalUri)) {
            currentStudentId = user;
            log.info(
              'IDS',
              '已有有效教务会话，跳过重复登录 (final=${resolvedEntry.finalUri})',
            );
            return;
          }
        }

        if (isTrustedIdsUri(entry.finalUri) &&
            _isCasLoginHtml(entryHtml, entry.finalUri)) {
          loginUri = entry.finalUri;
          form = parseIdsForm(entryHtml, loginUri);
        } else {
          final fallbackUri = idsLoginBase.replace(
            queryParameters: {
              'service': 'http://bkjw.njust.edu.cn/njlgdx/indexsso.jsp',
            },
          );
          final fallbackRes =
              await _sendWithRedirectsDetailed('GET', fallbackUri);
          if (!isTrustedIdsUri(fallbackRes.finalUri)) {
            throw IdsLoginException(appL10n.svcIds6);
          }
          loginUri = fallbackRes.finalUri;
          form = parseIdsForm(_decodeResponse(fallbackRes.response), loginUri);
        }
      }

      _pendingForm = form;
      _pendingLoginUri = loginUri;
      _pendingUseWebVpn = useWebVpn;
    }

    final trimmedCaptcha = captcha?.trim() ?? '';
    final needsCaptcha = form.captchaVisible || await checkNeedCaptcha(user);
    if (needsCaptcha && trimmedCaptcha.isEmpty) {
      throw IdsLoginException(
        appL10n.svcIds10,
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

    var postResult = await _sendWithRedirectsDetailed(
      'POST',
      form.actionUri,
      formBody: payload,
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
        'Origin': 'https://ids.njust.edu.cn',
        'Referer': loginUri.toString(),
      },
    );

    var body = _decodeResponse(postResult.response);

    if (isIdsSingleSessionPage(body, postResult.finalUri)) {
      log.warn('IDS', '检测到单处登录确认页，自动确认继续登录');
      postResult = await _submitSingleSessionForm(body, postResult.finalUri);
      body = _decodeResponse(postResult.response);
    }

    final stillOnCasPage = isTrustedIdsUri(postResult.finalUri) &&
        (body.contains('id="pwdFromId"') ||
            body.contains('id="casLoginForm"') ||
            body.contains('showErrorTip') ||
            body.contains('用户名或密码') ||
            body.contains('验证码错误'));

    if (stillOnCasPage) {
      final doc = html_parser.parse(body);
      final casError = _extractCasError(doc);
      final msg = casError ?? appL10n.svcIds14;

      if (doc.querySelector('#pwdFromId, #casLoginForm, input[name="execution"]') !=
          null) {
        _pendingForm = parseIdsForm(body, loginUri);
        _pendingLoginUri = loginUri;
        _pendingUseWebVpn = useWebVpn;
      } else {
        resetPendingLogin();
      }

      final triggerCaptcha = msg.contains('验证码') ||
          _pendingForm?.captchaVisible == true ||
          await checkNeedCaptcha(user);
      log.error('IDS', msg);
      throw IdsLoginException(
        msg,
        needsCaptcha: triggerCaptcha,
        // A page without a reason, a busy server or being asked for a captcha
        // says nothing about the password.
        credentialsRejected: casError != null &&
            !casError.contains('验证码') &&
            RegExp('密码|口令|password', caseSensitive: false)
                .hasMatch(casError),
      );
    }

    if (isTrustedIdsUri(postResult.finalUri)) {
      resetPendingLogin();
      final title = html_parser.parse(body).querySelector('title')?.text.trim();
      log.error(
        'IDS',
        '认证未跳转到目标服务 (status=${postResult.response.statusCode}, uri=${postResult.finalUri}, title=$title)',
      );
      throw IdsLoginException(appL10n.svcIds17);
    }

    resetPendingLogin();

    await _enterBkjwAfterCas(postResult);

    currentStudentId = user;
    lastLoginVerifiedCredentials = true;
  }

  /// A separate session on the same network settings, so that an abandoned QR
  /// login never touches the cookies in use.
  NjustSession detached() => NjustSession(log: log, client: _client)
    ..useWebVpn = useWebVpn
    ..proxyBaseUrl = proxyBaseUrl;

  /// The school leaves the QR form out of the login page it serves to phones.
  static const Map<String, String> _qrLoginHeaders = {
    'User-Agent': desktopUserAgent,
  };

  /// Asks the school for a login link to be confirmed in WeChat.
  Future<QrLoginRequest> startQrLogin() async {
    final entry = await _sendWithRedirectsDetailed(
      'GET',
      idsLoginBase.replace(
        queryParameters: {
          'service': useWebVpn
              ? webVpnCasLogin.toString()
              : 'http://bkjw.njust.edu.cn/njlgdx/indexsso.jsp',
        },
      ),
      headers: _qrLoginHeaders,
    );
    final form = isTrustedIdsUri(entry.finalUri)
        ? html_parser
            .parse(_decodeResponse(entry.response))
            .querySelector('#qrLoginForm')
        : null;
    if (form == null) throw IdsLoginException(appL10n.svcIds6);
    final fields = <String, String>{
      for (final input in form.querySelectorAll('input[name]'))
        input.attributes['name']!: input.attributes['value'] ?? '',
    };
    final uuid = await _idsText('/authserver/qrCode/getToken', const {});
    if (!RegExp(r'^[\w-]{6,64}$').hasMatch(uuid)) {
      throw IdsLoginException(appL10n.svcIds6);
    }
    return QrLoginRequest(uuid: uuid, loginUri: entry.finalUri, fields: fields);
  }

  Future<QrLoginStatus> checkQrLogin(QrLoginRequest request) async =>
      switch (await _idsText(
        '/authserver/qrCode/getStatus.htl',
        {'uuid': request.uuid},
      )) {
        '1' => QrLoginStatus.confirmed,
        '2' => QrLoginStatus.scanned,
        '3' => QrLoginStatus.expired,
        _ => QrLoginStatus.waiting,
      };

  Future<String> _idsText(String path, Map<String, String> query) async {
    final resp = await sendWithRedirects(
      'GET',
      Uri.https('ids.njust.edu.cn', path, {
        'ts': '${DateTime.now().millisecondsSinceEpoch}',
        ...query,
      }),
      headers: _qrLoginHeaders,
    );
    return _decodeResponse(resp).trim();
  }

  /// Finishes a confirmed [request] and enters the JWC. Returns the student ID
  /// shown there, or null when no page shows it.
  Future<String?> completeQrLogin(QrLoginRequest request) async {
    var result = await _sendWithRedirectsDetailed(
      'POST',
      request.loginUri,
      formBody: {
        ...request.fields,
        'uuid': request.uuid,
        // The school's "stay signed in for 7 days" option.
        'rememberMe': 'true',
      },
      headers: {
        ..._qrLoginHeaders,
        'Content-Type': 'application/x-www-form-urlencoded',
        'Origin': 'https://ids.njust.edu.cn',
        'Referer': request.loginUri.toString(),
      },
    );
    final body = _decodeResponse(result.response);
    if (isIdsSingleSessionPage(body, result.finalUri)) {
      result = await _submitSingleSessionForm(body, result.finalUri);
    }
    if (isTrustedIdsUri(result.finalUri)) {
      log.error('IDS', '微信登录未跳转到教务 (status=${result.response.statusCode})');
      throw IdsLoginException(appL10n.svcIds17);
    }
    final ticketExpiry = cookieJar.cookies
        .where((c) => c.name == 'CASTGC')
        .map((c) => '${c.expires}')
        .join();
    log.info('IDS', '微信登录成功，统一认证有效期: $ticketExpiry');
    final mainHtml = await _enterBkjwAfterCas(result);
    return parseStudentId(mainHtml) ?? await _findStudentId();
  }

  Future<String?> _findStudentId() async {
    for (final path in const [
      'framework/xsMain.jsp',
      'xskb/xskb_list.do?Ves632DSdyV=NEW_XSD_PYGL',
      'kscj/cjcx_list',
    ]) {
      try {
        final id = parseStudentId(await getHtml(jwcSsoService.resolve(path)));
        if (id != null) {
          log.info('IDS', '已从 $path 识别学号');
          return id;
        }
      } catch (e) {
        log.warn('IDS', '从 $path 识别学号失败: $e');
      }
    }
    log.warn('IDS', '教务页面中没有识别到学号');
    return null;
  }

  @visibleForTesting
  static String? parseStudentId(String html) {
    final doc = html_parser.parse(html);
    final text = doc.body?.text ?? '';
    final labelled =
        RegExp(r'(?:学号|学生编号)[\s:：]*(\d{8,13})(?!\d)').firstMatch(text);
    if (labelled != null) return labelled.group(1);
    for (final element in doc.querySelectorAll('[id\$="LoginName"]')) {
      final id = RegExp(r'\d{8,13}').stringMatch(element.text);
      if (id != null) return id;
    }
    return null;
  }

  /// Re-enters the JWC with the CAS ticket still in the jar, if it is valid.
  Future<bool> renewFromTicket() async {
    if (!cookieJar.cookieNamesFor(idsLoginBase).contains('CASTGC')) {
      return false;
    }
    if (useWebVpn) {
      // WebVPN has a session of its own, which the ticket opens.
      await _sendWithRedirectsDetailed(
        'GET',
        idsLoginBase.replace(
          queryParameters: {'service': webVpnCasLogin.toString()},
        ),
      );
    }
    final result = useWebVpn
        ? await _establishBkjwViaWebVpn()
        : await _followClientRedirectIfNeeded(
            await _sendWithRedirectsDetailed('GET', jwcSsoService),
          );
    final html = _decodeResponse(result.response);
    return result.response.statusCode == 200 &&
        !isTrustedIdsUri(result.finalUri) &&
        !_isWebVpnLogin(result.finalUri) &&
        !_isSignedOutOrErrorHtml(html) &&
        !_looksLikeCasPageMarkers(html);
  }

  static bool _isWebVpnLogin(Uri uri) =>
      uri.host == WebVpnService.webVpnHost && uri.path == '/login';

  /// Follows the CAS hand-over into the JWC and returns the page reached.
  Future<String> _enterBkjwAfterCas(HttpFetchResult postResult) async {
    late HttpFetchResult finalBkjwResult;
    if (useWebVpn) {
      finalBkjwResult = await _establishBkjwViaWebVpn();
    } else {
      finalBkjwResult = await _followClientRedirectIfNeeded(postResult);
      if (!finalBkjwResult.finalUri.path.contains('njlgdx')) {
        finalBkjwResult = await _sendWithRedirectsDetailed('GET', jwcSsoService);
        finalBkjwResult = await _followClientRedirectIfNeeded(finalBkjwResult);
      }
    }

    final finalHtml = _decodeResponse(finalBkjwResult.response);
    final finalTitle =
        html_parser.parse(finalHtml).querySelector('title')?.text.trim() ?? '';
    final finalCookies = cookieJar.cookieNamesFor(finalBkjwResult.finalUri);

    if (_isSignedOutOrErrorHtml(finalHtml) ||
        _looksLikeCasPageMarkers(finalHtml) ||
        _isCasLoginHtml(finalHtml, finalBkjwResult.finalUri)) {
      log.error(
        'IDS',
        'SSO 回跳后仍停留在登录页 (status=${finalBkjwResult.response.statusCode}, uri=${finalBkjwResult.finalUri}, title=$finalTitle, cookies=$finalCookies)',
      );
      throw IdsLoginException(
        appL10n.svcIds19,
      );
    }

    log.info(
      'IDS',
      '统一身份认证成功，已建立教务会话 (final=${finalBkjwResult.finalUri}, title=$finalTitle, cookies=$finalCookies)',
    );
    return finalHtml;
  }

  Future<HttpFetchResult> _establishBkjwViaWebVpn() async {
    var result = await _sendWithRedirectsDetailed(
      'GET',
      WebVpnService.toWebVpnUri(jwcSsoService),
    );
    result = await _followClientRedirectIfNeeded(result);
    return result;
  }

  Future<HttpFetchResult> _submitSingleSessionForm(
    String html,
    Uri pageUri,
  ) async {
    if (!isTrustedIdsUri(pageUri)) {
      throw IdsLoginException(appL10n.svcIds6);
    }
    final doc = html_parser.parse(html);
    dom.Element? targetForm;
    for (final f in doc.querySelectorAll('form')) {
      if (f.querySelector('input[name="execution"], input[name="_eventId"]') !=
          null) {
        targetForm = f;
        break;
      }
    }
    targetForm ??= doc.querySelector('form');

    final actionAttr = targetForm?.attributes['action'];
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
    if (!isTrustedIdsUri(actionUri)) {
      throw IdsLoginException(appL10n.svcIds6);
    }

    final fields = <String, String>{};
    final inputs = targetForm?.querySelectorAll('input') ?? const <dom.Element>[];
    for (final input in inputs) {
      final name = input.attributes['name'];
      if (name == null || name.isEmpty) continue;
      final type = (input.attributes['type'] ?? '').toLowerCase();
      final val = input.attributes['value'] ?? '';
      if (type == 'hidden' ||
          name == 'execution' ||
          name == '_eventId' ||
          name == 'lt' ||
          name == 'continue') {
        fields[name] = val;
      } else if (type == 'submit' &&
          !val.contains('取消') &&
          !name.toLowerCase().contains('cancel')) {
        fields[name] = val;
      }
    }
    fields.putIfAbsent('_eventId', () => 'submit');

    return _sendWithRedirectsDetailed(
      'POST',
      actionUri,
      formBody: fields,
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
        'Origin': 'https://ids.njust.edu.cn',
        'Referer': pageUri.toString(),
      },
    );
  }

  Future<HttpFetchResult> _followClientRedirectIfNeeded(
    HttpFetchResult current,
  ) async {
    var result = current;
    for (var step = 0; step < 3; step++) {
      final html = _decodeResponse(result.response);
      if (html.length > 8000 ||
          html.contains('kbtable') ||
          _isCasLoginHtml(html, result.finalUri) ||
          isUnauthenticatedBkjwHtml(html)) {
        return result;
      }

      Uri? next;
      final metaMatch = RegExp(
        r'''<meta[^>]+http-equiv=["']?refresh["']?[^>]+content=["']?\d+\s*;\s*url=([^"'>\s]+)''',
        caseSensitive: false,
      ).firstMatch(html);
      if (metaMatch != null) {
        next = _resolveRedirectUri(result.finalUri, metaMatch.group(1)!);
      } else {
        final jsMatch = RegExp(
          r'''(?:window\.)?location(?:\.href)?\s*=\s*["']([^"']+)["']''',
          caseSensitive: false,
        ).firstMatch(html);
        if (jsMatch != null) {
          final target = jsMatch.group(1)!;
          if (!target.startsWith('javascript:')) {
            next = _resolveRedirectUri(result.finalUri, target);
          }
        }
      }

      if (next == null || next == result.finalUri) {
        return result;
      }
      result = await _sendWithRedirectsDetailed('GET', next);
    }
    return result;
  }

  Uri _resolveDirectOrProxyUri(Uri uri, {bool bypassWebVpn = false}) {
    if (!bypassWebVpn) {
      return resolveTargetUri(uri);
    }
    final proxy = proxyBaseUrl.trim();
    if (proxy.isEmpty) return uri;
    final normalizedProxy = proxy.endsWith('/') ? proxy : '$proxy/';
    return Uri.parse(
      '$normalizedProxy?url=${Uri.encodeComponent(uri.toString())}',
    );
  }

  Future<HttpFetchResult> getResponse(
    Uri uri, {
    Map<String, String>? headers,
    bool bypassWebVpn = false,
  }) {
    final target = _resolveDirectOrProxyUri(uri, bypassWebVpn: bypassWebVpn);
    return _sendWithRedirectsDetailed(
      'GET',
      target,
      headers: headers,
      allowWebVpnRewrite: !bypassWebVpn,
    );
  }

  Future<HttpFetchResult> postFormResponse(
    Uri uri,
    Map<String, String> fields, {
    Map<String, String>? headers,
    bool bypassWebVpn = false,
  }) {
    final target = _resolveDirectOrProxyUri(uri, bypassWebVpn: bypassWebVpn);
    return _sendWithRedirectsDetailed(
      'POST',
      target,
      formBody: fields,
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
        ...?headers,
      },
      allowWebVpnRewrite: !bypassWebVpn,
    );
  }

  /// POSTs an already encoded form body, which may repeat field names.
  ///
  /// Meant for irreversible forms: the body is sent once, so a 307/308 is
  /// returned to the caller instead of being followed.
  Future<HttpFetchResult> postEncodedFormResponse(
    Uri uri,
    String encodedBody, {
    Map<String, String>? headers,
    bool bypassWebVpn = false,
    Duration timeout = _responseTimeout,
  }) =>
      _sendWithRedirectsDetailed(
        'POST',
        bypassWebVpn
            ? _resolveDirectOrProxyUri(uri, bypassWebVpn: true)
            : resolveTargetUri(uri),
        rawBody: encodedBody,
        resendBodyOnRedirect: false,
        timeout: timeout,
        allowWebVpnRewrite: !bypassWebVpn,
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          ...?headers,
        },
      );

  /// POSTs a JSON body (used by the ehall2 portal `execCardMethod` API).
  Future<HttpFetchResult> postJsonResponse(
    Uri uri,
    String jsonBody, {
    Map<String, String>? headers,
    bool bypassWebVpn = false,
  }) {
    final target = _resolveDirectOrProxyUri(uri, bypassWebVpn: bypassWebVpn);
    return _sendWithRedirectsDetailed(
      'POST',
      target,
      rawBody: jsonBody,
      headers: {
        'Content-Type': 'application/json;charset=UTF-8',
        ...?headers,
      },
      allowWebVpnRewrite: !bypassWebVpn,
    );
  }

  Future<String> getHtml(
    Uri uri, {
    Map<String, String>? headers,
    Duration timeout = _responseTimeout,
  }) async {
    final result = await _sendWithRedirectsDetailed(
      'GET',
      resolveTargetUri(uri),
      headers: headers,
      timeout: timeout,
    );
    return _decodeResponse(result.response);
  }

  /// Fetches binary bytes (e.g., authenticated photos), rejecting HTML redirects or errors.
  Future<Uint8List?> getBytes(
    Uri uri, {
    Map<String, String>? headers,
    bool bypassWebVpn = false,
  }) async {
    final res = await getResponse(
      uri,
      headers: headers,
      bypassWebVpn: bypassWebVpn,
    );
    final resp = res.response;
    if (resp.statusCode != 200 || resp.bodyBytes.isEmpty) {
      return null;
    }
    final ct = (resp.headers['content-type'] ?? '').toLowerCase();
    if (ct.contains('text/html')) {
      return null;
    }
    return resp.bodyBytes;
  }

  Future<String> postFormHtml(
    Uri uri,
    Map<String, String> fields, {
    Map<String, String>? headers,
  }) async {
    final target = resolveTargetUri(uri);
    final resp = await sendWithRedirects(
      'POST',
      target,
      formBody: fields,
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
        ...?headers,
      },
    );
    return _decodeResponse(resp);
  }

  /// Executes an HTTP request with manual redirect handling so cookies are
  /// preserved across CAS / WebVPN / JWC hops.
  Future<http.Response> sendWithRedirects(
    String method,
    Uri initialUri, {
    Map<String, String>? formBody,
    Map<String, String>? headers,
    int maxRedirects = 20,
  }) async {
    final res = await _sendWithRedirectsDetailed(
      method,
      initialUri,
      formBody: formBody,
      headers: headers,
      maxRedirects: maxRedirects,
    );
    return res.response;
  }

  Future<HttpFetchResult> _sendWithRedirectsDetailed(
    String method,
    Uri initialUri, {
    Map<String, String>? formBody,
    String? rawBody,
    Map<String, String>? headers,
    int maxRedirects = 20,
    bool allowWebVpnRewrite = true,
    bool resendBodyOnRedirect = true,
    Duration timeout = _responseTimeout,
  }) async {
    var currentUri = initialUri;
    var currentMethod = method.toUpperCase();
    Map<String, String>? currentForm = formBody;
    String? currentRaw = rawBody;
    var redirects = 0;

    String effectiveUserAgent = userAgent;
    String? preservedContentType;
    if (headers != null) {
      for (final entry in headers.entries) {
        final lowerKey = entry.key.toLowerCase();
        if (lowerKey == 'user-agent') {
          effectiveUserAgent = entry.value;
        } else if (lowerKey == 'content-type') {
          preservedContentType = entry.value;
        }
      }
    }

    for (var hop = 0; hop <= maxRedirects; hop++) {
      final req = http.Request(currentMethod, currentUri)
        ..followRedirects = false;
      req.headers['User-Agent'] = effectiveUserAgent;
      req.headers['Accept-Language'] = 'zh-CN,zh;q=0.9';
      if (headers != null && hop == 0) {
        req.headers.addAll(headers);
      } else if (hop > 0 &&
          currentMethod == 'POST' &&
          currentRaw != null &&
          preservedContentType != null) {
        req.headers['Content-Type'] = preservedContentType;
      }
      final cookieHdr = cookieJar.cookieHeaderFor(currentUri);
      if (cookieHdr.isNotEmpty) {
        req.headers['Cookie'] = cookieHdr;
      }
      if (currentMethod == 'POST' && currentForm != null) {
        req.bodyFields = currentForm;
      } else if (currentMethod == 'POST' && currentRaw != null) {
        req.body = currentRaw;
      }

      log.info('HTTP', '$currentMethod $currentUri');
      final streamed = await _client.send(req).timeout(timeout);
      final resp = await readResponse(streamed, timeout);
      cookieJar.saveFromResponse(
        currentUri,
        resp.headers,
        rawSetCookieHeaders: resp.headersSplitValues['set-cookie'],
      );

      if (resp.statusCode >= 300 && resp.statusCode < 400) {
        final location = resp.headers['location'];
        final wouldResend = currentMethod == 'POST' &&
            (resp.statusCode == 307 || resp.statusCode == 308);
        if (location == null ||
            location.isEmpty ||
            (wouldResend && !resendBodyOnRedirect)) {
          return HttpFetchResult(
            response: resp,
            finalUri: currentUri,
            redirectCount: redirects,
          );
        }
        redirects++;
        currentUri = _resolveRedirectUri(
          currentUri,
          location,
          allowWebVpnRewrite: allowWebVpnRewrite,
        );
        if (resp.statusCode != 307 && resp.statusCode != 308) {
          currentMethod = 'GET';
          currentForm = null;
          currentRaw = null;
        }
        continue;
      }

      log.info(
        'HTTP',
        '完成 ${resp.statusCode} final=$currentUri cookies=${cookieJar.cookieNamesFor(currentUri)}',
      );
      return HttpFetchResult(
        response: resp,
        finalUri: currentUri,
        redirectCount: redirects,
      );
    }

    throw IdsLoginException(appL10n.svcIds23);
  }

  Uri _resolveRedirectUri(
    Uri currentUri,
    String location, {
    bool allowWebVpnRewrite = true,
  }) {
    var nextUri = currentUri.resolve(location);

    if (useWebVpn && WebVpnService.isWebVpnUri(nextUri)) {
      final unwrapped = WebVpnService.tryFromWebVpnUri(nextUri);
      if (unwrapped != null && unwrapped.host.toLowerCase() == 'ids.njust.edu.cn') {
        nextUri = unwrapped;
      }
    }

    final host = nextUri.host.toLowerCase();

    if (nextUri.scheme == 'http' &&
        (host == 'ids.njust.edu.cn' ||
            host == 'ehall2.njust.edu.cn' ||
            host == 'szfz.njust.edu.cn' ||
            host == 'syjx.njust.edu.cn' ||
            host == 'bqw.njust.edu.cn')) {
      nextUri = Uri(
        scheme: 'https',
        userInfo: nextUri.userInfo.isNotEmpty ? nextUri.userInfo : null,
        host: nextUri.host,
        port: (nextUri.hasPort && nextUri.port != 80) ? nextUri.port : null,
        path: nextUri.path,
        query: nextUri.hasQuery ? nextUri.query : null,
        fragment: nextUri.hasFragment ? nextUri.fragment : null,
      );
    }

    // Signed in over https, CAS sends the browser back to the cloud drive and
    // the campus card over https too, but the card and the drive's API port
    // only speak http.
    if (nextUri.scheme == 'https' &&
        (host == 'ecard.njust.edu.cn' ||
            host == 'pan.njust.edu.cn' && nextUri.port == 8081)) {
      nextUri = nextUri.replace(scheme: 'http');
    }

    if (useWebVpn &&
        allowWebVpnRewrite &&
        host != 'ids.njust.edu.cn' &&
        host != WebVpnService.webVpnHost &&
        (host == 'bkjw.njust.edu.cn' || host.endsWith('.njust.edu.cn'))) {
      nextUri = WebVpnService.toWebVpnUri(nextUri);
    }

    return nextUri;
  }

  static bool isUnauthenticatedBkjwHtml(String html) {
    final lower = html.toLowerCase();
    final hasVerifyForm = lower.contains('/njlgdx/xk/verifyservlet') ||
        (lower.contains('verifyservlet') && lower.contains('randomcode'));
    final hasLoginInputs = lower.contains('name="username"') &&
        lower.contains('name="password"') &&
        lower.contains('name="randomcode"');
    return hasVerifyForm || hasLoginInputs;
  }

  /// The page every system of the school shows for its server errors. It
  /// answers with 200, so only the content tells.
  static bool isSchoolErrorPage(String html) =>
      html.contains('class="error-page"') && html.contains('id="errorImg"');

  static bool _isSignedOutOrErrorHtml(String html) =>
      isUnauthenticatedBkjwHtml(html) || isSchoolErrorPage(html);

  /// Returns true only when [uri] points to the official HTTPS CAS host
  /// (`https://ids.njust.edu.cn`, optionally wrapped via WebVPN HTTPS).
  @visibleForTesting
  static bool isTrustedIdsUri(Uri uri) {
    if (uri.scheme.toLowerCase() != 'https') return false;
    if (uri.hasPort && uri.port != 443) return false;
    final host = uri.host.toLowerCase();
    if (host == 'ids.njust.edu.cn') return true;
    if (WebVpnService.isWebVpnUri(uri)) {
      final inner = WebVpnService.tryFromWebVpnUri(uri);
      if (inner != null &&
          inner.scheme.toLowerCase() == 'https' &&
          inner.host.toLowerCase() == 'ids.njust.edu.cn' &&
          (!inner.hasPort || inner.port == 443)) {
        return true;
      }
    }
    return false;
  }

  @visibleForTesting
  static bool isIdsSingleSessionPage(String html, Uri uri) {
    if (!isTrustedIdsUri(uri)) {
      return false;
    }
    final doc = html_parser.parse(html);
    if (doc.querySelector('#pwdFromId input[name="password"], #saltPassword') !=
        null) {
      return false;
    }
    final hasHint = html.contains('单处登录') ||
        html.contains('其他地方') ||
        html.contains('继续登录') ||
        html.contains('已在其他');
    if (!hasHint) return false;
    return doc.querySelector(
          'form input[name="execution"], form input[name="_eventId"], form input[name="continue"], form',
        ) !=
        null;
  }

  static bool _looksLikeCasPageMarkers(String html) =>
      html.contains('<title>统一身份认证') ||
      html.contains('id="pwdFromId"') ||
      html.contains('id="casLoginForm"') ||
      html.contains('pwdEncryptSalt');

  static bool _isCasLoginHtml(String html, Uri uri) {
    if (!isTrustedIdsUri(uri)) return false;
    return _looksLikeCasPageMarkers(html);
  }

  @visibleForTesting
  static PreparedIdsForm parseIdsForm(String html, Uri pageUri) {
    if (!isTrustedIdsUri(pageUri)) {
      throw IdsLoginException(appL10n.svcIds6);
    }
    final doc = html_parser.parse(html);
    final formEl = _selectPasswordLoginForm(doc);
    if (formEl == null) {
      throw IdsLoginException(appL10n.svcIds6);
    }
    final actionAttr = formEl.attributes['action'];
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
    if (!isTrustedIdsUri(actionUri)) {
      throw IdsLoginException(appL10n.svcIds6);
    }

    final hidden = <String, String>{};
    final inputs = formEl.querySelectorAll('input');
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

    var salt = formEl.querySelector('#pwdEncryptSalt')?.attributes['value'] ??
        doc.querySelector('#pwdEncryptSalt')?.attributes['value'] ??
        '';
    if (salt.isEmpty) {
      final jsMatch = RegExp(
        r'''pwdDefaultEncryptSalt\s*=\s*["']([^"']+)["']''',
      ).firstMatch(html);
      salt = jsMatch?.group(1) ?? '';
    }

    final captchaInput = formEl.querySelector(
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

  static String _decodeResponse(http.Response resp) => decodeResponseBytes(
        resp.bodyBytes,
        contentType: resp.headers['content-type'],
      );

  void dispose() => _client.close();
}
