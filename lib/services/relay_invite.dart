import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

enum InviteResult { accepted, rejected, limited, unreachable }

enum MailCodeResult {
  ok,
  badEmail,
  closed,
  tooMany,
  mailFailed,
  wrongCode,
  expired,
  blocked,
  unreachable,
}

/// The code this browser uses for the relay: an invite code, or the token
/// received for a verified mailbox. Null until one is accepted.
class RelayInvite extends ValueNotifier<String?> {
  RelayInvite._(
    super.value,
    this._pending,
    this._client,
    this._endpoint,
  );

  static const String storageKey = 'relay_invite_v1';
  static const String pendingKey = 'relay_pending_mail_v1';
  static const String headerName = 'X-Invite';

  final http.Client _client;
  final Uri _endpoint;

  /// The mailbox a code was sent to, and the id of that request.
  List<String>? _pending;

  /// The mailbox a code was sent to. Kept across reloads: phones may drop the
  /// page while the user looks up the code in the mail app.
  String? get pendingEmail => _pending?.first;

  static Future<RelayInvite> load({http.Client? client, Uri? endpoint}) async {
    final prefs = await SharedPreferences.getInstance();
    return RelayInvite._(
      prefs.getString(storageKey),
      prefs.getStringList(pendingKey),
      client ?? http.Client(),
      endpoint ?? Uri.base.resolve('invite'),
    );
  }

  /// Asks the relay to mail a code to [email].
  Future<MailCodeResult> requestMailCode(String email) async {
    final reply = await _postJson('register', {'email': email.trim()});
    if (reply?.statusCode == 200) {
      final data = jsonDecode(reply!.body) as Map<String, dynamic>;
      await _setPending([email.trim(), data['request'] as String]);
    }
    return switch (reply?.statusCode) {
      200 => MailCodeResult.ok,
      400 => MailCodeResult.badEmail,
      403 => MailCodeResult.closed,
      429 => MailCodeResult.tooMany,
      502 || 503 => MailCodeResult.mailFailed,
      _ => MailCodeResult.unreachable,
    };
  }

  /// Trades the mailed [code] for a token and remembers it.
  Future<MailCodeResult> verifyMailCode(String code) async {
    final reply = await _postJson('verify', {
      'request': _pending?.last ?? '',
      'code': code.replaceAll(RegExp(r'\s'), ''),
    });
    if (reply?.statusCode == 200) {
      final data = jsonDecode(reply!.body) as Map<String, dynamic>;
      await _remember(data['token'] as String);
    }
    return switch (reply?.statusCode) {
      200 => MailCodeResult.ok,
      401 => MailCodeResult.wrongCode,
      403 => MailCodeResult.closed,
      410 => MailCodeResult.expired,
      423 => MailCodeResult.blocked,
      _ => MailCodeResult.unreachable,
    };
  }

  /// Returns null when the relay cannot be reached.
  Future<http.Response?> _postJson(
    String path,
    Map<String, String> data,
  ) async {
    try {
      // Sending the mail can take the relay a while.
      return await _client
          .post(
            _endpoint.resolve(path),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(data),
          )
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      return null;
    } on http.ClientException {
      return null;
    }
  }

  /// Lets the user ask for another code.
  Future<void> cancelMailCode() => _setPending(null);

  Future<void> _setPending(List<String>? pending) async {
    _pending = pending;
    final prefs = await SharedPreferences.getInstance();
    if (pending == null) {
      await prefs.remove(pendingKey);
    } else {
      await prefs.setStringList(pendingKey, pending);
    }
  }

  Future<void> _remember(String code) async {
    await _setPending(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, code);
    value = code;
  }

  /// Checks [input] with the relay and remembers it when accepted.
  Future<InviteResult> submit(String input) async {
    final code = input.replaceAll(RegExp(r'\s'), '').toUpperCase();
    // Anything else cannot be a code, and may not be allowed in a header.
    if (!RegExp(r'^[A-Z0-9]+$').hasMatch(code)) return InviteResult.rejected;
    final int status;
    try {
      final reply = await _client.post(
        _endpoint,
        headers: {headerName: code},
      ).timeout(const Duration(seconds: 15));
      status = reply.statusCode;
    } on TimeoutException {
      return InviteResult.unreachable;
    } on http.ClientException {
      return InviteResult.unreachable;
    }
    switch (status) {
      case 200:
        await _remember(code);
        return InviteResult.accepted;
      case 401:
        return InviteResult.rejected;
      case 429:
        return InviteResult.limited;
      default:
        return InviteResult.unreachable;
    }
  }

  /// Forgets [code] after the relay refused it.
  Future<void> forget(String code) async {
    if (value != code) return;
    value = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }
}
