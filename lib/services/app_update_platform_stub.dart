import '../l10n/l10n.dart';
import 'package:http/http.dart' as http;

Future<String> downloadApkFileImpl({
  required http.Client client,
  required Uri url,
  required String fileName,
  String? expectedSha256,
  required void Function(int received, int total) onProgress,
  bool Function()? isCancelled,
}) {
  throw UnsupportedError(appL10n.svcUpdStub0);
}
