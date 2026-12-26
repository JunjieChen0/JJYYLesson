import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'pan_download_platform.dart';
import 'pan_download_service.dart';

/// The file cannot be shown, for example because it is damaged or locked.
class PdfUnreadableException implements Exception {
  const PdfUnreadableException();
}

/// A PDF in the app's cache with the size of each page.
class PdfFile {
  const PdfFile({required this.path, required this.pages});

  final String path;
  final List<Size> pages;
}

/// Fetches one PDF and draws its pages with what Android has built in.
class PdfPreviewService {
  PdfPreviewService({http.Client Function()? createClient})
      : _createClient = createClient ?? http.Client.new;

  static const MethodChannel channel =
      MethodChannel('com.junjie.jjyylesson/pdf');

  final http.Client Function() _createClient;
  http.Client? _active;
  String? _path;
  bool _closed = false;

  Future<PdfFile> load({
    required Future<http.Request> Function() createRequest,
    required void Function(int received, int? total) onProgress,
  }) async {
    _throwIfClosed();
    final client = _active = _createClient();
    PdfFile? file;
    try {
      final request = await createRequest();
      _throwIfClosed();
      final path = _path = await downloadToTemp(
        client: client,
        request: request,
        fileName: 'preview.pdf',
        folderName: 'pdf_preview',
        acceptsPlainFiles: true,
        onProgress: onProgress,
        isCancelled: () => _closed,
      );
      final pages = await _readSizes(path);
      _throwIfClosed();
      return file = PdfFile(path: path, pages: pages);
    } finally {
      _active = null;
      client.close();
      if (file == null) await _delete();
    }
  }

  void _throwIfClosed() {
    if (_closed) {
      throw const PanDownloadException(PanDownloadFailure.cancelled);
    }
  }

  static Future<List<Size>> _readSizes(String path) async {
    try {
      final sizes = await channel.invokeListMethod<double>(
        'open',
        {'path': path},
      );
      final pages = [
        for (var i = 0; i + 1 < sizes!.length; i += 2)
          Size(sizes[i], sizes[i + 1]),
      ];
      if (pages.isEmpty || pages.any((page) => page.isEmpty)) {
        throw const PdfUnreadableException();
      }
      return pages;
    } on PlatformException {
      throw const PdfUnreadableException();
    }
  }

  /// The page as a picture that is at most [width] pixels wide.
  Future<Uint8List> render(PdfFile file, int page, int width) async {
    try {
      final image = await channel.invokeMethod<Uint8List>(
        'render',
        {'path': file.path, 'page': page, 'width': width},
      );
      return image!;
    } on PlatformException {
      throw const PdfUnreadableException();
    }
  }

  /// Stops loading and deletes the file.
  Future<void> close() async {
    _closed = true;
    final active = _active;
    // Otherwise the load that is running cleans up.
    if (active == null) return _delete();
    active.close();
  }

  Future<void> _delete() async {
    final path = _path;
    _path = null;
    if (path != null) await deleteDownload(path);
  }
}
