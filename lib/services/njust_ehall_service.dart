import 'dart:convert';
import 'dart:typed_data';

import '../models/lost_found_item.dart';
import 'njust_session.dart';
import '../l10n/l10n.dart';

/// The portal answered with something that is not what was asked for.
class EhallException extends FormatException {
  const EhallException(super.message);
}

/// Client for NJUST eHall Lost & Found portal (`https://ehall.njust.edu.cn/publicappnew/sys/swzlxt/`).
/// Its session and requests also serve the other applications of the portal.
class NjustEhallService {
  NjustEhallService(this.session);

  final NjustSession session;

  static final Uri swzlMobileIndexUri = Uri.parse(
    'https://ehall.njust.edu.cn/publicappnew/sys/swzlxt/mobile/lostFound/index.html',
  );
  static final Uri swzlPcIndexUri = Uri.parse(
    'https://ehall.njust.edu.cn/publicappnew/sys/swzlxt/index.do?THEME=magenta&EMAP_LANG=zh',
  );
  static final Uri swzlWebPortalUri = swzlMobileIndexUri;

  static final Uri swzlMobileListUri = Uri.parse(
    'https://ehall.njust.edu.cn/publicappnew/sys/swzlxt/api/getLostAndFoundPagiNation.do',
  );
  static final Uri swzlMobileDetailUri = Uri.parse(
    'https://ehall.njust.edu.cn/publicappnew/sys/swzlxt/api/getItemDetailById.do',
  );

  static final Uri swzlCategoriesUri = Uri.parse(
    'https://ehall.njust.edu.cn/publicappnew/sys/swzlxt/itemFind/getAllItemTypes.do',
  );
  static final Uri swzlPcListUri = Uri.parse(
    'https://ehall.njust.edu.cn/publicappnew/sys/swzlxt/itemFind/getLostItems.do',
  );
  static final Uri swzlFoundDetailUri = Uri.parse(
    'https://ehall.njust.edu.cn/publicappnew/sys/swzlxt/modelpage/swzlxxgl/zl_select.do',
  );
  static final Uri swzlLostDetailUri = Uri.parse(
    'https://ehall.njust.edu.cn/publicappnew/sys/swzlxt/modelpage/xwxxgl/xwxx_select.do',
  );

  static Uri swzlPhotoUri(String token) => Uri.parse(
        'https://ehall.njust.edu.cn/publicappnew/sys/swzlxt/itemFind/itemPicShow/${Uri.encodeComponent(token)}.do',
      );

  static Uri swzlAttachmentsUri(String token) => Uri.parse(
        'https://ehall.njust.edu.cn/publicappnew/sys/emapcomponent/file/getUploadedAttachment/${Uri.encodeComponent(token)}.do',
      );

  bool _swzlReady = false;
  bool _pcSessionWarmed = false;
  bool _useWebVpnForEhall = false;
  final Map<String, Uint8List?> _photoCache = {};
  final Map<String, List<String>> _attachmentCache = {};

  Uri _effectiveReferer(Uri refererUri) => _useWebVpnForEhall
      ? session.resolveTargetUri(refererUri)
      : refererUri;

  Map<String, String> _ajaxHeaders(Uri refererUri) => {
        'Referer': _effectiveReferer(refererUri).toString(),
        'Origin': 'https://ehall.njust.edu.cn',
        'X-Requested-With': 'XMLHttpRequest',
        'Accept': 'application/json, text/javascript, */*; q=0.01',
      };

  static bool _looksLikeCasLogin(String body) {
    final lower = body.toLowerCase();
    return lower.contains('id="pwdfromid"') ||
        lower.contains('id="casloginform"') ||
        body.contains('<title>统一身份认证') ||
        (lower.contains('authserver') && lower.contains('pwdencryptsalt')) ||
        lower.contains('wengine-auth');
  }

