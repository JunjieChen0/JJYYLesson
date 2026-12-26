import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'pan_download_platform.dart';

enum PanDownloadFailure { cancelled, refused, incomplete, saveFailed }

class PanDownloadException implements Exception {
  const PanDownloadException(this.failure, [this.serverMessage]);

  final PanDownloadFailure failure;
  final String? serverMessage;

  @override
  String toString() => 'PanDownloadException(${failure.name})';
}

class SavedPanFile {
  const SavedPanFile({
    required this.uri,
    required this.mimeType,
    required this.location,
  });

  final String uri;
  final String mimeType;

  /// Where the user finds the file, for display.
  final String location;
}

/// Downloads one file at a time into the phone's Downloads folder.
class PanDownloadService {
  PanDownloadService({
    http.Client Function()? createClient,
    this.acceptsPlainFiles = false,
  }) : _createClient = createClient ?? http.Client.new;

  static const MethodChannel channel =
      MethodChannel('com.junjie.jjyylesson/files');

  /// Saving goes through Android; other platforms use the drive's own page.
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  final http.Client Function() _createClient;

  /// See [downloadToTemp].
  final bool acceptsPlainFiles;
  http.Client? _active;
  bool _cancelled = false;

  bool get isActive => _active != null;

  /// Aborts the running download, also while it waits for the server.
  void cancel() {
    _cancelled = true;
    _active?.close();
  }

  Future<SavedPanFile> download({
    required Future<http.Request> Function() createRequest,
    required String fileName,
    required void Function(int received, int? total) onProgress,
  }) async {
    assert(!isActive, 'one download at a time');
    final client = _active = _createClient();
    _cancelled = false;
    final safeName = safeFileName(fileName);
    String? path;
    try {
      final request = await createRequest();
      path = await downloadToTemp(
        client: client,
        request: request,
        fileName: safeName,
        onProgress: onProgress,
        isCancelled: () => _cancelled,
        acceptsPlainFiles: acceptsPlainFiles,
      );
      return await _save(path, safeName);
    } catch (_) {
      // Closing the client surfaces as a network error.
      if (_cancelled) {
        throw const PanDownloadException(PanDownloadFailure.cancelled);
      }
      rethrow;
    } finally {
      _active = null;
      client.close();
      if (path != null) await deleteDownload(path);
    }
  }

  Future<SavedPanFile> _save(String path, String fileName) async {
    try {
      final saved = await channel.invokeMapMethod<String, String>(
        'saveToDownloads',
        {'path': path, 'fileName': fileName},
      );
      return SavedPanFile(
        uri: saved!['uri']!,
        mimeType: saved['mimeType']!,
        location: saved['location']!,
      );
    } on PlatformException {
      throw const PanDownloadException(PanDownloadFailure.saveFailed);
    }
  }

  /// Returns false when no installed app can open the file.
  Future<bool> open(SavedPanFile file) async =>
      await channel.invokeMethod<bool>(
        'openFile',
        {'uri': file.uri, 'mimeType': file.mimeType},
      ) ??
      false;

  /// Makes a name from the drive usable as a single local file name.
  @visibleForTesting
  static String safeFileName(String name) {
    const maxLength = 60;
    final cleaned = name
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f\x7f]'), '_')
        .replaceAll(RegExp(r'^[.\s]+|[.\s]+$'), '');
    if (cleaned.isEmpty) return 'file';
    if (cleaned.length <= maxLength) return cleaned;
    final dot = cleaned.lastIndexOf('.');
    final extension =
        dot > 0 && cleaned.length - dot <= 12 ? cleaned.substring(dot) : '';
    final stem = cleaned.runes.take(
      max(1, maxLength - extension.length),
    );
    return '${String.fromCharCodes(stem)}$extension';
  }
}
