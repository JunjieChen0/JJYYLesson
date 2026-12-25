import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'pan_download_service.dart';

const Duration _stallLimit = Duration(seconds: 30);

Future<Directory> _tempFolder() async =>
    Directory(p.join((await getTemporaryDirectory()).path, 'pan_downloads'));

Future<void> clearDownloadTemp() async {
  final folder = await _tempFolder();
  if (await folder.exists()) await folder.delete(recursive: true);
}

/// Streams the answer to [request] into the app's cache and returns the path of the file.
Future<String> downloadToTemp({
  required http.Client client,
  required http.Request request,
  required String fileName,
  required void Function(int received, int? total) onProgress,
  required bool Function() isCancelled,
}) async {
  await clearDownloadTemp();
  final folder = await (await _tempFolder()).create(recursive: true);
  final response = await client.send(request).timeout(_stallLimit);
  // Error pages and messages also arrive with status 200.
  if (response.statusCode != 200 ||
      !response.headers.containsKey('content-disposition')) {
    throw PanDownloadException(
      PanDownloadFailure.refused,
      await _serverMessage(response),
    );
  }

  final file = File(p.join(folder.path, fileName));
  final sink = file.openWrite();
  final parts = StreamIterator(response.stream);
  var received = 0;
  try {
    try {
      while (await parts.moveNext().timeout(_stallLimit)) {
        if (isCancelled()) {
          throw const PanDownloadException(PanDownloadFailure.cancelled);
        }
        sink.add(parts.current);
        received += parts.current.length;
        // Waiting for the disk keeps large files out of memory.
        await sink.flush();
        onProgress(received, response.contentLength);
      }
    } finally {
      unawaited(parts.cancel());
      await sink.close();
    }
  } on FileSystemException {
    throw const PanDownloadException(PanDownloadFailure.saveFailed);
  }
  if (isCancelled()) {
    throw const PanDownloadException(PanDownloadFailure.cancelled);
  }
  final total = response.contentLength;
  if (total != null && received != total) {
    throw const PanDownloadException(PanDownloadFailure.incomplete);
  }
  return file.path;
}

/// Refused downloads are reported as a small JSON body.
Future<String?> _serverMessage(http.StreamedResponse response) async {
  final length = response.contentLength;
  if (length != null && length > 64 * 1024) return null;
  try {
    final body = await response.stream.bytesToString().timeout(_stallLimit);
    final json = jsonDecode(body);
    return json is Map
        ? (json['DisplayMsg'] ?? json['message']) as String?
        : null;
  } catch (_) {
    return null;
  }
}
