import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

enum InviteResult { accepted, rejected, limited, unreachable }

/// The invite code this browser uses for the relay; null until one is accepted.
class RelayInvite extends ValueNotifier<String?> {
  RelayInvite._(super.value, this._client, this._endpoint);

  static const String storageKey = 'relay_invite_v1';
  static const String headerName = 'X-Invite';

  final http.Client _client;
  final Uri _endpoint;

  static Future<RelayInvite> load({http.Client? client, Uri? endpoint}) async {
    final prefs = await SharedPreferences.getInstance();
    return RelayInvite._(
      prefs.getString(storageKey),
      client ?? http.Client(),
      endpoint ?? Uri.base.resolve('invite'),
    );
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
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(storageKey, code);
        value = code;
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
