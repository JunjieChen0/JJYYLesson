import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:njust_schedule/services/school_http_client_io.dart';

void main() {
  // The test framework answers every request itself otherwise.
  setUp(() => HttpOverrides.global = null);

  Future<ServerSocket> serve(List<int> response) async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    server.listen((socket) {
      // Answers every request on the same connection, byte by byte in part.
      socket.listen(
        (_) async {
          socket.add(response.sublist(0, 40));
          await socket.flush();
          socket.add(response.sublist(40));
        },
        onError: (_) {},
      );
    });
    return server;
  }

  List<int> answer(String body) => utf8.encode(
        'HTTP/1.1 200 OK\r\n'
        'Set-Cookie: a=1; path=/\r\n'
        'Content-Security-Policy : default-src\'self\'\r\n'
        'Content-Length: ${utf8.encode(body).length}\r\n\r\n$body',
      );

  test('a header with a space before its colon does not break the page', () async {
    final server = await serve(answer('内容'));
    final uri = Uri.parse('http://127.0.0.1:${server.port}/');
    await expectLater(http.get(uri), throwsA(isA<http.ClientException>()));

    final client = createLenientHttpClient();
    addTearDown(client.close);
    for (var i = 0; i < 2; i++) {
      final response = await client.get(uri);
      expect(response.statusCode, 200);
      expect(utf8.decode(response.bodyBytes), '内容');
      expect(response.headers['set-cookie'], 'a=1; path=/');
    }
  });

  test('the repair works wherever the data is cut', () async {
    const before = 'X: 1\r\n\nContent-Security-Policy : a\r\nY: 2 3\r\n';
    final bytes = ascii.encode(before);
    for (final size in [1, 2, 7, bytes.length]) {
      final chunks = [
        for (var i = 0; i < bytes.length; i += size)
          Uint8List.fromList(bytes.skip(i).take(size).toList()),
      ];
      final repaired = await repairHeaders(Stream.fromIterable(chunks)).toList();
      expect(
        ascii.decode([for (final chunk in repaired) ...chunk]),
        before.replaceFirst('Policy :', 'Policy-:'),
      );
    }
  });

  test('a correct header is left alone', () async {
    const text = '\r\nContent-Security-Policy: a b\r\nContent-Type: x\r\n';
    final repaired = await repairHeaders(
      Stream.value(ascii.encode(text)),
    ).toList();
    expect(ascii.decode(repaired.single), text);
  });
}
