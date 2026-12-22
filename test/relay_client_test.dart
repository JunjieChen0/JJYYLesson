import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/relay_client.dart';

void main() {
  final endpoint = Uri.parse('https://relay.example/key/relay');

  http.Response envelope(
    int status, {
    List<List<String>> headers = const [],
    List<int> body = const [],
  }) =>
      http.Response(
        jsonEncode({
          'status': status,
          'headers': headers,
          'body': base64Encode(body),
        }),
        200,
      );

  test('session keeps cookies and follows redirects through the relay',
      () async {
    final sent = <Map<String, dynamic>>[];
    final session = NjustSession(
      client: RelayClient(
        endpoint: endpoint,
        inner: MockClient((request) async {
          expect(request.url, endpoint);
          sent.add(jsonDecode(request.body) as Map<String, dynamic>);
          if (sent.length == 1) {
            return envelope(302, headers: [
              ['location', '/njlgdx/next'],
              ['set-cookie', 'A=1; Path=/'],
              [
                'set-cookie',
                'B=2; Path=/; Expires=Wed, 01 Jan 2098 00:00:00 GMT',
              ],
            ]);
          }
          return envelope(
            200,
            headers: [
              ['content-type', 'text/html;charset=GBK'],
            ],
            body: [0xbf, 0xce, 0xb1, 0xed],
          );
        }),
      ),
    );

    final response = await session.sendWithRedirects(
      'POST',
      Uri.parse('https://bkjw.njust.edu.cn/njlgdx/start'),
      formBody: {'name': '课表'},
    );

    expect(sent.first['method'], 'POST');
    expect(sent.first['body'], 'name=${Uri.encodeQueryComponent('课表')}');
    expect(sent.last['method'], 'GET');
    expect(sent.last['url'], 'https://bkjw.njust.edu.cn/njlgdx/next');
    expect((sent.last['headers'] as Map)['Cookie'],
        allOf(contains('A=1'), contains('B=2')));
    expect(
      NjustSession.decodeResponseBytes(
        response.bodyBytes,
        contentType: response.headers['content-type'],
      ),
      '课表',
    );
  });

  test('never shows the relay address when the network fails', () {
    final client = RelayClient(
      endpoint: endpoint,
      inner: MockClient(
        (_) async => throw http.ClientException('offline', endpoint),
      ),
    );
    expect(
      client.get(Uri.parse('https://bkjw.njust.edu.cn/')),
      throwsA(
        isA<http.ClientException>()
            .having((e) => '$e', 'message', isNot(contains('relay.example'))),
      ),
    );
  });

  test('reports a relay failure as a network error', () {
    final client = RelayClient(
      endpoint: endpoint,
      inner: MockClient((_) async => http.Response('{}', 502)),
    );
    expect(
      client.get(Uri.parse('https://bkjw.njust.edu.cn/')),
      throwsA(isA<http.ClientException>()),
    );
  });
}
