import 'dart:convert';

import 'njust_session.dart';
import 'webvpn_service.dart';
import '../l10n/l10n.dart';

/// 一条余额信息（来自 ehall2 门户「个人数据」卡片）。
class BalanceItem {
  const BalanceItem({required this.amount, this.note});

  /// 余额（元）。
  final double amount;

  /// 副信息，如一卡通的数据更新时间。
  final String? note;

  Map<String, dynamic> toJson() => {
        'amount': amount,
        if (note != null) 'note': note,
      };

  static BalanceItem? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final amountRaw = raw['amount'];
    final amount = amountRaw is num
        ? amountRaw.toDouble()
        : double.tryParse('${amountRaw ?? ''}');
    if (amount == null) return null;
    final note = raw['note']?.toString();
    return BalanceItem(
      amount: amount,
      note: (note != null && note.isNotEmpty) ? note : null,
    );
  }
}

/// 一卡通与校园网余额，任一项取不到时为 null。
class CampusBalances {
  const CampusBalances({this.card, this.network});

  final BalanceItem? card;
  final BalanceItem? network;

  Map<String, dynamic> toJson() => {
        if (card != null) 'card': card!.toJson(),
        if (network != null) 'network': network!.toJson(),
      };

  factory CampusBalances.fromJson(Map<String, dynamic> json) => CampusBalances(
        card: BalanceItem.fromJson(json['card']),
        network: BalanceItem.fromJson(json['network']),
      );
}

class _PortalSiteCookieMissingException implements Exception {
  const _PortalSiteCookieMissingException(this.path);

  final String path;
}

/// 从新版网上办事大厅 (ehall2.njust.edu.cn) 的「个人数据」卡片读取
/// 一卡通余额与网络计费余额。
///
/// 流程：使用桌面 Chrome UA 经统一身份认证建立 ehall2 会话并访问
/// `/default/index.html` 初始化站点 Cookie (`COM.WISEDU.CASP.SITEWID`) →
/// `getPageView` 找到 PC 门户卡片 `cardWid` 与 `platformType` →
/// `execCardMethod` 调用 `getPersonalDataList` / `getPersonalDataDetail`。
class CampusBalanceService {
  CampusBalanceService(
    this.session, {
    this.networkDetailTimeout = const Duration(seconds: 8),
  });

  final NjustSession session;
  final Duration networkDetailTimeout;

  static const String host = 'ehall2.njust.edu.cn';
  static const String cardId = 'CUS_CARD_NEW_PERSONALDATA';
  static final Uri portalIndexUri = Uri.parse('https://$host/default/index.html');
  static const String portalIndexHashUrl = 'https://$host/default/index.html#/';
  static final Uri ehallLoginEntryUri = Uri.parse('https://$host/login');
  static final Uri loginUri = Uri.parse(
    'https://ids.njust.edu.cn/authserver/login'
    '?service=https%3A%2F%2Fehall2.njust.edu.cn%2Flogin',
  );
  static final Uri pageViewUri = Uri.parse(
    'https://$host/getPageView?pageCode=&originalUrl='
    '${Uri.encodeComponent(portalIndexHashUrl)}&lang=zh_CN',
  );

  bool _sessionReady = false;
  bool _useWebVpn = false;
  String? _cardWid;
  int _platformType = 0;
  String _step = '';

  /// The request stage reached by the last [fetchBalances] call, written to
  /// the diagnostic log when a fetch fails so the failing hop is obvious.
  String get lastStep => _step;

  void resetSession() {
    _sessionReady = false;
    _useWebVpn = false;
    _cardWid = null;
    _platformType = 0;
  }

