import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../l10n/l10n.dart';
import 'relay_invite.dart';

/// Built with `--dart-define=WEB_RELAY=true` when the page is served by
/// `server/relay/relay.mjs`, which can reach JWC on the browser's behalf.
const bool isWebRelay = kIsWeb && bool.fromEnvironment('WEB_RELAY');

/// The browser cannot sign in to JWC; timetables are pasted in instead.
const bool isImportOnlyWeb = kIsWeb && !isWebRelay;

/// Chinese font that `tool/release/build_web.py` adds to web builds, so
/// text does not show as boxes while the engine downloads fallback fonts.
const List<String>? webFontFallback = kIsWeb ? ['JJYY Sans SC'] : null;

/// Sends every request through the relay that served this page.
///
/// Browsers forbid setting headers such as `Cookie`, and hide redirects and
/// `Set-Cookie`, so both directions are wrapped in JSON.
class RelayClient extends http.BaseClient {
  RelayClient({required this.invite, http.Client? inner, Uri? endpoint})
      : _inner = inner ?? http.Client(),
        _endpoint = endpoint ?? Uri.base.resolve('relay');

  final RelayInvite invite;
  final http.Client _inner;
  final Uri _endpoint;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final code = invite.value;
    if (code == null) {
      throw http.ClientException(appL10n.inviteRejected, request.url);
    }
    final body = await request.finalize().bytesToString();
    final http.Response reply;
    try {
      reply = await _inner.post(
        _endpoint,
        headers: {
          'Content-Type': 'application/json',
          RelayInvite.headerName: code,
        },
        body: jsonEncode({
          'method': request.method,
          'url': '${request.url}',
          'headers': request.headers,
          'body': body,
        }),
      );
    } on http.ClientException {
      throw http.ClientException(appL10n.relayUnreachable, request.url);
    }
    if (const [401, 423].contains(reply.statusCode)) await invite.forget(code);
    if (reply.statusCode != 200) {
      throw http.ClientException(
        switch (reply.statusCode) {
          401 => appL10n.inviteRejected,
          409 => appL10n.relayUnverified,
          423 => appL10n.relayTrialUsedUp,
          429 => appL10n.relayLimited,
          _ => appL10n.relayFailed(reply.statusCode),
        },
        request.url,
      );
    }

    final data = jsonDecode(reply.body) as Map<String, dynamic>;
    final headers = <String, String>{};
    for (final pair in data['headers'] as List) {
      final [name as String, value as String] = pair as List;
      headers.update(name, (old) => '$old,$value', ifAbsent: () => value);
    }
    final bytes = base64Decode(data['body'] as String);
    return http.StreamedResponse(
      Stream.value(bytes),
      data['status'] as int,
      contentLength: bytes.length,
      headers: headers,
      request: request,
      isRedirect: headers.containsKey('location'),
    );
  }

  @override
  void close() => _inner.close();
}
