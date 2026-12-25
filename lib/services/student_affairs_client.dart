import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../l10n/l10n.dart';
import '../models/student_affairs_models.dart';
import 'body_timeout.dart';
import 'njust_session.dart';
import 'student_affairs_service.dart';

/// The student affairs system refused a request.
class XgApiException implements Exception {
  const XgApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The reply was not one of the system's own, so it is unknown whether the
/// request was carried out.
class XgBadReplyException extends XgApiException {
  const XgBadReplyException(super.message);
}

class _TokenExpired implements Exception {
  const _TokenExpired();
}

/// The signed-in state shared by the app's own pages and the school's. The
/// token must not be shown, logged or stored.
class XgAccount {
  const XgAccount({
    required this.token,
    required this.level,
    required this.profile,
  });

  final String token;
  final String level;
  final Map<String, dynamic> profile;

  String get studentNumber => xgText(profile['account']);
}

/// The parts of the system, each with its own address and headers.
enum XgApi {
  desktop('xg-agg-pc', 'zovecenter-saip-xg-agg-pc', 'XG', '20100', '0'),
  hall('xg-agg-mob', 'zovecenter-saip-xg-agg-mob', 'xg', '30100', '1'),
  notice(
    'zovecenter-saip-xg-app-notice/mob',
    'zovecenter-saip-xg-app-notice',
    'XG',
    '30100',
    '1',
  ),
  leave(
    'zovecenter-saip-xg-app-leave/mob',
    'zovecenter-saip-xg-app-leave',
    'XG',
    '30100',
    '1',
  );

  const XgApi(
    this.path,
    this.appKey,
    this.tenant,
    this.source,
    this.clientType,
  );

  final String path;
  final String appKey;
  final String tenant;
  final String source;
  final String clientType;
}

/// Talks to the student affairs system the way its own pages do.
class StudentAffairsClient {
  StudentAffairsClient(this.session, {http.Client? client})
      : _client = client ?? http.Client();

  final NjustSession session;
  final http.Client _client;

  static const Duration _timeout = Duration(seconds: 25);
  static const int noticePageSize = 20;
  static final Uri _gateway =
      Uri.parse('https://${StudentAffairsService.host}/gateway/');

  XgAccount? _account;
  Future<XgAccount>? _signingIn;

  void close() => _client.close();

  /// Forgets the token, for example after another account signed in.
  void resetSession() => _account = null;

  /// Requests that arrive together share one sign-in.
  Future<XgAccount> signIn() {
    if (_account case final account?) return Future.value(account);
    return _signingIn ??= _performSignIn().whenComplete(() => _signingIn = null);
  }

  /// The school's mobile site cannot take the CAS ticket itself, because its
  /// sign-in address is not reachable. The desktop one hands out a token that
  /// both accept.
  Future<XgAccount> _performSignIn() async {
    final page = await StudentAffairsService(session).createSignedInUri();
    final ticket = page.queryParameters['ticket']!;
    final login = _asMap(
      await _exchange(
        XgApi.desktop,
        'POST',
        'cas/login?ticket=${Uri.encodeQueryComponent(ticket)}',
      ),
    );
    final token = xgText(login['token']);
    if (token.isEmpty || xgInt(login['manyAccount']) != 0) {
      throw XgApiException(appL10n.xgAccountUnsupported);
    }
    final visitor = XgAccount(token: token, level: '', profile: const {});
    final levels = _asMap(
      await _exchange(
        XgApi.hall,
        'POST',
        'user/checkUserAndGetUserLevel',
        account: visitor,
      ),
    );
    final level = xgMaps(levels['loginLevels']).firstOrNull;
    final unit = xgMaps(level?['units']).firstOrNull;
    if (!xgText(levels['userLoginType']).startsWith('STUDENT') ||
        level == null ||
        unit == null) {
      throw XgApiException(appL10n.xgAccountUnsupported);
    }
    final levelNo = xgText(level['levelNo']);
    final profile = _asMap(
      await _exchange(
        XgApi.hall,
        'POST',
        'user/enterHall',
        body: {
          'departNo': unit['unitNo'],
          'userStateLevel': levelNo,
          'userType': 'STUDENT',
        },
        account: visitor,
      ),
    );
    session.log.info('XG', '学工登录成功');
    return _account =
        XgAccount(token: token, level: levelNo, profile: profile);
  }

  /// Sends a request and returns the `data` of the reply, signing in again
  /// once when the token has expired.
  Future<Object?> send(
    XgApi api,
    String method,
    String path, {
    Object? body,
  }) =>
      authorized(
        (account) =>
            _exchange(api, method, path, body: body, account: account),
      );

  Future<T> authorized<T>(Future<T> Function(XgAccount account) action) async {
    final account = await signIn();
    try {
      return await action(account);
    } on _TokenExpired {
      if (identical(_account, account)) _account = null;
    }
    try {
      return await action(await signIn());
    } on _TokenExpired {
      _account = null;
      throw IdsLoginException(appL10n.panSignInExpired);
    }
  }

