import 'package:http/http.dart' as http;

/// Browsers open the drive's own page instead.
Future<String> downloadToTemp({
  required http.Client client,
  required http.Request request,
  required String fileName,
  required void Function(int received, int? total) onProgress,
  required bool Function() isCancelled,
}) =>
    throw UnsupportedError('downloadToTemp');

Future<void> clearDownloadTemp() async {}