  Map<String, String> _headers({required bool ajax}) {
    if (!ajax) {
      return const {'User-Agent': NjustSession.desktopUserAgent};
    }
    final referer = _useWebVpn
        ? session.resolveTargetUri(portalIndexUri).toString()
        : portalIndexHashUrl;
    final origin =
        _useWebVpn ? 'https://${WebVpnService.webVpnHost}' : 'https://$host';
    return {
      'User-Agent': NjustSession.desktopUserAgent,
      'Origin': origin,
      'Referer': referer,
      'X-Requested-With': 'XMLHttpRequest',
      'Accept': 'application/json, text/plain, */*',
    };
  }

  Uri get _effectivePortalUri =>
      _useWebVpn ? session.resolveTargetUri(portalIndexUri) : portalIndexUri;

  bool _hasCookie(String name) =>
      session.cookieJar.cookieNamesFor(_effectivePortalUri).contains(name);

  bool _hasPersistedEhallCookie() => _hasCookie('WISCPSID');

  Future<HttpFetchResult> _sendGet(Uri uri, {required bool ajax}) async {
    try {
      return await session.getResponse(
        uri,
        headers: _headers(ajax: ajax),
        bypassWebVpn: !_useWebVpn,
      );
    } on IdsLoginException {
      rethrow;
    } on FormatException {
      rethrow;
    } on _PortalSiteCookieMissingException {
      rethrow;
    } catch (e) {
      if (!_useWebVpn && session.useWebVpn) {
        session.log.warn('BALANCE', '直连 ehall2 失败，切换 WebVPN 重试: $e');
        _useWebVpn = true;
        return session.getResponse(
          uri,
          headers: _headers(ajax: ajax),
          bypassWebVpn: false,
        );
      }
      rethrow;
    }
  }

  Future<HttpFetchResult> _sendPostJson(Uri uri, String jsonBody) async {
    try {
      return await session.postJsonResponse(
        uri,
        jsonBody,
        headers: _headers(ajax: true),
        bypassWebVpn: !_useWebVpn,
      );
    } on IdsLoginException {
      rethrow;
    } on FormatException {
      rethrow;
    } on _PortalSiteCookieMissingException {
      rethrow;
    } catch (e) {
      if (!_useWebVpn && session.useWebVpn) {
        session.log.warn('BALANCE', '直连 ehall2 POST 失败，切换 WebVPN 重试: $e');
        _useWebVpn = true;
        return session.postJsonResponse(
          uri,
          jsonBody,
          headers: _headers(ajax: true),
          bypassWebVpn: false,
        );
      }
      rethrow;
    }
  }

  Future<CampusBalances> fetchBalances({
    Future<bool> Function()? onAuthExpired,
  }) async {
    final primary = await _fetchWithAuthRetry(onAuthExpired: onAuthExpired);
    if (primary.network != null || _useWebVpn || !session.useWebVpn) {
      return primary;
    }

    session.log.info('BALANCE', '直连未获取到校园网余额，尝试通过 WebVPN 获取');
    _useWebVpn = true;
    _sessionReady = false;
    _cardWid = null;
    _platformType = 0;
    try {
      final viaVpn = await _fetchWithAuthRetry(onAuthExpired: onAuthExpired);
      return CampusBalances(
        card: viaVpn.card ?? primary.card,
        network: viaVpn.network ?? primary.network,
      );
    } catch (e) {
      session.log.warn('BALANCE', '通过 WebVPN 补拉校园网余额失败，保留直连结果: $e');
      return primary;
    }
  }

  /// Asks the portal for something other than the balances.
  Future<Object?> postPortalJson(String path, Map<String, Object?> body) async {
    Future<Object?> send() async {
      await _ensurePortalSiteCookie();
      return _decodeJsonWithRaw(
        await _sendPostJson(Uri.https(host, path), jsonEncode(body)),
      ).json;
    }

    var hasSignedIn = false;
    var hasOpenedPortal = false;
    if (!_sessionReady && !_hasPersistedEhallCookie()) {
      await _establishSessionViaCas();
      hasSignedIn = true;
    }
    while (true) {
      try {
        return await send();
      } on _PortalSiteCookieMissingException {
        if (hasOpenedPortal) throw FormatException(appL10n.svcBal2);
        hasOpenedPortal = true;
        await _ensurePortalSiteCookie(force: true);
      } catch (e) {
        // Without a session its gateway answers with a picture.
        final isSignedOut = e is IdsLoginException || e is FormatException;
        if (hasSignedIn || !isSignedOut) rethrow;
        hasSignedIn = true;
        await _establishSessionViaCas();
      }
    }
  }