  static bool _isImageBytes(Uint8List bytes) {
    if (bytes.length < 4) return false;
    // JPEG: FF D8 FF
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) return true;
    // PNG: 89 50 4E 47
    if (bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return true;
    }
    // GIF: 47 49 46
    if (bytes[0] == 0x47 && bytes[1] == 0x49 && bytes[2] == 0x46) return true;
    // WebP: RIFF....WEBP
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return true;
    }
    return false;
  }

  static bool _looksLikeJsonBytes(Uint8List bytes, String? contentType) {
    if (_isImageBytes(bytes)) return false;
    final ct = (contentType ?? '').toLowerCase();
    if (ct.startsWith('image/')) return false;
    final text = NjustSession.decodeResponseBytes(
      bytes,
      contentType: contentType,
    ).trimLeft();
    return text.startsWith('{') || text.startsWith('[');
  }

  Future<HttpFetchResult> _sendGet(
    Uri uri, {
    Map<String, String>? headers,
  }) async {
    try {
      return await session.getResponse(
        uri,
        headers: headers,
        bypassWebVpn: !_useWebVpnForEhall,
      );
    } on IdsLoginException {
      rethrow;
    } on FormatException {
      rethrow;
    } catch (e) {
      if (!_useWebVpnForEhall && session.useWebVpn) {
        session.log.warn('EHALL', '直连 ehall 失败，尝试通过 WebVPN 重试: $e');
        _useWebVpnForEhall = true;
        return session.getResponse(
          uri,
          headers: headers,
          bypassWebVpn: false,
        );
      }
      rethrow;
    }
  }

  Future<HttpFetchResult> _sendPost(
    Uri uri,
    Map<String, String> fields, {
    Map<String, String>? headers,
  }) async {
    try {
      return await session.postFormResponse(
        uri,
        fields,
        headers: headers,
        bypassWebVpn: !_useWebVpnForEhall,
      );
    } on IdsLoginException {
      rethrow;
    } on FormatException {
      rethrow;
    } catch (e) {
      if (!_useWebVpnForEhall && session.useWebVpn) {
        session.log.warn('EHALL', '直连 ehall POST 失败，尝试通过 WebVPN 重试: $e');
        _useWebVpnForEhall = true;
        return session.postFormResponse(
          uri,
          fields,
          headers: headers,
          bypassWebVpn: false,
        );
      }
      rethrow;
    }
  }

  /// Ensures authenticated eHall session cookies for `swzlxt` via mobile entry with PC fallback.
  Future<void> ensureSwzlSession({bool force = false}) async {
    if (_swzlReady && !force) return;

    final mobileRes = await _sendGet(swzlMobileIndexUri);
    final mobileResp = mobileRes.response;
    final mobileCt = (mobileResp.headers['content-type'] ?? '').toLowerCase();
    final mobileIsImg =
        _isImageBytes(mobileResp.bodyBytes) || mobileCt.startsWith('image/');
    final mobileBody = mobileIsImg
        ? ''
        : NjustSession.decodeResponseBytes(
            mobileResp.bodyBytes,
            contentType: mobileResp.headers['content-type'],
          );

    if (!mobileIsImg && _looksLikeCasLogin(mobileBody)) {
      throw IdsLoginException(appL10n.svcEhall3);
    }

    session.log.info(
      'EHALL',
      'mobile bootstrap status=${mobileResp.statusCode} final=${mobileRes.finalUri} cookies=${session.cookieJar.cookieNamesFor(mobileRes.finalUri)}',
    );

    if (mobileResp.statusCode < 400 && !mobileIsImg) {
      _swzlReady = true;
      return;
    }

    // Fallback to PC entry page if mobile entry returned error/image.
    await _ensurePcSwzlSession();
    _swzlReady = true;
  }

  Future<void> _ensurePcSwzlSession() async {
    if (_pcSessionWarmed) return;
    await openApp(swzlPcIndexUri);
    _pcSessionWarmed = true;
  }

  /// Opens the page of an application, which its requests need to be answered.
  Future<void> openApp(Uri indexUri) async {
    final pcRes = await _sendGet(indexUri);
    final pcResp = pcRes.response;
    final pcCt = (pcResp.headers['content-type'] ?? '').toLowerCase();
    final pcIsImg =
        _isImageBytes(pcResp.bodyBytes) || pcCt.startsWith('image/');
    final pcBody = pcIsImg
        ? ''
        : NjustSession.decodeResponseBytes(
            pcResp.bodyBytes,
            contentType: pcResp.headers['content-type'],
          );
    if (!pcIsImg && _looksLikeCasLogin(pcBody)) {
      throw IdsLoginException(appL10n.svcEhall4);
    }
    session.log.info(
      'EHALL',
      'pc bootstrap status=${pcResp.statusCode} final=${pcRes.finalUri} cookies=${session.cookieJar.cookieNamesFor(pcRes.finalUri)}',
    );
    if (pcResp.statusCode >= 400 || pcIsImg) {
      throw EhallException(appL10n.svcEhall5(pcResp.statusCode));
    }
    // Only this lets the session use the application (it changes the cookie
    // `_WEU`); without it most requests are refused with 403 and a picture.
    // “noraml” is how the school spells it.
    final routes = await _sendGet(
      indexUri.resolve('configSet/noraml/getRouteConfig.do'),
      headers: _ajaxHeaders(indexUri),
    );
    if (routes.response.statusCode != 200) {
      session.log.warn(
        'EHALL',
        '应用授权请求失败 status=${routes.response.statusCode}',
      );
    }
  }

  /// Asks an application of the portal for something; repeats the request when
  /// it only led through the sign-in. See [postOnce] for sending something.
  Future<dynamic> postJson(
    Uri uri,
    Map<String, String> fields, {
    required Uri refererUri,
  }) async {
    final hdrs = _ajaxHeaders(refererUri);
    var res = await _sendPost(uri, fields, headers: hdrs);

    // If first POST triggered a CAS 302 dance (converted POST->GET on hop), replay POST once.
    if (res.redirectCount > 0 &&
        (res.response.statusCode != 200 ||
            !_looksLikeJsonBytes(
              res.response.bodyBytes,
              res.response.headers['content-type'],
            ))) {
      if (!_isImageBytes(res.response.bodyBytes)) {
        final hopText = NjustSession.decodeResponseBytes(
          res.response.bodyBytes,
          contentType: res.response.headers['content-type'],
        );
        if (_looksLikeCasLogin(hopText)) {
          throw IdsLoginException(appL10n.svcEhall6);
        }
      }
      session.log.info('EHALL', '检测到跳转后会话建立，重放 POST $uri');
      res = await _sendPost(uri, fields, headers: hdrs);
    }

    final resp = res.response;
    final ct = (resp.headers['content-type'] ?? '').toLowerCase();
    if (_isImageBytes(resp.bodyBytes) || ct.startsWith('image/')) {
      session.log.warn(
        'EHALL',
        '接口返回异常图片响应 status=${resp.statusCode} ct=$ct final=${res.finalUri}',
      );
      throw EhallException(appL10n.svcEhall9(resp.statusCode));
    }

    final body = NjustSession.decodeResponseBytes(
      resp.bodyBytes,
      contentType: resp.headers['content-type'],
    );
    if (_looksLikeCasLogin(body)) {
      throw IdsLoginException(appL10n.svcEhall10);
    }
    if (resp.statusCode != 200) {
      throw EhallException(appL10n.svcEhall11(resp.statusCode));
    }
    final trimmed = body.trimLeft();
    if (!trimmed.startsWith('{') && !trimmed.startsWith('[')) {
      throw EhallException(appL10n.svcEhall12(resp.statusCode));
    }
    return jsonDecode(trimmed);
  }

  /// Loads Lost & Found item categories from `itemFind/getAllItemTypes.do`.
  Future<List<LostFoundCategory>> fetchCategories() async {
    await ensureSwzlSession();
    try {
      await _ensurePcSwzlSession();
      var res = await _sendGet(
        swzlCategoriesUri,
        headers: _ajaxHeaders(swzlMobileIndexUri),
      );
      if (res.response.statusCode == 200 &&
          _looksLikeJsonBytes(
            res.response.bodyBytes,
            res.response.headers['content-type'],
          )) {
        final body = NjustSession.decodeResponseBytes(
          res.response.bodyBytes,
          contentType: res.response.headers['content-type'],
        );
        final decoded = jsonDecode(body);
        final rows = (decoded is Map)
            ? (((decoded['datas'] as Map?)?['code'] as Map?)?['rows'] as List?)
            : null;
        if (rows != null && rows.isNotEmpty) {
          final list = <LostFoundCategory>[
            const LostFoundCategory(id: 'all', name: '全部类型'),
          ];
          for (final row in rows) {
            if (row is! Map) continue;
            final id = (row['id'] ?? row['ID'] ?? '').toString().trim();
            final name = (row['name'] ?? row['NAME'] ?? '').toString().trim();
            if (id.isEmpty || name.isEmpty) continue;
            list.add(LostFoundCategory(id: id, name: name));
          }
          if (list.length > 1) return list;
        }
      } else if (!_isImageBytes(res.response.bodyBytes)) {
        final body = NjustSession.decodeResponseBytes(
          res.response.bodyBytes,
          contentType: res.response.headers['content-type'],
        );
        if (_looksLikeCasLogin(body)) {
          throw IdsLoginException(appL10n.svcEhall14);
        }
      }
    } on IdsLoginException {
      rethrow;
    } catch (_) {}
    return LostFoundCategory.defaultCategories;
  }

  /// Queries paginated Lost (`sw`) or Found (`zl`) posts via mobile `api/getLostAndFoundPagiNation.do`
  /// with automatic fallback to `itemFind/getLostItems.do`.
  Future<LostFoundPageResult> fetchItems({
    required LostFoundPostType postType,
    String itemType = 'all',
    String searchText = '',
    int pageNumber = 1,
    int pageSize = 15,
  }) async {
    await ensureSwzlSession();
    final normalizedSearch = searchText
        .trim()
        .replaceAll(RegExp(r'[，；;,\s]+'), ',');
    final params = <String, String>{
      'itemType': itemType,
      'type': postType.apiValue,
      'searchText': normalizedSearch,
      'pageSize': '$pageSize',
      'pageNumber': '$pageNumber',
    };

    dynamic decoded;
    try {
      decoded = await postJson(
        swzlMobileListUri,
        params,
        refererUri: swzlMobileIndexUri,
      );
      final parsedMobile = _extractListPayload(decoded);
      if (parsedMobile != null) {
        return _buildPageResult(
          rawItems: parsedMobile.rows,
          total: parsedMobile.total ?? parsedMobile.rows.length,
          postType: postType,
          pageNumber: pageNumber,
          pageSize: pageSize,
        );
      }
      throw FormatException(appL10n.svcEhall15);
    } on IdsLoginException {
      rethrow;
    } catch (e) {
      session.log.warn('EHALL', '移动端列表接口失败，切换 PC 接口回退: $e');
      await _ensurePcSwzlSession();
      decoded = await postJson(
        swzlPcListUri,
        params,
        refererUri: swzlPcIndexUri,
      );
      final parsedPc = _extractListPayload(decoded);
      if (parsedPc == null) {
        throw FormatException(appL10n.svcEhall17);
      }
      return _buildPageResult(
        rawItems: parsedPc.rows,
        total: parsedPc.total ?? parsedPc.rows.length,
        postType: postType,
        pageNumber: pageNumber,
        pageSize: pageSize,
      );
    }
  }

  static ({List<dynamic> rows, int? total})? _extractListPayload(
    dynamic decoded,
  ) {
    if (decoded is! Map) return null;
    final map = Map<String, dynamic>.from(decoded);

    if (map['items'] is List) {
      return (
        rows: map['items'] as List,
        total: _parseInt(map['total'] ?? map['totalSize']),
      );
    }
    if (map['rows'] is List) {
      return (
        rows: map['rows'] as List,
        total: _parseInt(map['total'] ?? map['totalSize']),
      );
    }

    final datas = map['datas'];
    if (datas is Map) {
      if (datas['rows'] is List) {
        return (
          rows: datas['rows'] as List,
          total: _parseInt(datas['totalSize'] ?? datas['total']),
        );
      }
      for (final val in datas.values) {
        if (val is Map && val['rows'] is List) {
          return (
            rows: val['rows'] as List,
            total: _parseInt(val['totalSize'] ?? val['total']),
          );
        }
      }
    }

    final data = map['data'];
    if (data is Map) {
      final list = data['rows'] ?? data['items'] ?? data['list'];
      if (list is List) {
        return (
          rows: list,
          total: _parseInt(data['total'] ?? data['totalSize']),
        );
      }
    } else if (data is List) {
      return (rows: data, total: _parseInt(map['total'] ?? map['totalSize']));
    }

    return null;
  }

  static LostFoundPageResult _buildPageResult({
    required List<dynamic> rawItems,
    required int total,
    required LostFoundPostType postType,
    required int pageNumber,
    required int pageSize,
  }) {
    final items = <LostFoundItem>[];
    for (final raw in rawItems) {
      if (raw is! Map) continue;
      final map = Map<String, dynamic>.from(raw);
      final wid = _firstNonEmpty(map, ['WID', 'wid', 'ID', 'id']);
      if (wid.isEmpty) continue;
      final catId = _firstNonEmpty(map, ['WPLX', 'wplx', 'itemType']);
      final catDisplay = _firstNonEmpty(map, ['WPLX_DISPLAY']);
      final resolvedCatLabel = catDisplay.isNotEmpty
          ? catDisplay
          : LostFoundCategory.labelForId(catId);
      final contactTypeDisplay = _firstNonEmpty(map, ['LXFSLX_DISPLAY']);
      final contactTypeCode = _firstNonEmpty(map, ['LXFSLX']);
      final resolvedContactType = contactTypeDisplay.isNotEmpty
          ? contactTypeDisplay
          : (LostFoundItem.contactTypeLabelForCode(contactTypeCode).isNotEmpty
              ? LostFoundItem.contactTypeLabelForCode(contactTypeCode)
              : contactTypeCode);
      final contactInfo = _firstNonEmpty(
        map,
        ['LXFS', 'LXFS_SJ', 'LXFS_WX', 'LXFS_QQ', 'LXFS_YX'],
      );
      final title = _firstNonEmpty(map, ['BT', 'bt']);
      items.add(
        LostFoundItem(
          wid: wid,
          postType: postType,
          title: title.isNotEmpty ? title : appL10n.svcEhall18,
          description: _firstNonEmpty(map, ['WPMS', 'wpms']),
          publishTime: _formatTime(_firstNonEmpty(map, ['FBSJ', 'SJ', 'fbsj'])),
          photoToken: _firstNonEmpty(map, ['WPZP', 'wpzp']),
          categoryId: catId,
          categoryLabel: resolvedCatLabel,
          pickupLocation: _firstNonEmpty(map, ['LQDD', 'lqdd']),
          contactName: _firstNonEmpty(map, ['LXRXM', 'lxrxm']),
          contactInfo: contactInfo,
          contactType: resolvedContactType,
          cardName: _firstNonEmpty(map, ['KPXM', 'kpxm']),
          cardNumber: _firstNonEmpty(map, ['KPHM', 'kphm']),
          place: _firstNonEmpty(map, ['DSDD', 'SJDD', 'JSDD', 'DD']),
          statusLabel: _firstNonEmpty(map, ['ZT_DISPLAY', 'ZT', 'zt']),
        ),
      );
    }

    return LostFoundPageResult(
      items: items,
      total: total,
      pageNumber: pageNumber,
      pageSize: pageSize,
    );
  }

  /// What the user has posted.
  Future<LostFoundPageResult> fetchMyItems({
    required LostFoundPostType postType,
    int pageNumber = 1,
    int pageSize = 15,
  }) async {
    await ensureSwzlSession();
    final decoded = await postJson(
      _swzl('api/getMyItemPagination.do'),
      {
        // Unlike everywhere else, this list calls lost items “xw”.
        'type': postType == LostFoundPostType.found ? 'zl' : 'xw',
        'pageNumber': '$pageNumber',
        'pageSize': '$pageSize',
      },
      refererUri: swzlMobileIndexUri,
    );
    final payload = _extractListPayload(decoded);
    if (payload == null) throw FormatException(appL10n.svcEhall15);
    return _buildPageResult(
      rawItems: payload.rows,
      total: payload.total ?? payload.rows.length,
      postType: postType,
      pageNumber: pageNumber,
      pageSize: pageSize,
    );
  }

  /// Whether the school has deleted the user's [item].
  Future<bool> deleteMyItem(LostFoundItem item) async {
    await ensureSwzlSession();
    final result = await _sendGet(
      _swzl('api/itemRemoveByWid.do').replace(
        queryParameters: {'WID': item.wid, 'type': item.postType.apiValue},
      ),
      headers: _ajaxHeaders(swzlMobileIndexUri),
    );
    final body = NjustSession.decodeResponseBytes(
      result.response.bodyBytes,
      contentType: result.response.headers['content-type'],
    );
    if (_looksLikeCasLogin(body)) throw IdsLoginException(appL10n.svcEhall10);
    return switch (_tryDecode(body)) {
      {'success': final Object success} => '$success' == 'true',
      _ => false,
    };
  }

  /// The name the school has for the user. Opens the pages that publishing
  /// needs, so nothing has to be repeated when the post is sent.
  Future<String> preparePublishing() async {
    // The session may have ended while the post was being written.
    _pcSessionWarmed = false;
    await ensureSwzlSession(force: true);
    await _ensurePcSwzlSession();
    return fetchUserName(refererUri: swzlPcIndexUri);
  }

  /// The name the school has for the user, empty if it does not say.
  Future<String> fetchUserName({required Uri refererUri}) async {
    final decoded = await postJson(
      _swzl('sys/itservicecommon/api/getUserDetails.do', isShared: true),
      const {},
      refererUri: refererUri,
    );
    return switch (decoded) {
      {'userName': final Object name} => '$name',
      _ => '',
    };
  }

  /// Posts [fields] once, whatever happens. Null when the school may have it
  /// although it did not say so.
  Future<({int status, Object? json})?> postOnce(
    Uri uri,
    Map<String, String> fields, {
    required Uri refererUri,
  }) async {
    final result = await session.postEncodedFormResponse(
      uri,
      Uri(queryParameters: fields).query,
      headers: _ajaxHeaders(refererUri),
      bypassWebVpn: !_useWebVpnForEhall,
    );
    final status = result.response.statusCode;
    // After an error of the server the post may be there all the same.
    if (result.redirectCount > 0 || status >= 500) return null;
    return (
      status: status,
      json: _tryDecode(
        NjustSession.decodeResponseBytes(
          result.response.bodyBytes,
          contentType: result.response.headers['content-type'],
        ),
      ),
    );
  }

  /// Sends [draft] once. True when the school confirms it, false when it
  /// refuses, null when the answer says neither.
  Future<bool?> publish(LostFoundDraft draft) async {
    final isFound = draft.postType == LostFoundPostType.found;
    final answer = await postOnce(
      _swzl(
        isFound
            ? 'modelpage/swzlxxgl/zl_insert.do'
            : 'modelpage/xwxxgl/xwxx_insert.do',
      ),
      draft.toFields(),
      refererUri: swzlPcIndexUri,
    );
    return switch (answer) {
      null => null,
      (status: != 200, json: _) => false,
      (status: _, json: {'code': final Object code}) => '$code' == '0',
      _ => null,
    };
  }

  static Uri _swzl(String path, {bool isShared = false}) => Uri.parse(
        'https://ehall.njust.edu.cn/publicappnew/'
        '${isShared ? '' : 'sys/swzlxt/'}$path',
      );

  static Object? _tryDecode(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      return null;
    }
  }

  /// Fetches full item detail (`api/getItemDetailById.do` with `zl_select.do`/`xwxx_select.do` fallback)
  /// and attachment URLs.
  Future<LostFoundItem> fetchItemDetail(LostFoundItem item) async {
    await ensureSwzlSession();
    var enriched = item;

    Map<String, dynamic>? detailMap;
    try {
      final mobileDecoded = await postJson(
        swzlMobileDetailUri,
        {
          'WID': item.wid,
          'wid': item.wid,
          'type': item.postType.apiValue,
        },
        refererUri: swzlMobileIndexUri,
      );
      detailMap = _extractDetailMap(mobileDecoded, preferredKey: null);
    } on IdsLoginException {
      rethrow;
    } catch (_) {}

    if (detailMap != null) {
      enriched = _mergeDetailMap(enriched, detailMap);
    }

    final needsPcFallback = detailMap == null ||
        (enriched.contactInfo.isEmpty &&
            enriched.pickupLocation.isEmpty &&
            enriched.description.isEmpty);
    if (needsPcFallback) {
      try {
        await _ensurePcSwzlSession();
        final isFound = item.postType == LostFoundPostType.found;
        final uri = isFound ? swzlFoundDetailUri : swzlLostDetailUri;
        final key = isFound ? 'zl_select' : 'xwxx_select';
        final pcDecoded = await postJson(
          uri,
          {'WID': item.wid},
          refererUri: swzlPcIndexUri,
        );
        final pcMap = _extractDetailMap(pcDecoded, preferredKey: key);
        if (pcMap != null) {
          enriched = _mergeDetailMap(enriched, pcMap);
        }
      } on IdsLoginException {
        rethrow;
      } catch (_) {}
    }

    if (enriched.hasValidPhoto) {
      final urls = await fetchAttachmentUrls(enriched.photoToken);
      if (urls.isNotEmpty) {
        enriched = enriched.copyWith(attachmentUrls: urls);
      }
    }

    return enriched;
  }

  static Map<String, dynamic>? _extractDetailMap(
    dynamic decoded, {
    required String? preferredKey,
  }) {
    if (decoded is! Map) return null;
    final map = Map<String, dynamic>.from(decoded);
    final datas = map['datas'];
    if (datas is Map) {
      if (preferredKey != null && datas[preferredKey] is Map) {
        final rows = (datas[preferredKey] as Map)['rows'];
        if (rows is List && rows.isNotEmpty && rows.first is Map) {
          return Map<String, dynamic>.from(rows.first as Map);
        }
      }
      if (datas['rows'] is List && (datas['rows'] as List).isNotEmpty) {
        final first = (datas['rows'] as List).first;
        if (first is Map) return Map<String, dynamic>.from(first);
      }
      for (final v in datas.values) {
        if (v is Map && v['rows'] is List && (v['rows'] as List).isNotEmpty) {
          final first = (v['rows'] as List).first;
          if (first is Map) return Map<String, dynamic>.from(first);
        }
      }
      if (datas.containsKey('WID') ||
          datas.containsKey('BT') ||
          datas.containsKey('WPMS')) {
        return Map<String, dynamic>.from(datas);
      }
    }
    final data = map['data'];
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    if (map.containsKey('WID') ||
        map.containsKey('wid') ||
        map.containsKey('BT') ||
        map.containsKey('WPMS')) {
      return map;
    }
    return null;
  }

  static LostFoundItem _mergeDetailMap(
    LostFoundItem item,
    Map<String, dynamic> map,
  ) {
    final title = _firstNonEmpty(map, ['BT', 'bt']);
    final desc = _firstNonEmpty(map, ['WPMS', 'wpms']);
    final fbsj = _firstNonEmpty(map, ['FBSJ', 'SJ', 'fbsj']);
    final wpzp = _firstNonEmpty(map, ['WPZP', 'wpzp']);
    final wplx = _firstNonEmpty(map, ['WPLX', 'wplx', 'itemType']);
    final wplxDisplay = _firstNonEmpty(map, ['WPLX_DISPLAY']);
    final lqdd = _firstNonEmpty(map, ['LQDD', 'lqdd']);
    final lxrxm = _firstNonEmpty(map, ['LXRXM', 'lxrxm']);
    final lxfs = _firstNonEmpty(
      map,
      ['LXFS', 'LXFS_SJ', 'LXFS_WX', 'LXFS_QQ', 'LXFS_YX'],
    );
    final lxfslxDisplay = _firstNonEmpty(map, ['LXFSLX_DISPLAY']);
    final lxfslx = _firstNonEmpty(map, ['LXFSLX']);
    final kpxm = _firstNonEmpty(map, ['KPXM', 'kpxm']);
    final kphm = _firstNonEmpty(map, ['KPHM', 'kphm']);
    final place = _firstNonEmpty(map, ['DSDD', 'SJDD', 'JSDD', 'DD']);
    final status = _firstNonEmpty(map, ['ZT_DISPLAY', 'ZT', 'zt']);

    final resolvedCategory = wplxDisplay.isNotEmpty
        ? wplxDisplay
        : (wplx.isNotEmpty ? LostFoundCategory.labelForId(wplx) : '');
    final resolvedContactType = lxfslxDisplay.isNotEmpty
        ? lxfslxDisplay
        : (LostFoundItem.contactTypeLabelForCode(lxfslx).isNotEmpty
            ? LostFoundItem.contactTypeLabelForCode(lxfslx)
            : lxfslx);

    return item.copyWith(
      title: title.isNotEmpty ? title : null,
      description: desc.isNotEmpty ? desc : null,
      publishTime: fbsj.isNotEmpty ? _formatTime(fbsj) : null,
      photoToken: wpzp.isNotEmpty ? wpzp : null,
      categoryId: wplx.isNotEmpty ? wplx : null,
      categoryLabel: resolvedCategory.isNotEmpty ? resolvedCategory : null,
      pickupLocation: lqdd.isNotEmpty ? lqdd : null,
      contactName: lxrxm.isNotEmpty ? lxrxm : null,
      contactInfo: lxfs.isNotEmpty ? lxfs : null,
      contactType: resolvedContactType.isNotEmpty ? resolvedContactType : null,
      cardName: kpxm.isNotEmpty ? kpxm : null,
      cardNumber: kphm.isNotEmpty ? kphm : null,
      place: place.isNotEmpty ? place : null,
      statusLabel: status.isNotEmpty ? status : null,
    );
  }

  /// Addresses of the pictures behind [photoToken], none if it fails.
  Future<List<String>> fetchAttachmentUrls(String photoToken) async {
    final trimmed = photoToken.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') return const [];
    final cached = _attachmentCache[trimmed];
    if (cached != null) return cached;

    try {
      final decoded = await postJson(
        swzlAttachmentsUri(trimmed),
        const {},
        refererUri: swzlMobileIndexUri,
      );
      final rawAtts = (decoded is Map) ? decoded['items'] as List? : null;
      if (rawAtts != null && rawAtts.isNotEmpty) {
        final urls = <String>[];
        for (final a in rawAtts) {
          if (a is! Map) continue;
          final fileUrl = _str(a['fileUrl']);
          if (fileUrl.isEmpty) continue;
          urls.add(
            Uri.parse('https://ehall.njust.edu.cn').resolve(fileUrl).toString(),
          );
        }
        _attachmentCache[trimmed] = urls;
        return urls;
      }
    } catch (_) {}
    return const [];
  }

  /// Fetches authenticated photo bytes (accepting either a raw `WPZP` token or a `fileUrl`).
  Future<Uint8List?> fetchItemPhotoBytes(String photoTokenOrUrl) async {
    final trimmed = photoTokenOrUrl.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') return null;
    if (_photoCache.containsKey(trimmed)) {
      return _photoCache[trimmed];
    }

    await ensureSwzlSession();
    final isUrlOrPath = trimmed.startsWith('http://') ||
        trimmed.startsWith('https://') ||
        trimmed.startsWith('/');

    Uint8List? bytes;
    if (isUrlOrPath) {
      final resolved = Uri.parse('https://ehall.njust.edu.cn').resolve(trimmed);
      final httpsUri = resolved.scheme == 'http' &&
              resolved.host.toLowerCase() == 'ehall.njust.edu.cn'
          ? resolved.replace(scheme: 'https')
          : resolved;
      bytes = await _downloadVerifiedImage(httpsUri);
    } else {
      final attachmentUrls = await fetchAttachmentUrls(trimmed);
      for (final url in attachmentUrls) {
        bytes = await _downloadVerifiedImage(Uri.parse(url));
        if (bytes != null) break;
      }
      bytes ??= await _downloadVerifiedImage(swzlPhotoUri(trimmed));
    }

    if (_photoCache.length >= 60) {
      _photoCache.remove(_photoCache.keys.first);
    }
    _photoCache[trimmed] = bytes;
    return bytes;
  }

  Future<Uint8List?> _downloadVerifiedImage(Uri uri) async {
    final headers = {'Referer': _effectiveReferer(swzlMobileIndexUri).toString()};
    final bytes = await session.getBytes(
      uri,
      headers: headers,
      bypassWebVpn: !_useWebVpnForEhall,
    );
    if (bytes == null || !_isImageBytes(bytes)) {
      return null;
    }
    return bytes;
  }

  static String _firstNonEmpty(Map<String, dynamic> map, List<String> keys) {
    for (final k in keys) {
      final v = _str(map[k]);
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  static String _str(Object? val) {
    if (val == null) return '';
    final s = val.toString().trim();
    return s.toLowerCase() == 'null' ? '' : s;
  }

  static int? _parseInt(Object? val) {
    if (val is int) return val;
    if (val is num) return val.toInt();
    return int.tryParse(val?.toString() ?? '');
  }

  static String _formatTime(String raw) =>
      raw.length >= 19 ? raw.substring(0, 19) : raw;
}
