import 'dart:convert';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

/// WrdVPN (webvpn.njust.edu.cn) AES-128-CFB URL translator.
///
/// Format: `https://webvpn.njust.edu.cn/<scheme[-port]>/<ivHex><cipherHex><pathAndQuery>`
class WebVpnService {
  const WebVpnService._();

  static const String webVpnHost = 'webvpn.njust.edu.cn';
  static const String defaultKeyAndIv = 'wrdvpnisthebest!';

  static bool isWebVpnUri(Uri uri) =>
      uri.host.toLowerCase() == webVpnHost;

  /// Converts an internal campus [uri] into its `webvpn.njust.edu.cn` form.
  static Uri toWebVpnUri(Uri uri, {String keyAndIv = defaultKeyAndIv}) {
    if (isWebVpnUri(uri)) return uri;
    final scheme = uri.scheme.isEmpty ? 'https' : uri.scheme;
    final hasCustomPort = uri.hasPort &&
        !((scheme == 'http' && uri.port == 80) ||
            (scheme == 'https' && uri.port == 443));
    final protoSegment = hasCustomPort ? '$scheme-${uri.port}' : scheme;

    final encryptedHost = encryptHost(uri.host, keyAndIv: keyAndIv);
    final path = uri.path.isEmpty ? '/' : uri.path;
    final query = uri.hasQuery ? '?${uri.query}' : '';
    final fragment = uri.hasFragment ? '#${uri.fragment}' : '';

    return Uri.parse(
      'https://$webVpnHost/$protoSegment/$encryptedHost$path$query$fragment',
    );
  }

  /// Encrypts [host] using AES-128-CFB with [keyAndIv] as both key and IV.
  static String encryptHost(String host, {String keyAndIv = defaultKeyAndIv}) {
    final keyBytes = Uint8List.fromList(utf8.encode(keyAndIv));
    final ivBytes = Uint8List.fromList(utf8.encode(keyAndIv));
    final plain = Uint8List.fromList(utf8.encode(host));
    final cipher = _aes128CfbEncrypt(plain, keyBytes, ivBytes);
    return '${_toHex(ivBytes)}${_toHex(cipher)}';
  }

  /// Decrypts `<ivHex><cipherHex>` back to the original campus host.
  static String decryptHost(String encoded, {String keyAndIv = defaultKeyAndIv}) {
    if (encoded.length < 32) return '';
    final ivHex = encoded.substring(0, 32);
    final cipherHex = encoded.substring(32);
    final keyBytes = Uint8List.fromList(utf8.encode(keyAndIv));
    final ivBytes = _fromHex(ivHex);
    final cipherBytes = _fromHex(cipherHex);
    final plain = _aes128CfbDecrypt(cipherBytes, keyBytes, ivBytes);
    return utf8.decode(plain, allowMalformed: true);
  }

  /// Standard OpenSSL-compatible AES-128-CFB encryption supporting arbitrary lengths.
  static Uint8List _aes128CfbEncrypt(
    Uint8List plain,
    Uint8List key,
    Uint8List iv,
  ) {
    final engine = AESEngine()..init(true, KeyParameter(key));
    final out = Uint8List(plain.length);
    var feedback = Uint8List.fromList(iv);
    final keystream = Uint8List(16);

    for (var offset = 0; offset < plain.length; offset += 16) {
      engine.processBlock(feedback, 0, keystream, 0);
      final remaining = plain.length - offset;
      final chunkLen = remaining < 16 ? remaining : 16;
      for (var i = 0; i < chunkLen; i++) {
        out[offset + i] = plain[offset + i] ^ keystream[i];
      }
      if (chunkLen == 16) {
        feedback = Uint8List.sublistView(out, offset, offset + 16);
      }
    }
    return out;
  }

  static Uint8List _aes128CfbDecrypt(
    Uint8List cipher,
    Uint8List key,
    Uint8List iv,
  ) {
    final engine = AESEngine()..init(true, KeyParameter(key));
    final out = Uint8List(cipher.length);
    var feedback = Uint8List.fromList(iv);
    final keystream = Uint8List(16);

    for (var offset = 0; offset < cipher.length; offset += 16) {
      engine.processBlock(feedback, 0, keystream, 0);
      final remaining = cipher.length - offset;
      final chunkLen = remaining < 16 ? remaining : 16;
      for (var i = 0; i < chunkLen; i++) {
        out[offset + i] = cipher[offset + i] ^ keystream[i];
      }
      if (chunkLen == 16) {
        feedback = Uint8List.sublistView(cipher, offset, offset + 16);
      }
    }
    return out;
  }

  static String _toHex(Uint8List bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

  static Uint8List _fromHex(String hex) {
    final out = Uint8List(hex.length ~/ 2);
    for (var i = 0; i < out.length; i++) {
      out[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
    }
    return out;
  }
}