  Future<CampusBalances> _fetchWithAuthRetry({
    Future<bool> Function()? onAuthExpired,
  }) async {
    var triedCas = false;
    var triedRelogin = false;
    var triedSiteWarmup = false;
    _step = 'start';

    if (!_sessionReady && !_hasPersistedEhallCookie()) {
      try {
        await _establishSessionViaCas();
        triedCas = true;
      } on IdsLoginException {
        if (onAuthExpired != null && !triedRelogin) {
          triedRelogin = true;
          if (await onAuthExpired()) {
            await _establishSessionViaCas();
            triedCas = true;
          } else {
            rethrow;
          }
        } else {
          rethrow;
        }
      }
    }

    while (true) {
      try {
        return await _fetchBalancesOnce();
      } on _PortalSiteCookieMissingException {
        if (!triedSiteWarmup) {
          triedSiteWarmup = true;
          await _ensurePortalSiteCookie(force: true);
          continue;
        }
        throw FormatException(appL10n.svcBal2);
      } on IdsLoginException {
        _sessionReady = false;
        _cardWid = null;
        _platformType = 0;

        if (!triedCas) {
          triedCas = true;
          try {
            await _establishSessionViaCas();
          } on IdsLoginException {
            if (onAuthExpired != null && !triedRelogin) {
              triedRelogin = true;
              if (await onAuthExpired()) {
                await _establishSessionViaCas();
              } else {
                rethrow;
              }
            } else {
              rethrow;
            }
          }
          continue;
        }

        if (onAuthExpired != null && !triedRelogin) {
          triedRelogin = true;
          if (await onAuthExpired()) {
            await _establishSessionViaCas();
            continue;
          }
        }
        rethrow;
      }
    }
  }

  Future<void> _ensurePortalSiteCookie({bool force = false}) async {
    final ready =
        _useWebVpn ? _sessionReady : _hasCookie('COM.WISEDU.CASP.SITEWID');
    if (!force && ready) return;
    _step = 'portal-index';
    await _sendGet(portalIndexUri, ajax: false);
  }

  Future<void> _establishSessionViaCas() async {
    final target = _useWebVpn ? ehallLoginEntryUri : loginUri;
    _step = 'cas-login';
    final res = await _sendGet(target, ajax: false);
    final body = NjustSession.decodeResponseBytes(
      res.response.bodyBytes,
      contentType: res.response.headers['content-type'],
    );
    if (res.response.statusCode >= 400 && !looksLikeCasLogin(body)) {
      throw FormatException(appL10n.svcBal3(res.response.statusCode));
    }
    if (res.finalUri.host.toLowerCase() == 'ids.njust.edu.cn' ||
        looksLikeCasLogin(body)) {
      throw IdsLoginException(appL10n.svcBal4);
    }
    await _ensurePortalSiteCookie();
    _sessionReady = true;
  }

