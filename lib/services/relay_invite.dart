import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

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

/// The token this browser received for a verified mailbox, or an invite code
/// from before mailboxes were used. Null until there is one.
class RelayInvite extends ValueNotifier<String?> {
  RelayInvite._(
    super.value,
    this._pending,
    this._client,
    this._endpoint,
    this._openPage,
  );

  static const String storageKey = 'relay_invite_v1';
  static const String pendingKey = 'relay_pending_mail_v1';
  static const String handoffParameter = 'k';
  static const String headerName = 'X-Invite';

  final http.Client _client;
  final Uri _endpoint;
  final Future<void> Function(Uri page) _openPage;

  /// The mailbox a code was sent to, and the id of that request.
  List<String>? _pending;

  /// The mailbox a code was sent to. Kept across reloads: phones may drop the
  /// page while the user looks up the code in the mail app.
  String? get pendingEmail => _pending?.first;

  /// [page] is the address of this page. A home screen icon starts without the
  /// browser's storage, but may find a one-time key there.
  static Future<RelayInvite> load({
    http.Client? client,
    Uri? page,
    Future<void> Function(Uri page)? openPage,
  }) async {
    final address = page ?? Uri.base;
    final prefs = await SharedPreferences.getInstance();
    final invite = RelayInvite._(
      prefs.getString(storageKey),
      prefs.getStringList(pendingKey),
      client ?? http.Client(),
      address.resolve('./'),
      openPage ?? _openInSameTab,
    );
    final handoff = address.queryParameters[handoffParameter];
    if (invite.value == null && handoff != null) await invite._redeem(handoff);
    return invite;
  }

  static Future<void> _openInSameTab(Uri page) =>
      launchUrl(page, webOnlyWindowName: '_self');

  Future<void> _redeem(String handoff) async {
    final reply = await _postJson('redeem', {'handoff': handoff});
    if (reply?.statusCode != 200) return;
    final data = jsonDecode(reply!.body) as Map<String, dynamic>;
    await _remember(data['token'] as String);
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
      // Reload with the key in the address, for adding it to the home screen.
      await _openPage(_endpoint.replace(
        queryParameters: {handoffParameter: data['handoff'] as String},
      ));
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
