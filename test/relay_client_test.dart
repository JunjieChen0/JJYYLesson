import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/l10n/l10n.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/relay_client.dart';
import 'package:njust_schedule/services/relay_invite.dart';
import 'package:njust_schedule/views/invite_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final endpoint = Uri.parse('https://relay.example/key/relay');

  late RelayInvite invite;

  setUp(() async {
    SharedPreferences.setMockInitialValues(
      {RelayInvite.storageKey: 'GOODCODE22'},
    );
    invite = await RelayInvite.load(
      page: Uri.parse('https://relay.example/?k=UNUSED'),
      client: MockClient((_) async => fail('no request expected')),
    );
  });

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
    final invites = <String?>[];
    final session = NjustSession(
      client: RelayClient(
      invite: invite,
        endpoint: endpoint,
        inner: MockClient((request) async {
          expect(request.url, endpoint);
          invites.add(request.headers['X-Invite']);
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

    expect(invites, everyElement('GOODCODE22'));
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
      invite: invite,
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
      invite: invite,
      endpoint: endpoint,
      inner: MockClient((_) async => http.Response('{}', 502)),
    );
    expect(
      client.get(Uri.parse('https://bkjw.njust.edu.cn/')),
      throwsA(isA<http.ClientException>()),
    );
  });

  test('forgets a disabled invite code but keeps it on other errors', () async {
    var status = 429;
    final client = RelayClient(
      invite: invite,
      endpoint: endpoint,
      inner: MockClient((_) async => http.Response('{}', status)),
    );
    final url = Uri.parse('https://bkjw.njust.edu.cn/');

    await expectLater(client.get(url), throwsA(isA<http.ClientException>()));
    expect(invite.value, 'GOODCODE22');

    status = 401;
    await expectLater(client.get(url), throwsA(isA<http.ClientException>()));
    expect(invite.value, isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(RelayInvite.storageKey), isNull);
  });

  test('explains and forgets a mailbox that used up its attempts', () async {
    final client = RelayClient(
      invite: invite,
      endpoint: endpoint,
      inner: MockClient((_) async => http.Response('{}', 423)),
    );
    await expectLater(
      client.get(Uri.parse('https://bkjw.njust.edu.cn/')),
      throwsA(isA<http.ClientException>()),
    );
    expect(invite.value, isNull);
  });

  Future<void> pumpPage(WidgetTester tester, RelayInvite invite) =>
      tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: const [Locale('zh', 'CN')],
          home: InvitePage(invite: invite),
        ),
      );

  Future<void> submit(WidgetTester tester, String field, String text) async {
    await tester.enterText(find.byKey(ValueKey('invite_${field}_field')), text);
    await tester.tap(find.byKey(const ValueKey('invite_submit_btn')));
    await tester.pumpAndSettle();
  }

  testWidgets('a mailbox is verified with the mailed code', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final sent = <(String, Object?)>[];
    var status = 400;
    final opened = <Uri>[];
    final signUp = await RelayInvite.load(
      page: Uri.parse('https://relay.example/'),
      openPage: (page) async => opened.add(page),
      client: MockClient((request) async {
        expect(request.headers['content-type'], contains('application/json'));
        sent.add((request.url.path, jsonDecode(request.body)));
        return http.Response('{"request":"R1","token":"TOKEN1","handoff":"H1"}', status);
      }),
    );
    await pumpPage(tester, signUp);

    await submit(tester, 'email', 'a@example.com');
    expect(find.textContaining('请填写学校邮箱'), findsOneWidget);
    status = 200;
    await submit(tester, 'email', ' a@qq.com ');
    expect(sent.last.$1, '/register');
    expect(find.textContaining('已发到 a@qq.com'), findsOneWidget);

    // Reloading the page keeps the step.
    await tester.pumpWidget(const SizedBox());
    await pumpPage(
      tester,
      await RelayInvite.load(page: Uri.parse('https://relay.example/')),
    );
    expect(find.textContaining('已发到 a@qq.com'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await pumpPage(tester, signUp);

    status = 401;
    await submit(tester, 'mailCode', '000000');
    expect(find.text('验证码不对，请再检查一下'), findsOneWidget);
    status = 423;
    await submit(tester, 'mailCode', '000000');
    expect(find.text('这个邮箱已停用'), findsOneWidget);
    expect(signUp.value, isNull);

    status = 200;
    await submit(tester, 'mailCode', '123 456');
    expect(sent.last.$1, '/verify');
    expect(sent.last.$2, {'request': 'R1', 'code': '123456'});
    expect(signUp.value, 'TOKEN1');
    expect('${opened.single}', 'https://relay.example/?k=H1');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(RelayInvite.storageKey), 'TOKEN1');
    expect(prefs.getStringList(RelayInvite.pendingKey), isNull);
  });

  test('a home screen icon redeems the key in its address', () async {
    SharedPreferences.setMockInitialValues({});
    var status = 410;
    Future<RelayInvite> open() => RelayInvite.load(
          page: Uri.parse('https://relay.example/?k=H1#/'),
          client: MockClient((request) async {
            expect('${request.url}', 'https://relay.example/redeem');
            expect(jsonDecode(request.body), {'handoff': 'H1'});
            return http.Response('{"token":"TOKEN2"}', status);
          }),
        );

    expect((await open()).value, isNull);
    status = 200;
    expect((await open()).value, 'TOKEN2');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(RelayInvite.storageKey), 'TOKEN2');
  });
}
