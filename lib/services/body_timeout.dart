import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Reads the whole [streamed] response, failing with a [TimeoutException] when
/// nothing arrives for [limit]. A timeout on `Client.send` ends with the
/// headers, so a stalled body would otherwise be awaited forever.
Future<http.Response> readResponse(
  http.StreamedResponse streamed,
  Duration limit,
) async {
  final body = BytesBuilder(copy: false);
  final parts = StreamIterator(streamed.stream);
  try {
    while (await parts.moveNext().timeout(limit)) {
      body.add(parts.current);
    }
  } on TimeoutException {
    unawaited(parts.cancel());
    rethrow;
  }
  return http.Response.bytes(
    body.takeBytes(),
    streamed.statusCode,
    request: streamed.request,
    headers: streamed.headers,
    isRedirect: streamed.isRedirect,
    persistentConnection: streamed.persistentConnection,
    reasonPhrase: streamed.reasonPhrase,
  );
}