  Future<CampusBalances> _fetchBalancesOnce() async {
    await _ensurePortalSiteCookie();
    if (_cardWid == null) {
      await _loadPageViewMeta();
    }
    final cardWid = _cardWid!;
    _sessionReady = true;

    final list = await _execCardMethod(cardWid, 'getPersonalDataList');
    final items = _extractPersonalDataItems(list);

    Object? firstError;
    BalanceItem? card;
    try {
      card = await _detailFor(cardWid, items, isCampusCardTitle);
    } on IdsLoginException {
      rethrow;
    } on _PortalSiteCookieMissingException {
      rethrow;
    } catch (e) {
      firstError ??= e;
      session.log.warn('BALANCE', '读取一卡通余额失败: $e');
    }

    BalanceItem? network;
    try {
      network = await _detailFor(cardWid, items, isNetworkTitle)
          .timeout(networkDetailTimeout);
    } on IdsLoginException {
      rethrow;
    } on _PortalSiteCookieMissingException {
      rethrow;
    } catch (e) {
      firstError ??= e;
      session.log.warn('BALANCE', '读取校园网余额失败: $e');
    }

    if (card == null && network == null && firstError != null) {
      throw firstError;
    }
    return CampusBalances(card: card, network: network);
  }

  Future<void> _loadPageViewMeta() async {
    _step = 'getPageView';
    final res = await _sendGet(pageViewUri, ajax: true);
    final decoded = _decodeJsonWithRaw(res);
    final data = _unwrap(decoded.json);
    _platformType = extractPlatformType(data);
    final wid = findCardWid(decoded.rawText, cardId) ??
        findCardWid(jsonEncode(data), cardId);
    if (wid == null) {
      throw FormatException(appL10n.svcBal7);
    }
    _cardWid = wid;
  }

  Future<BalanceItem?> _detailFor(
    String cardWid,
    List<dynamic> items,
    bool Function(String title) match,
  ) async {
    for (final raw in items) {
      if (raw is! Map) continue;
      final title = '${raw['title'] ?? raw['name'] ?? raw['cardName'] ?? ''}';
      if (!match(title)) continue;

      final wid = '${raw['wid'] ?? ''}'.trim();
      if (wid.isNotEmpty) {
        final detail = await _execCardMethod(
          cardWid,
          'getPersonalDataDetail',
          param: {
            'wid': raw['wid'],
            if (raw.containsKey('extraInfo')) 'extraInfo': raw['extraInfo'],
          },
        );
        final detailMap = detail is Map
            ? detail
            : (detail is List && detail.isNotEmpty && detail.first is Map)
                ? detail.first as Map
                : null;
        if (detailMap != null) {
          final parsed = parseBalanceItem(
            '${detailMap['mainInfo'] ?? ''}',
            '${detailMap['subInfo'] ?? ''}',
          );
          if (parsed != null) return parsed;
        }
      }

      if (raw['mainInfo'] != null) {
        return parseBalanceItem(
          '${raw['mainInfo'] ?? ''}',
          '${raw['subInfo'] ?? ''}',
        );
      }
    }
    return null;
  }

  Future<dynamic> _execCardMethod(
    String cardWid,
    String method, {
    Map<String, dynamic> param = const {},
  }) async {
    final uri = Uri.https(host, '/execCardMethod/$cardWid/$cardId');
    final body = jsonEncode({
      'cardId': cardId,
      'cardWid': cardWid,
      'method': method,
      'param': {
        ...param,
        'lang': 'zh_CN',
        'platformType': _platformType,
      },
    });
    _step = 'execCardMethod:$method';
    final res = await _sendPostJson(uri, body);
    return _unwrap(_decodeJsonWithRaw(res).json);
  }

  ({dynamic json, String rawText}) _decodeJsonWithRaw(HttpFetchResult res) {
    final redirect = (res.response.headers['redirect'] ?? '').trim().toUpperCase();
    if (redirect == 'REDIRECT') {
      _sessionReady = false;
      _cardWid = null;
      _platformType = 0;
      final rawPath = res.response.headers['path'] ?? '';
      String decodedPath;
      try {
        decodedPath = Uri.decodeFull(rawPath);
      } catch (_) {
        decodedPath = rawPath;
      }
      final lowerPath = decodedPath.toLowerCase();
      if (lowerPath.contains('ids.njust.edu.cn') ||
          lowerPath.contains('/authserver/login') ||
          lowerPath.contains('/login')) {
        throw IdsLoginException(appL10n.svcBal8);
      }
      throw _PortalSiteCookieMissingException(decodedPath);
    }

    final text = NjustSession.decodeResponseBytes(
      res.response.bodyBytes,
      contentType: res.response.headers['content-type'],
    ).trimLeft();
    if (looksLikeCasLogin(text)) {
      _sessionReady = false;
      _cardWid = null;
      _platformType = 0;
      throw IdsLoginException(appL10n.svcBal9);
    }
    if (res.response.statusCode != 200 || !text.startsWith('{')) {
      throw FormatException(appL10n.svcBal10(res.response.statusCode));
    }
    return (json: jsonDecode(text), rawText: text);
  }

