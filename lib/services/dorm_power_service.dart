import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;

import '../l10n/l10n.dart';
import '../models/dorm_power.dart';
import 'njust_session.dart';
import 'school_site_client.dart';
import 'webvpn_service.dart';

/// Reads what electricity is left in a dormitory room.
///
/// Nanjing: the payment page of the campus card, signed in through IDS.
/// Jiangyin: a system of its own that only asks for the dormitory number.
class DormPowerService {
  DormPowerService(this.session);

  final NjustSession session;

  /// Browsers may not call these sites.
  static bool get isSupported => !kIsWeb;

  // The campus card is only served without encryption. Its own way to the
  // sign-in would send even that request openly, so start there directly.
  static const String _cardOrigin = 'http://ecard.njust.edu.cn';
  static final Uri _cardLogin = Uri.https(
    'ids.njust.edu.cn',
    '/authserver/login',
    {
      'service': '$_cardOrigin/berserker-auth/cas/login/wisedu'
          '?targetUrl=$_cardOrigin/plat-pc?name=loginTransitB',
    },
  );
  static final Uri _cardData =
      Uri.parse('$_cardOrigin/charge/feeitem/getThirdData');
  static const String _cardFeeItem = '181';
  static const List<String> _cardLevels = ['campus', 'building', 'floor', 'room'];
  static const String _tokenName = 'synjones-auth';

  static const String _jiangyinOrigin = 'https://yff.njust.edu.cn';
  static const int _electricMeter = 1;
  static const int _maxMessageLength = 60;

  String? _cardToken;

  /// What can be chosen below [path], from the area down to the room.
  Future<List<DormOption>> options(List<String> path) async {
    final map = await _askCard('select', path);
    return [
      if (map['data'] case final List<dynamic> data)
        for (final item in data)
          if (item case {'name': final Object name, 'value': final Object value})
            DormOption(name: '$name', value: '$value'),
    ];
  }

  Future<DormPowerReading> read(DormRoom room) =>
      room.isJiangyin ? _readJiangyin(room.path.single) : _readNanjing(room);

  Future<DormPowerReading> _readNanjing(DormRoom room) async {
    final map = await _askCard('IEC', room.path);
    final info = switch (map['showData']) {
      final Map<dynamic, dynamic> shown => shown.values.join('，'),
      _ => '',
    };
    final left = RegExp(r'(-?\d+(?:\.\d+)?)\s*度').firstMatch(info)?.group(1);
    if (left == null) {
      throw info.isEmpty
          ? SchoolSiteException.pageChanged()
          : SchoolSiteException(info);
    }
    return DormPowerReading(
      left: double.parse(left),
      checkedAt: DateTime.now(),
      meterTime: RegExp(r'抄表时间\D*(\d{4}-\d{2}-\d{2} \d{2}:\d{2})')
              .firstMatch(info)
              ?.group(1) ??
          '',
    );
  }

  Future<Map<dynamic, dynamic>> _askCard(
    String type,
    List<String> path, {
    bool isRetry = false,
  }) async {
    final token = _cardToken ??= await _signInToCard();
    final result = await session.postFormResponse(
      _cardData,
      {
        'feeitemid': _cardFeeItem,
        'type': type,
        'level': '${path.length}',
        for (final (i, value) in path.indexed) _cardLevels[i]: value,
      },
      headers: {_tokenName: 'bearer $token'},
    );
    _checkSignedIn(result);
    final json = _decode(result);
    if (result.response.statusCode == 401 || json?['code'] == 401) {
      _cardToken = null;
      if (isRetry) throw SchoolSiteException.pageChanged();
      return _askCard(type, path, isRetry: true);
    }
    return switch (json) {
      {'code': 200, 'map': final Map<dynamic, dynamic> map} => map,
      {'msg': final String message} when message.isNotEmpty =>
        throw SchoolSiteException(message),
      _ => throw SchoolSiteException.pageChanged(),
    };
  }

  Future<String> _signInToCard() async {
    final result = await session.getResponse(_cardLogin);
    _checkSignedIn(result);
    final token = result.finalUri.queryParameters[_tokenName];
    if (token != null && token.isNotEmpty) return token;
    throw SchoolSiteException.pageChanged();
  }

  /// Notices the sign-in pages of IDS and of WebVPN.
  static void _checkSignedIn(HttpFetchResult result) {
    final uri = result.finalUri;
    if (uri.path.contains('/authserver/') ||
        uri.host == WebVpnService.webVpnHost && uri.path == '/login') {
      throw IdsLoginException(appL10n.dormPowerLoginHint);
    }
  }

  Future<DormPowerReading> _readJiangyin(String account) async {
    final login = await session.postJsonResponse(
      Uri.parse('$_jiangyinOrigin/api/Main/Login'),
      jsonEncode({'ip': _jiangyinOrigin, 'userName': account}),
      bypassWebVpn: true,
    );
    final token = _decode(login)?['token'];
    if (token is! String || token.isEmpty) throw _refusal(login);
    final home = await session.getResponse(
      Uri.parse('$_jiangyinOrigin/api/Main/GetHomeData').replace(
        queryParameters: {'ip': _jiangyinOrigin},
      ),
      headers: {'Authorization': 'Bearer $token'},
      bypassWebVpn: true,
    );
    final json = _decode(home);
    if (json == null) throw _refusal(home);
    final amount = json['isTogether'] == true ? 'togetherBalance' : 'balance';
    final balances = [
      if (json['roomList'] case final List<dynamic> meters)
        for (final meter in meters)
          if (meter is Map && '${meter['meterType']}' == '$_electricMeter')
            ?double.tryParse('${meter[amount]}'),
    ]..sort();
    if (balances.isEmpty) throw SchoolSiteException(appL10n.dormPowerNoMeter);
    return DormPowerReading(left: balances.first, checkedAt: DateTime.now());
  }

  /// This system answers with a plain sentence when it refuses.
  static SchoolSiteException _refusal(HttpFetchResult result) {
    final text = _text(result).trim().replaceAll('"', '');
    final isSentence = text.isNotEmpty &&
        text.length <= _maxMessageLength &&
        !text.contains(RegExp('[<{]'));
    return isSentence
        ? SchoolSiteException(text)
        : SchoolSiteException.pageChanged();
  }

  static String _text(HttpFetchResult result) =>
      utf8.decode(result.response.bodyBytes, allowMalformed: true);

  static Map<dynamic, dynamic>? _decode(HttpFetchResult result) {
    try {
      final json = jsonDecode(_text(result));
      return json is Map ? json : null;
    } on FormatException {
      return null;
    }
  }
}
