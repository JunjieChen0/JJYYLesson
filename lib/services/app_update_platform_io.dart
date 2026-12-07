import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../l10n/l10n.dart';

Future<String> downloadApkFileImpl({
  required http.Client client,
  required Uri url,
  required String fileName,
  String? expectedSha256,
  required void Function(int received, int total) onProgress,
  bool Function()? isCancelled,
}) async {
  final tempRoot = await getTemporaryDirectory();
  final updatesDir = Directory(p.join(tempRoot.path, 'updates'));
  if (!await updatesDir.exists()) {
    await updatesDir.create(recursive: true);
  } else {
    // Clean up stale APK/partial downloads to reclaim storage.
    await for (final entity in updatesDir.list()) {
      if (entity is File &&
          (entity.path.endsWith('.apk') || entity.path.endsWith('.part'))) {
        try {
          await entity.delete();
        } catch (_) {}
      }
    }
  }

  final expected = expectedSha256?.trim().toLowerCase() ?? '';
  if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(expected)) {
    throw FormatException(appL10n.svcUpdMissingSha256);
  }

  final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  final partFile = File(p.join(updatesDir.path, '$safeName.part'));
  final finalFile = File(p.join(updatesDir.path, safeName));

  final request = http.Request('GET', url);
  request.headers['Accept'] = 'application/octet-stream';
  request.headers['User-Agent'] = 'JJYYSchedule-Updater/1.3';

  final response =
      await client.send(request).timeout(const Duration(seconds: 30));
  if (response.statusCode < 200 || response.statusCode >= 300) {
    await response.stream.drain<void>();
    throw HttpException('HTTP ${response.statusCode}', uri: url);
  }

  final totalBytes = response.contentLength ?? 0;
  var receivedBytes = 0;
  final headerBytes = <int>[];
  final digestSink = _DigestSink();
  final digestInput = sha256.startChunkedConversion(digestSink);
  final ios = partFile.openWrite();

  try {
    await for (final chunk in response.stream.timeout(const Duration(seconds: 30))) {
      if (isCancelled?.call() == true) {
        throw StateError('DOWNLOAD_CANCELLED');
      }
      if (headerBytes.length < 4) {
        headerBytes.addAll(chunk.take(4 - headerBytes.length));
      }
      ios.add(chunk);
      digestInput.add(chunk);
      receivedBytes += chunk.length;
      onProgress(receivedBytes, totalBytes);
    }
    await ios.flush();
    await ios.close();
  } catch (e) {
    try {
      await ios.close();
    } catch (_) {}
    if (await partFile.exists()) {
      try {
        await partFile.delete();
      } catch (_) {}
    }
    rethrow;
  }

  digestInput.close();

  if (receivedBytes == 0 ||
      headerBytes.length < 4 ||
      headerBytes[0] != 0x50 ||
      headerBytes[1] != 0x4B ||
      headerBytes[2] != 0x03 ||
      headerBytes[3] != 0x04) {
    try {
      await partFile.delete();
    } catch (_) {}
    throw FormatException(appL10n.svcUpdIo0);
  }

  final actualHash = digestSink.digest.toString().toLowerCase();
  if (actualHash != expected) {
    try {
      await partFile.delete();
    } catch (_) {}
    throw FormatException(appL10n.svcUpdIo1);
  }

  if (await finalFile.exists()) {
    await finalFile.delete();
  }
  await partFile.rename(finalFile.path);
  return finalFile.path;
}

class _DigestSink implements Sink<Digest> {
  late Digest digest;

  @override
  void add(Digest data) {
    digest = data;
  }

  @override
  void close() {}
}
