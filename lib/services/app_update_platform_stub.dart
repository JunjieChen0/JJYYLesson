import 'package:http/http.dart' as http;

Future<String> downloadApkFileImpl({
  required http.Client client,
  required Uri url,
  required String fileName,
  String? expectedSha256,
  required void Function(int received, int total) onProgress,
  bool Function()? isCancelled,
}) {
  throw UnsupportedError('仅 Android 客户端支持应用内安装 APK');
}
