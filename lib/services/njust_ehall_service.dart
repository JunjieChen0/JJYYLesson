import 'dart:convert';
import 'dart:typed_data';

import '../models/lost_found_item.dart';
import 'njust_session.dart';

/// Client for NJUST eHall Lost & Found portal (`http://ehall.njust.edu.cn/publicappnew/sys/swzlxt/`).
class NjustEhallService {
  NjustEhallService(this.session);

  final NjustSession session;

  static final Uri swzlAppShowUri = Uri.parse(
    'http://ehall.njust.edu.cn/appShow?appId=4672504622173902',
  );
  static final Uri swzlIndexUri = Uri.parse(
    'http://ehall.njust.edu.cn/publicappnew/sys/swzlxt/index.do?THEME=magenta&EMAP_LANG=zh',
  );
  static final Uri swzlWebPortalUri = Uri.parse(
    'http://ehall.njust.edu.cn/publicappnew/sys/swzlxt/index.do?THEME=magenta&EMAP_LANG=zh#/lostHeader',
  );
  static final Uri swzlCategoriesUri = Uri.parse(
    'http://ehall.njust.edu.cn/publicappnew/sys/swzlxt/itemFind/getAllItemTypes.do',
  );
  static final Uri swzlItemsUri = Uri.parse(
    'http://ehall.njust.edu.cn/publicappnew/sys/swzlxt/itemFind/getLostItems.do',
  );
  static final Uri swzlFoundDetailUri = Uri.parse(
    'http://ehall.njust.edu.cn/publicappnew/sys/swzlxt/modelpage/swzlxxgl/zl_select.do',
  );
  static final Uri swzlLostDetailUri = Uri.parse(
    'http://ehall.njust.edu.cn/publicappnew/sys/swzlxt/modelpage/xwxxgl/xwxx_select.do',
  );

  static Uri swzlPhotoUri(String token) => Uri.parse(
        'http://ehall.njust.edu.cn/publicappnew/sys/swzlxt/itemFind/itemPicShow/${Uri.encodeComponent(token)}.do',
      );

  static Uri swzlAttachmentsUri(String token) => Uri.parse(
        'http://ehall.njust.edu.cn/publicappnew/sys/emapcomponent/file/getUploadedAttachment/${Uri.encodeComponent(token)}.do',
      );

  bool _swzlReady = false;
  final Map<String, Uint8List?> _photoCache = {};

  Map<String, String> get _ajaxHeaders => {
        'Referer': session.resolveTargetUri(swzlIndexUri).toString(),
        'X-Requested-With': 'XMLHttpRequest',
      };

  static bool _looksLikeCasLogin(String body) {
    final lower = body.toLowerCase();
    return lower.contains('id="pwdfromid"') ||
        lower.contains('id="casloginform"') ||
        body.contains('<title>统一身份认证') ||
        (lower.contains('authserver') && lower.contains('pwdencryptsalt'));
  }

  /// Ensures authenticated eHall `_WEU` / `MOD_AUTH_CAS` cookies for `swzlxt`.
  Future<void> ensureSwzlSession({bool force = false}) async {
    if (_swzlReady && !force) return;
    final html = await session.getHtml(swzlAppShowUri);
    if (_looksLikeCasLogin(html)) {
      throw const IdsLoginException('统一身份认证会话已失效，请重新登录');
    }
    if (!html.contains('swzlxt') && !html.contains('itemFind')) {
      final fallbackHtml = await session.getHtml(swzlIndexUri);
      if (_looksLikeCasLogin(fallbackHtml)) {
        throw const IdsLoginException('统一身份认证会话已失效，请重新登录');
      }
    }
    _swzlReady = true;
  }

  /// Loads Lost & Found item categories from `itemFind/getAllItemTypes.do`.
  Future<List<LostFoundCategory>> fetchCategories() async {
    await ensureSwzlSession();
    var body = await session.getHtml(swzlCategoriesUri, headers: _ajaxHeaders);
    if (_looksLikeCasLogin(body)) {
      await ensureSwzlSession(force: true);
      body = await session.getHtml(swzlCategoriesUri, headers: _ajaxHeaders);
      if (_looksLikeCasLogin(body)) {
        throw const IdsLoginException('统一身份认证会话已失效，请重新登录');
      }
    }

    try {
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
    } catch (_) {}
    return LostFoundCategory.defaultCategories;
  }

  /// Queries paginated Lost (`sw`) or Found (`zl`) posts via `itemFind/getLostItems.do`.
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