  dynamic _unwrap(dynamic json) {
    if (json is! Map) throw FormatException(appL10n.svcBal11);
    final code = '${json['errcode'] ?? ''}';
    if (code == '999') {
      _sessionReady = false;
      _cardWid = null;
      _platformType = 0;
      throw IdsLoginException(appL10n.svcBal12);
    }
    if (code != '0') {
      throw FormatException(appL10n.svcBal13(json['errmsg'] ?? code));
    }
    return json['data'];
  }

  static List<dynamic> _extractPersonalDataItems(dynamic data) {
    if (data is List) return data;
    if (data is Map) {
      for (final key in ['list', 'items', 'rows', 'data']) {
        final v = data[key];
        if (v is List) return v;
      }
    }
    return const <dynamic>[];
  }

  static int extractPlatformType(dynamic data) {
    if (data is Map) {
      final pageContext = data['pageContext'];
      if (pageContext is Map) {
        final prog = pageContext['showProgrammeEntity'];
        if (prog is Map && prog['platformType'] != null) {
          final parsed = int.tryParse('${prog['platformType']}');
          if (parsed != null) return parsed;
        }
      }
      if (data['platformType'] != null) {
        final parsed = int.tryParse('${data['platformType']}');
        if (parsed != null) return parsed;
      }
    }
    return 0;
  }

  static bool looksLikeCasLogin(String body) {
    final lower = body.toLowerCase();
    return lower.contains('id="casloginform"') ||
        lower.contains('id="pwdfromid"') ||
        body.contains('<title>统一身份认证');
  }

  static bool isCampusCardTitle(String title) =>
      title.contains('一卡通') || title.contains('校园卡') || title.contains('饭卡');

  static bool isNetworkTitle(String title) =>
      title.contains('网络') || title.contains('校园网') || title.contains('网费');

