import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

// Browsers have no files: the picture stays in this browser's local storage.
const String _key = 'jjyy_background_image_v1';

Future<Uint8List?> readBackgroundImage(String path) async {
  final raw = (await SharedPreferences.getInstance()).getString(_key);
  return raw == null ? null : base64Decode(raw);
}

Future<String> saveBackgroundImage(Uint8List bytes, {String? replacing}) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_key, base64Encode(bytes));
  return 'web:${DateTime.now().microsecondsSinceEpoch}';
}

Future<void> deleteBackgroundImage(String path) async {
  await (await SharedPreferences.getInstance()).remove(_key);
}
