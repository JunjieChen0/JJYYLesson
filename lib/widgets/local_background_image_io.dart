import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

const String _prefix = 'background_';

Future<Uint8List?> readBackgroundImage(String path) async {
  final file = File(path);
  return await file.exists() ? file.readAsBytes() : null;
}

/// Copies the picture out of the picker's cache, which the system may empty,
/// and returns its new path. The copy at [replacing] is dropped.
Future<String> saveBackgroundImage(Uint8List bytes, {String? replacing}) async {
  final dir = await getApplicationSupportDirectory();
  final stamp = DateTime.now().microsecondsSinceEpoch;
  final file = File('${dir.path}/$_prefix$stamp');
  await file.writeAsBytes(bytes, flush: true);
  if (replacing != null) await deleteBackgroundImage(replacing);
  return file.path;
}

/// Only ever deletes copies made by [saveBackgroundImage].
Future<void> deleteBackgroundImage(String path) async {
  final dir = await getApplicationSupportDirectory();
  if (!path.startsWith('${dir.path}/$_prefix')) return;
  final file = File(path);
  if (await file.exists()) await file.delete();
}
