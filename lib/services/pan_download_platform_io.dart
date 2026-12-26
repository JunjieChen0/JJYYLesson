import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'pan_download_service.dart';

const Duration _stallLimit = Duration(seconds: 30);

int _lastId = 0;

/// What an earlier run of the app left behind is deleted once.
final _cleared = <String, Future<void>>{};

/// A new folder for one download, so that several do not disturb each other.
Future<Directory> _createFolder(String name) async {
  final parent = Directory(p.join((await getTemporaryDirectory()).path, name));
  await (_cleared[parent.path] ??= _delete(parent));
  return Directory(p.join(parent.path, '${++_lastId}')).create(recursive: true);
}

Future<void> _delete(Directory folder) async {
  try {
    if (await folder.exists()) await folder.delete(recursive: true);
  } on FileSystemException {
    // Only in the cache, which the system clears when it needs room.
  }
}

/// Deletes a file that [downloadToTemp] returned.
Future<void> deleteDownload(String path) => _delete(File(path).parent);

/// Streams the answer to [request] into the app's cache and returns the path of the file.
///
/// Files normally come with a `content-disposition` header. With
/// [acceptsPlainFiles] they may lack it, and only web pages are refused.
Future<String> downloadToTemp({
  required http.Client client,
  required http.Request request,
  required String fileName,
  required void Function(int received, int? total) onProgress,
  required bool Function() isCancelled,
  bool acceptsPlainFiles = false,
  String folderName = 'pan_downloads',
}) async {
  final folder = await _createFolder(folderName);
  try {
    return await _download(
      client: client,
      request: request,
      file: File(p.join(folder.path, fileName)),
      onProgress: onProgress,
      isCancelled: isCancelled,
      acceptsPlainFiles: acceptsPlainFiles,
    );
  } catch (_) {
    await _delete(folder);
    rethrow;
  }
}

Future<String> _download({
  required http.Client client,
  required http.Request request,
  required File file,
  required void Function(int received, int? total) onProgress,
  required bool Function() isCancelled,
  required bool acceptsPlainFiles,
}) async {
  final response = await client.send(request).timeout(_stallLimit);
  // Error pages and messages also arrive with status 200.
  if (response.statusCode != 200 ||
      !(response.headers.containsKey('content-disposition') ||
          acceptsPlainFiles && !_isWebPage(response))) {
    throw PanDownloadException(
      PanDownloadFailure.refused,
      await _serverMessage(response),
    );
  }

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

bool _isWebPage(http.StreamedResponse response) =>
    (response.headers['content-type'] ?? '')
        .toLowerCase()
        .contains('text/html');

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