  /// 在页面布局 JSON（cardLayout 等，可能含多级嵌套或转义字符串）中找到卡片的 cardWid。
  static String? findCardWid(String layout, String cardId) {
    if (layout.isEmpty || !layout.contains(cardId)) return null;

    // 1. 优先结构化解析 JSON（包括字符串字段里内嵌的序列化 JSON）。
    try {
      final decoded = jsonDecode(layout);
      final structural = _findCardWidInValue(decoded, cardId, const []);
      if (structural != null) return structural;
    } catch (_) {}

    // 2. 文本回退：反复反转义引号并在目标 cardId 相邻区间内匹配 cardWid，
    // 避免嵌套 `{}` 阻断 `[^{}]*?` 或误匹配到相邻卡片。
    var text = layout;
    for (var i = 0; i < 3; i++) {
      final next = text.replaceAll(r'\\"', '"').replaceAll(r'\"', '"');
      if (next == text) break;
      text = next;
    }

    final idPattern = RegExp('"cardId"\\s*:\\s*"${RegExp.escape(cardId)}"');
    final anyCardId = RegExp(r'"cardId"\s*:');
    final widNumeric = RegExp(r'"?cardWid"?\s*:\s*"?(\d+)"?');
    final widGeneric = RegExp(r'"cardWid"\s*:\s*"([^"]+)"');

    for (final m in idPattern.allMatches(text)) {
      final afterLimit = (m.end + 2500).clamp(m.end, text.length);
      final nextCard = anyCardId.firstMatch(text.substring(m.end, afterLimit));
      final forwardEnd = nextCard != null ? m.end + nextCard.start : afterLimit;
      final forwardSlice = text.substring(m.end, forwardEnd);
      final fMatch = widNumeric.firstMatch(forwardSlice) ??
          widGeneric.firstMatch(forwardSlice);
      if (fMatch != null && fMatch.group(1)!.trim().isNotEmpty) {
        return fMatch.group(1)!.trim();
      }

      final beforeStart = (m.start - 2500).clamp(0, m.start);
      final backSlice = text.substring(beforeStart, m.start);
      final prevCards = anyCardId.allMatches(backSlice).toList();
      final slicedBack = prevCards.isNotEmpty
          ? backSlice.substring(prevCards.last.end)
          : backSlice;
      final bMatches = widNumeric.allMatches(slicedBack).toList();
      if (bMatches.isNotEmpty && bMatches.last.group(1)!.trim().isNotEmpty) {
        return bMatches.last.group(1)!.trim();
      }
      final bgMatches = widGeneric.allMatches(slicedBack).toList();
      if (bgMatches.isNotEmpty && bgMatches.last.group(1)!.trim().isNotEmpty) {
        return bgMatches.last.group(1)!.trim();
      }
    }

    return null;
  }

  static String? _findCardWidInValue(
    dynamic value,
    String cardId,
    List<Map<dynamic, dynamic>> ancestors,
  ) {
    if (value is Map) {
      if ('${value['cardId'] ?? ''}' == cardId) {
        final own = _nonEmptyWid(value['cardWid']);
        if (own != null) return own;
        for (var i = ancestors.length - 1;
            i >= 0 && i >= ancestors.length - 2;
            i--) {
          final parentWid = _nonEmptyWid(ancestors[i]['cardWid']);
          if (parentWid != null) return parentWid;
        }
      }
      final nextAncestors = [...ancestors, value];
      for (final entry in value.values) {
        final found = _findCardWidInValue(entry, cardId, nextAncestors);
        if (found != null) return found;
      }
    } else if (value is List) {
      for (final item in value) {
        final found = _findCardWidInValue(item, cardId, ancestors);
        if (found != null) return found;
      }
    } else if (value is String) {
      final trimmed = value.trimLeft();
      if ((trimmed.startsWith('{') || trimmed.startsWith('[')) &&
          trimmed.contains(cardId)) {
        try {
          final nested = jsonDecode(trimmed);
          final found = _findCardWidInValue(nested, cardId, ancestors);
          if (found != null) return found;
        } catch (_) {}
      }
    }
    return null;
  }

  static String? _nonEmptyWid(dynamic raw) {
    if (raw == null) return null;
    final s = '$raw'.trim();
    return s.isEmpty || s == 'null' ? null : s;
  }

  static String _stripHtml(String raw) => raw
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll(RegExp(r'&nbsp;', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'&#x[0-9a-fA-F]+;|&#\d+;|&[a-zA-Z]+;'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// 解析卡片正文，如 `余额 <span>0.60</span> 元` 或 `余额【116.25】元`。
  static BalanceItem? parseBalanceItem(String mainInfo, String subInfo) {
    final plain = _stripHtml(mainInfo)
        .replaceAll(RegExp(r'[【】]'), ' ')
        .replaceAll(',', '');
    final m = RegExp(r'-?\d+(?:\.\d+)?').firstMatch(plain);
    if (m == null) return null;
    // 副信息只保留含数字的更新时间；「网络认证计费余额」这类说明与标题重复，不显示。
    final note = _stripHtml(subInfo);
    return BalanceItem(
      amount: double.parse(m.group(0)!),
      note: RegExp(r'\d').hasMatch(note) ? note : null,
    );
  }
}