    var body = await session.postFormHtml(
      swzlItemsUri,
      params,
      headers: _ajaxHeaders,
    );
    if (_looksLikeCasLogin(body)) {
      await ensureSwzlSession(force: true);
      body = await session.postFormHtml(
        swzlItemsUri,
        params,
        headers: _ajaxHeaders,
      );
      if (_looksLikeCasLogin(body)) {
        throw const IdsLoginException('统一身份认证会话已失效，请重新登录');
      }
    }

    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('失物招领返回格式异常');
    }
    final rawItems = decoded['items'] as List? ?? const [];
    final total = _parseInt(decoded['total']) ?? rawItems.length;
    final items = <LostFoundItem>[];
    for (final raw in rawItems) {
      if (raw is! Map) continue;
      final map = Map<String, dynamic>.from(raw);
      final wid = _str(map['WID']);
      if (wid.isEmpty) continue;
      items.add(
        LostFoundItem(
          wid: wid,
          postType: postType,
          title: _str(map['BT']).isNotEmpty ? _str(map['BT']) : '未命名物品',
          description: _str(map['WPMS']),
          publishTime: _formatTime(_str(map['FBSJ'])),
          photoToken: _str(map['WPZP']),
          categoryId: _str(map['WPLX']),
          categoryLabel: _str(map['WPLX_DISPLAY']),
          pickupLocation: _str(map['LQDD']),
          contactName: _str(map['LXRXM']),
          contactInfo: _str(map['LXFS']),
          contactType: _str(map['LXFSLX_DISPLAY']).isNotEmpty
              ? _str(map['LXFSLX_DISPLAY'])
              : _str(map['LXFSLX']),
          cardName: _str(map['KPXM']),
          cardNumber: _str(map['KPHM']),
          place: _str(map['DSDD']).isNotEmpty
              ? _str(map['DSDD'])
              : (_str(map['SJDD']).isNotEmpty
                  ? _str(map['SJDD'])
                  : _str(map['JSDD'])),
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

  /// Fetches full item detail (`zl_select.do` / `xwxx_select.do`) and attachment URLs.
  Future<LostFoundItem> fetchItemDetail(LostFoundItem item) async {
    await ensureSwzlSession();
    final isFound = item.postType == LostFoundPostType.found;
    final uri = isFound ? swzlFoundDetailUri : swzlLostDetailUri;
    final key = isFound ? 'zl_select' : 'xwxx_select';

    final body = await session.postFormHtml(
      uri,
      {'WID': item.wid},
      headers: _ajaxHeaders,
    );
    if (_looksLikeCasLogin(body)) {
      throw const IdsLoginException('统一身份认证会话已失效，请重新登录');
    }

    var enriched = item;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        final rows = ((decoded['datas'] as Map?)?[key] as Map?)?['rows'];
        if (rows is List && rows.isNotEmpty && rows.first is Map) {
          final map = Map<String, dynamic>.from(rows.first as Map);
          enriched = item.copyWith(
            title: _str(map['BT']).isNotEmpty ? _str(map['BT']) : null,
            description:
                _str(map['WPMS']).isNotEmpty ? _str(map['WPMS']) : null,
            publishTime: _str(map['FBSJ']).isNotEmpty
                ? _formatTime(_str(map['FBSJ']))
                : null,
            photoToken: _str(map['WPZP']).isNotEmpty ? _str(map['WPZP']) : null,
            categoryId: _str(map['WPLX']).isNotEmpty ? _str(map['WPLX']) : null,
            categoryLabel: _str(map['WPLX_DISPLAY']).isNotEmpty
                ? _str(map['WPLX_DISPLAY'])
                : null,
            pickupLocation:
                _str(map['LQDD']).isNotEmpty ? _str(map['LQDD']) : null,
            contactName:
                _str(map['LXRXM']).isNotEmpty ? _str(map['LXRXM']) : null,
            contactInfo:
                _str(map['LXFS']).isNotEmpty ? _str(map['LXFS']) : null,
            contactType: _str(map['LXFSLX_DISPLAY']).isNotEmpty
                ? _str(map['LXFSLX_DISPLAY'])
                : (_str(map['LXFSLX']).isNotEmpty ? _str(map['LXFSLX']) : null),
            cardName: _str(map['KPXM']).isNotEmpty ? _str(map['KPXM']) : null,
            cardNumber:
                _str(map['KPHM']).isNotEmpty ? _str(map['KPHM']) : null,
            place: _str(map['DSDD']).isNotEmpty
                ? _str(map['DSDD'])
                : (_str(map['SJDD']).isNotEmpty
                    ? _str(map['SJDD'])
                    : (_str(map['JSDD']).isNotEmpty ? _str(map['JSDD']) : null)),
          );
        }
      }
    } catch (_) {}

    if (enriched.hasValidPhoto) {
      try {
        final attBody = await session.postFormHtml(
          swzlAttachmentsUri(enriched.photoToken),
          const {},
          headers: _ajaxHeaders,
        );
        final attDecoded = jsonDecode(attBody);
        final rawAtts = (attDecoded is Map) ? attDecoded['items'] as List? : null;
        if (rawAtts != null && rawAtts.isNotEmpty) {
          final urls = <String>[];
          for (final a in rawAtts) {
            if (a is! Map) continue;
            final fileUrl = _str(a['fileUrl']);
            if (fileUrl.isEmpty) continue;
            urls.add(
              Uri.parse('http://ehall.njust.edu.cn').resolve(fileUrl).toString(),
            );
          }
          if (urls.isNotEmpty) {
            enriched = enriched.copyWith(attachmentUrls: urls);
          }
        }
      } catch (_) {}
    }

    return enriched;
  }

  /// Fetches authenticated photo bytes (accepting either a raw `WPZP` token or a `fileUrl`).
  Future<Uint8List?> fetchItemPhotoBytes(String photoTokenOrUrl) async {
    final trimmed = photoTokenOrUrl.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') return null;
    if (_photoCache.containsKey(trimmed)) {
      return _photoCache[trimmed];
    }

    await ensureSwzlSession();
    final uri = (trimmed.startsWith('http://') ||
            trimmed.startsWith('https://') ||
            trimmed.startsWith('/'))
        ? Uri.parse('http://ehall.njust.edu.cn').resolve(trimmed)
        : swzlPhotoUri(trimmed);

    final bytes = await session.getBytes(
      uri,
      headers: {
        'Referer': session.resolveTargetUri(swzlIndexUri).toString(),
      },
    );

    if (_photoCache.length >= 60) {
      _photoCache.remove(_photoCache.keys.first);
    }
    _photoCache[trimmed] = bytes;
    return bytes;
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