  Map<String, String> _headers(XgApi api, XgAccount? account) => {
        'H-Zove-TenantId': api.tenant,
        'H-Zove-Source': api.source,
        'H-Zove-ClientType': api.clientType,
        'H-Zove-AppKey': api.appKey,
        if (account != null) 'H-Zove-Token': account.token,
        if (account != null && account.level.isNotEmpty)
          'H-Zove-UserLevel': account.level,
      };

  Future<Object?> _exchange(
    XgApi api,
    String method,
    String path, {
    Object? body,
    XgAccount? account,
  }) =>
      _read(
        http.Request(method, _gateway.resolve('${api.path}/$path'))
          ..headers.addAll({
            ..._headers(api, account),
            'Content-Type': 'application/json',
          })
          ..body = body == null ? '' : jsonEncode(body),
      );

  /// Adds a picture to the group [groupId].
  Future<void> upload(String groupId, String name, List<int> bytes) =>
      authorized(
        (account) => _read(
          http.MultipartRequest(
            'POST',
            _gateway.resolve(
              '${XgApi.hall.path}/biz-common/protected-file-upload',
            ),
          )
            ..headers.addAll(_headers(XgApi.hall, account))
            ..fields['groupId'] = groupId
            ..files.add(
              http.MultipartFile.fromBytes('files', bytes, filename: name),
            ),
        ),
      );

  Future<http.Request> createDownloadRequest(String attachmentId) =>
      authorized(
        (account) async => http.Request(
          'POST',
          _gateway.resolve(
            '${XgApi.hall.path}/biz-common/protected-single-download'
            '?resourceUuid=${Uri.encodeQueryComponent(attachmentId)}',
          ),
        )
          ..headers.addAll({
            ..._headers(XgApi.hall, account),
            'Content-Type': 'application/json',
          })
          ..body = '{}',
      );

  Future<Object?> _read(http.BaseRequest request) async {
    request.followRedirects = false;
    final response = await readResponse(
      await _client.send(request).timeout(_timeout),
      _timeout,
    );
    Object? json;
    try {
      json = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      json = null;
    }
    final code = json is Map<String, dynamic> ? xgText(json['code']) : '';
    if (response.statusCode == 401 || code == '401') {
      throw const _TokenExpired();
    }
    if (json is! Map<String, dynamic> || code.isEmpty) {
      throw XgBadReplyException(appL10n.xgHttpError(response.statusCode));
    }
    if (code != '0') {
      session.log.warn('XG', '学工返回错误 $code (${request.url.path})');
      final message = xgText(json['message']);
      throw XgApiException(message.isEmpty ? code : message);
    }
    return json['data'];
  }

  /// Everything the system offers, grouped the way the school does.
  Future<List<XgFunctionGroup>> loadFunctions() async {
    await signIn();
    return [
      for (final group
          in xgMaps(await send(XgApi.hall, 'GET', 'service/list')))
        if (XgFunctionGroup.fromJson(group) case final parsed
            when parsed.functions.isNotEmpty)
          parsed,
    ];
  }

  Future<XgHome> loadHome() async {
    await signIn();
    final favoritesLoad = _optional(
      send(XgApi.hall, 'GET', 'service/queryUserCollectService'),
    );
    final todosLoad = _optional(
      send(
        XgApi.hall,
        'POST',
        'work-alert/business/list-own-all',
        body: {'currentPage': 1, 'pageSize': 20},
      ),
    );
    final noticesLoad = _optional(loadNotices(1, pageSize: 3));
    final groups = await loadFunctions();
    final favorites = await favoritesLoad;
    final todos = await todosLoad;
    final notices = await noticesLoad;
    return XgHome(
      groups: groups,
      favorites: [
        for (final item in xgMaps(favorites))
          if (XgFunction.fromJson(item) case final function
              when function.name.isNotEmpty && function.url.isNotEmpty)
            function,
      ],
      todos: todos == null
          ? null
          : [
              for (final item in xgMaps(_asMap(todos)['data']))
                XgTodo.fromJson(item),
            ],
      notices: notices?.notices,
    );
  }

  /// A failing part must not keep the rest of the page away.
  Future<T?> _optional<T>(Future<T> request) async {
    try {
      return await request;
    } catch (e) {
      session.log.warn('XG', '学工首页部分内容加载失败: ${e.runtimeType}');
      return null;
    }
  }

  Future<XgNoticePage> loadNotices(
    int page, {
    int pageSize = noticePageSize,
  }) async {
    final data = _asMap(
      await send(
        XgApi.hall,
        'POST',
        'notice-message/recieved',
        body: {'currentPage': page, 'pageSize': pageSize},
      ),
    );
    final info = _asMap(data['pageInfo']);
    return XgNoticePage(
      notices: [
        for (final item in xgMaps(info['data'])) XgNotice.fromJson(item),
      ],
      total: xgInt(info['totalCount']),
    );
  }

  Future<XgNoticeDetail> loadNotice(String id) async => XgNoticeDetail.fromJson(
        _asMap(
          await send(
            XgApi.notice,
            'GET',
            'my-message/receive-notice-detail/${Uri.encodeComponent(id)}',
          ),
        ),
      );

  static Map<String, dynamic> _asMap(Object? data) =>
      data is Map<String, dynamic> ? data : const {};
}
