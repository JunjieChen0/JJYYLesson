import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:njust_schedule/repositories/settings_repository.dart';
import 'package:njust_schedule/services/campus_balance_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/webvpn_service.dart';
import 'package:njust_schedule/widgets/campus_balance_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(Widget child) => MaterialApp(
      home: Scaffold(
        body: SizedBox(width: 360, child: child),
      ),
    );

http.Response _jsonResponse(
  Object body, {
  Map<String, String> headers = const {},
}) =>
    http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      200,
      headers: {
        'content-type': 'application/json;charset=UTF-8',
        ...headers,
      },
    );

void main() {
  group('CampusBalanceService parsing', () {
    test('parses balance from html, entities, negatives, and brackets', () {
      final card = CampusBalanceService.parseBalanceItem(
        '余额 <span class="highlight">0.60</span> 元',
        '2026-07-03 00:00:13',
      );
      expect(card!.amount, 0.6);
      expect(card.note, '2026-07-03 00:00:13');

      final net = CampusBalanceService.parseBalanceItem('余额【1,116.25】元', '');
      expect(net!.amount, 1116.25);
      expect(net.note, isNull);

      final entities = CampusBalanceService.parseBalanceItem(
        '余额&nbsp;&#165;<span>-12.50</span>&nbsp;元',
        '余额数据更新于&nbsp;2026-07-03&nbsp;00:00:13',
      );
      expect(entities!.amount, -12.5);
      expect(entities.note, '余额数据更新于 2026-07-03 00:00:13');

      final described =
          CampusBalanceService.parseBalanceItem('余额116.25元', '网络认证计费余额');
      expect(described!.amount, 116.25);
      expect(described.note, isNull);

      expect(CampusBalanceService.parseBalanceItem('暂无数据', ''), isNull);
    });

    test('finds cardWid across nested objects, parent wrappers, and escaping',
        () {
      const escaped =
          r'{"cardLayout":"[{\"card\":{\"cardId\":\"SYS_CARD_X\",\"cardWid\":\"111\"}},'
          r'{\"card\":{\"cardId\":\"CUS_CARD_NEW_PERSONALDATA\",\"showTitle\":0,\"cardWid\":\"222\"}}]"}';
      expect(
        CampusBalanceService.findCardWid(
          escaped,
          CampusBalanceService.cardId,
        ),
        '222',
      );

      const nestedAndAdjacent = '''
      {
        "pageContext": {
          "showProgrammeEntity": {"platformType": 0},
          "pageInfoEntity": {
            "cardLayout": "[{\\"cardWid\\":\\"111\\",\\"cardId\\":\\"SYS_CARD_LASTESTAPP\\"},{\\"cardId\\":\\"CUS_CARD_NEW_PERSONALDATA\\",\\"cardConfig\\":{\\"style\\":{\\"theme\\":\\"blue\\"}},\\"title\\":{\\"zh_CN\\":\\"个人数据\\"},\\"cardWid\\":987654},{\\"cardId\\":\\"SYS_CARD_OTHER\\",\\"cardWid\\":\\"999\\"}]"
          }
        }
      }
      ''';
      expect(
        CampusBalanceService.findCardWid(
          nestedAndAdjacent,
          CampusBalanceService.cardId,
        ),
        '987654',
      );

      const parentWidWrapper = '''
      {
        "cards": [
          {"cardWid": "101", "card": {"cardId": "SYS_CARD_X"}},
          {"cardWid": "456789", "style": {"a": 1}, "card": {"cardId": "CUS_CARD_NEW_PERSONALDATA", "showTitle": 0}}
        ]
      }
      ''';
      expect(
        CampusBalanceService.findCardWid(
          parentWidWrapper,
          CampusBalanceService.cardId,
        ),
        '456789',
      );

      const doubleEscaped =
          r'{"cardLayout":"[{\\\"cardId\\\":\\\"CUS_CARD_NEW_PERSONALDATA\\\",\\\"cfg\\\":{\\\"a\\\":1},\\\"cardWid\\\":\\\"777888\\\"}]"}';
      expect(
        CampusBalanceService.findCardWid(
          doubleEscaped,
          CampusBalanceService.cardId,
        ),
        '777888',
      );

      const reversed =
          '{"cardWid":"333","cardName":"个人数据","cardId":"CUS_CARD_NEW_PERSONALDATA"}';
      expect(
        CampusBalanceService.findCardWid(
          reversed,
          CampusBalanceService.cardId,
        ),
        '333',
      );
      expect(
        CampusBalanceService.findCardWid('{}', CampusBalanceService.cardId),
        isNull,
      );
    });

    test('matches campus card and network item titles', () {
      expect(CampusBalanceService.isCampusCardTitle('校园一卡通'), isTrue);
      expect(CampusBalanceService.isNetworkTitle('网络计费'), isTrue);
      expect(CampusBalanceService.isNetworkTitle('图书借阅'), isFalse);
    });
  });

  group('CampusBalanceService HTTP protocol', () {
    test('uses Desktop UA on every hop, warms up SITEWID, and sends platformType',
        () async {
      final seenRequests = <({String method, Uri url, String? ua, String body})>[];
      final client = MockClient((req) async {
        seenRequests.add((
          method: req.method,
          url: req.url,
          ua: req.headers['User-Agent'],
          body: req.body,
        ));
        final path = req.url.path;
        if (req.url.host == 'ids.njust.edu.cn') {
          return http.Response(
            '',
            302,
            headers: {
              'location': 'https://ehall2.njust.edu.cn/login?ticket=ST-1',
            },
          );
        }
        if (path == '/login') {
          return http.Response(
            '',
            200,
            headers: {
              'set-cookie': 'WISCPSID=sid-1; Path=/',
            },
          );
        }
        if (path == '/default/index.html') {
          return http.Response(
            '<html></html>',
            200,
            headers: {
              'set-cookie': 'COM.WISEDU.CASP.SITEWID=site-1; Path=/',
            },
          );
        }
        if (path == '/getPageView') {
          expect(
            req.url.queryParameters['originalUrl'],
            CampusBalanceService.portalIndexHashUrl,
          );
          expect(req.url.queryParameters['lang'], 'zh_CN');
          expect(req.headers['Referer'], CampusBalanceService.portalIndexHashUrl);
          return _jsonResponse({
            'errcode': '0',
            'errmsg': '请求成功',
            'data': {
              'pageContext': {
                'showProgrammeEntity': {'platformType': 0},
                'pageInfoEntity': {
                  'cardLayout': jsonEncode([
                    {
                      'cardId': 'CUS_CARD_NEW_PERSONALDATA',
                      'nested': {'k': 'v'},
                      'cardWid': '88001',
                    }
                  ]),
                },
              },
            },
          });
        }
        if (path == '/execCardMethod/88001/CUS_CARD_NEW_PERSONALDATA') {
          final payload = jsonDecode(req.body) as Map<String, dynamic>;
          final param = payload['param'] as Map<String, dynamic>;
          expect(param['lang'], 'zh_CN');
          expect(param['platformType'], 0);
          switch (payload['method']) {
            case 'getPersonalDataList':
              return _jsonResponse({
                'errcode': '0',
                'data': [
                  {'wid': 'w-card', 'title': '校园一卡通', 'extraInfo': 'e1'},
                  {'wid': 'w-net', 'title': '网络计费', 'extraInfo': 'e2'},
                ],
              });
            case 'getPersonalDataDetail':
              if (param['wid'] == 'w-card') {
                return _jsonResponse({
                  'errcode': '0',
                  'data': {
                    'mainInfo': '余额 <span>45.80</span> 元',
                    'subInfo': '2026-12-03 18:00:00',
                  },
                });
              }
              return _jsonResponse({
                'errcode': '0',
                'data': {
                  'mainInfo': '余额【12.34】元',
                  'subInfo': '网络认证计费余额',
                },
              });
          }
        }
        return http.Response('unexpected ${req.url}', 404);
      });

      final session = NjustSession(client: client);
      final service = CampusBalanceService(session);
      final res = await service.fetchBalances();

      expect(res.card!.amount, 45.8);
      expect(res.card!.note, '2026-12-03 18:00:00');
      expect(res.network!.amount, 12.34);
      expect(res.network!.note, isNull);
      expect(seenRequests, isNotEmpty);
      for (final r in seenRequests) {
        expect(r.ua, NjustSession.desktopUserAgent);
      }
    });

    test('handles 200 REDIRECT/error404 by warming up default/index.html',
        () async {
      var pageViewCount = 0;
      var warmed = false;
      final client = MockClient((req) async {
        if (req.url.path == '/login') {
          return http.Response(
            '',
            200,
            headers: {'set-cookie': 'WISCPSID=sid-ok; Path=/'},
          );
        }
        if (req.url.path == '/default/index.html') {
          warmed = true;
          return http.Response(
            '<html></html>',
            200,
            headers: {'set-cookie': 'COM.WISEDU.CASP.SITEWID=site-ok; Path=/'},
          );
        }
        if (req.url.path == '/getPageView') {
          pageViewCount++;
          if (pageViewCount == 1) {
            return _jsonResponse(
              {'errcode': '0', 'errmsg': '请求成功', 'data': {}},
              headers: {
                'redirect': 'REDIRECT',
                'path': '/error/404?errorMsg=获取页面属性失败',
              },
            );
          }
          return _jsonResponse({
            'errcode': '0',
            'data': {
              'pageContext': {
                'showProgrammeEntity': {'platformType': 0},
                'pageInfoEntity': {
                  'cardLayout':
                      '[{"cardId":"CUS_CARD_NEW_PERSONALDATA","cardWid":"555"}]',
                },
              },
            },
          });
        }
        if (req.url.path.startsWith('/execCardMethod/555/')) {
          final payload = jsonDecode(req.body) as Map<String, dynamic>;
          if (payload['method'] == 'getPersonalDataList') {
            return _jsonResponse({
              'errcode': '0',
              'data': [
                {'wid': 'c1', 'title': '校园一卡通'},
              ],
            });
          }
          return _jsonResponse({
            'errcode': '0',
            'data': {'mainInfo': '88.88 元', 'subInfo': ''},
          });
        }
        return http.Response('not found', 404);
      });

      final session = NjustSession(client: client);
      session.cookieJar.importRawCookieHeader(
        'WISCPSID=sid-ok; COM.WISEDU.CASP.SITEWID=stale',
        domain: 'ehall2.njust.edu.cn',
      );
      final service = CampusBalanceService(session);
      final res = await service.fetchBalances();

      expect(warmed, isTrue);
      expect(pageViewCount, 2);
      expect(res.card!.amount, 88.88);
    });

    test('handles 200 REDIRECT to ids login via CAS re-auth or onAuthExpired',
        () async {
      var reloginCalled = 0;
      var casAuthed = false;
      final client = MockClient((req) async {
        if (req.url.host == 'ids.njust.edu.cn') {
          if (!casAuthed) {
            return http.Response.bytes(
              utf8.encode(
                '<html><title>统一身份认证</title><form id="pwdFromId"></form></html>',
              ),
              200,
              headers: {'content-type': 'text/html; charset=utf-8'},
            );
          }
          return http.Response(
            '',
            302,
            headers: {
              'location': 'https://ehall2.njust.edu.cn/login?ticket=ST-new',
            },
          );
        }
        if (req.url.path == '/login') {
          return http.Response(
            '',
            200,
            headers: {'set-cookie': 'WISCPSID=sid-fresh; Path=/'},
          );
        }
        if (req.url.path == '/default/index.html') {
          return http.Response(
            '<html></html>',
            200,
            headers: {'set-cookie': 'COM.WISEDU.CASP.SITEWID=site-1; Path=/'},
          );
        }
        if (req.url.path == '/getPageView') {
          final cookie = req.headers['Cookie'] ?? '';
          if (!cookie.contains('sid-fresh')) {
            return _jsonResponse(
              {'errcode': '0', 'errmsg': '请求成功', 'data': {}},
              headers: {
                'redirect': 'REDIRECT',
                'path':
                    'https://ids.njust.edu.cn/authserver/login?service=https://ehall2.njust.edu.cn/login',
              },
            );
          }
          return _jsonResponse({
            'errcode': '0',
            'data': {
              'pageContext': {
                'pageInfoEntity': {
                  'cardLayout':
                      '[{"cardId":"CUS_CARD_NEW_PERSONALDATA","cardWid":"777"}]',
                },
              },
            },
          });
        }
        if (req.url.path.startsWith('/execCardMethod/777/')) {
          final payload = jsonDecode(req.body) as Map<String, dynamic>;
          if (payload['method'] == 'getPersonalDataList') {
            return _jsonResponse({
              'errcode': '0',
              'data': [
                {'wid': 'n1', 'title': '网络计费'},
              ],
            });
          }
          return _jsonResponse({
            'errcode': '0',
            'data': {'mainInfo': '20.00 元', 'subInfo': ''},
          });
        }
        return http.Response('not found', 404);
      });

      final session = NjustSession(client: client);
      session.cookieJar.importRawCookieHeader(
        'WISCPSID=sid-expired; COM.WISEDU.CASP.SITEWID=site-1',
        domain: 'ehall2.njust.edu.cn',
      );
      final service = CampusBalanceService(session);
      final res = await service.fetchBalances(
        onAuthExpired: () async {
          reloginCalled++;
          casAuthed = true;
          return true;
        },
      );

      expect(reloginCalled, 1);
      expect(res.network!.amount, 20.0);
    });

    test('returns partial balance if only one sub-item fails', () async {
      final client = MockClient((req) async {
        if (req.url.path == '/getPageView') {
          return _jsonResponse({
            'errcode': '0',
            'data': {
              'pageContext': {
                'pageInfoEntity': {
                  'cardLayout':
                      '[{"cardId":"CUS_CARD_NEW_PERSONALDATA","cardWid":"321"}]',
                },
              },
            },
          });
        }
        if (req.url.path.startsWith('/execCardMethod/321/')) {
          final payload = jsonDecode(req.body) as Map<String, dynamic>;
          final param = payload['param'] as Map<String, dynamic>;
          if (payload['method'] == 'getPersonalDataList') {
            return _jsonResponse({
              'errcode': '0',
              'data': [
                {'wid': 'c1', 'title': '校园一卡通'},
                {'wid': 'n1', 'title': '网络计费'},
              ],
            });
          }
          if (param['wid'] == 'c1') {
            return _jsonResponse({
              'errcode': '0',
              'data': {'mainInfo': '31.50', 'subInfo': ''},
            });
          }
          return _jsonResponse({'errcode': '500', 'errmsg': '下游超时'});
        }
        return http.Response('not found', 404);
      });

      final session = NjustSession(client: client);
      session.cookieJar.importRawCookieHeader(
        'WISCPSID=sid-ok; COM.WISEDU.CASP.SITEWID=site-1',
        domain: 'ehall2.njust.edu.cn',
      );
      final service = CampusBalanceService(session);
      final res = await service.fetchBalances();

      expect(res.card!.amount, 31.5);
      expect(res.network, isNull);
    });
  });

  group('NjustSession.login forceIdsLogin', () {
    test('forces CAS auth even when bkjw session is still active', () async {
      var visitedIds = false;
      var postedCredentials = false;
      final client = MockClient((req) async {
        if (req.url.host == 'ids.njust.edu.cn' &&
            req.url.path == '/authserver/checkNeedCaptcha.htl') {
          return http.Response('{"isNeed":false}', 200);
        }
        if (req.url.host == 'ids.njust.edu.cn' && req.method == 'GET') {
          visitedIds = true;
          return http.Response.bytes(
            utf8.encode('''
            <html><title>统一身份认证</title>
            <form id="pwdFromId" action="/authserver/login">
              <input type="hidden" name="execution" value="e1s1" />
              <input type="hidden" id="pwdEncryptSalt" value="1234567890123456" />
            </form></html>
            '''),
            200,
            headers: {'content-type': 'text/html; charset=utf-8'},
          );
        }
        if (req.url.host == 'ids.njust.edu.cn' && req.method == 'POST') {
          postedCredentials = true;
          return http.Response(
            '',
            302,
            headers: {
              'location': 'https://bkjw.njust.edu.cn/njlgdx/framework/main.jsp',
              'set-cookie': 'CASTGC=fresh-tgc; Path=/authserver',
            },
          );
        }
        if (req.url.host == 'bkjw.njust.edu.cn') {
          return http.Response('<html><body>xsMain kbtable</body></html>', 200);
        }
        return http.Response('unexpected ${req.url}', 404);
      });

      final session = NjustSession(client: client);
      session.cookieJar.importRawCookieHeader(
        'JSESSIONID=still-alive',
        domain: 'bkjw.njust.edu.cn',
      );

      await session.login(
        username: '92410001',
        password: 'pw',
        forceIdsLogin: true,
      );

      expect(visitedIds, isTrue);
      expect(postedCredentials, isTrue);
      expect(
        session.cookieJar.cookieHeaderFor(
          Uri.parse('https://ids.njust.edu.cn/authserver/login'),
        ),
        contains('CASTGC=fresh-tgc'),
      );
    });
  });

  group('CampusBalanceCard', () {
    setUp(CampusBalanceCard.clearCache);

    testWidgets('shows both balances after loading', (tester) async {
      var calls = 0;
      await tester.pumpWidget(_wrap(CampusBalanceCard(
        isAuthenticated: true,
        isDemoMode: false,
        liquidGlass: false,
        fetch: () async {
          calls++;
          return const CampusBalances(
            card: BalanceItem(amount: 0.6, note: '2026-07-03 00:00:13'),
            network: BalanceItem(amount: 116.25),
          );
        },
      )));
      await tester.pumpAndSettle();

      expect(calls, 1);
      expect(find.text('一卡通余额'), findsOneWidget);
      expect(find.text('校园网余额'), findsOneWidget);
      expect(find.textContaining('0.60'), findsOneWidget);
      expect(find.textContaining('116.25'), findsOneWidget);
      expect(find.text('2026-07-03 00:00:13'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('balance_refresh_btn')));
      await tester.pumpAndSettle();
      expect(calls, 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('logged out shows a login hint and never fetches',
        (tester) async {
      var calls = 0;
      await tester.pumpWidget(_wrap(CampusBalanceCard(
        isAuthenticated: false,
        isDemoMode: false,
        liquidGlass: false,
        fetch: () async {
          calls++;
          return const CampusBalances();
        },
      )));
      await tester.pumpAndSettle();

      expect(calls, 0);
      expect(find.text('登录后查看'), findsNWidgets(2));
      expect(find.byKey(const ValueKey('balance_refresh_btn')), findsNothing);
    });

    testWidgets('expired session shows re-login hint and action button',
        (tester) async {
      var reloginTapped = 0;
      await tester.pumpWidget(_wrap(CampusBalanceCard(
        isAuthenticated: true,
        isDemoMode: false,
        liquidGlass: false,
        onRelogin: () => reloginTapped++,
        fetch: () async => throw const IdsLoginException('expired'),
      )));
      await tester.pumpAndSettle();

      expect(find.text('登录已失效，重新登录后可查看'), findsNWidgets(2));
      await tester.tap(find.byKey(const ValueKey('balance_relogin_btn')));
      expect(reloginTapped, 1);
      expect(tester.takeException(), isNull);
    });

    for (final c in <(String, Object, String)>[
      ('timeout', TimeoutException('slow'), '请求超时，点击刷新重试'),
      (
        'unreachable',
        http.ClientException('Connection refused'),
        '无法连接办事大厅，请检查网络后重试',
      ),
      ('parse', StateError('bad shape'), '余额数据解析失败（StateError），请反馈'),
    ]) {
      testWidgets('classifies ${c.$1} failures and reports the raw error',
          (tester) async {
        final reported = <Object>[];
        await tester.pumpWidget(_wrap(CampusBalanceCard(
          isAuthenticated: true,
          isDemoMode: false,
          liquidGlass: false,
          onFetchError: (e, _) => reported.add(e),
          fetch: () async => throw c.$2,
        )));
        await tester.pumpAndSettle();

        expect(find.text(c.$3), findsNWidgets(2));
        expect(find.text('网络异常，点击刷新重试'), findsNothing);
        expect(reported, [c.$2]);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('hydrates disk cache and auto-refreshes when sessionEpoch increments',
        (tester) async {
      var epoch = 0;
      var fetchCount = 0;
      final saved = <CampusBalances>[];

      Widget buildCard() => _wrap(CampusBalanceCard(
            isAuthenticated: true,
            isDemoMode: false,
            liquidGlass: false,
            sessionEpoch: epoch,
            cacheKey: 'stu-1',
            loadDiskCache: () async => (
              balances: const CampusBalances(
                card: BalanceItem(amount: 10.5),
                network: BalanceItem(amount: 20.0),
              ),
              cachedAt: DateTime.now(),
            ),
            saveDiskCache: (b) async => saved.add(b),
            fetch: () async {
              fetchCount++;
              return const CampusBalances(
                card: BalanceItem(amount: 99.9),
                network: BalanceItem(amount: 33.3),
              );
            },
          ));

      await tester.pumpWidget(buildCard());
      await tester.pumpAndSettle();

      expect(find.textContaining('10.50'), findsOneWidget);
      expect(find.textContaining('20.00'), findsOneWidget);
      expect(fetchCount, 0);

      epoch = 1;
      await tester.pumpWidget(buildCard());
      await tester.pumpAndSettle();

      expect(fetchCount, 1);
      expect(saved.length, 1);
      expect(find.textContaining('99.90'), findsOneWidget);
      expect(find.textContaining('33.30'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'shows campus network hint when network balance is null without cache',
        (tester) async {
      await tester.pumpWidget(_wrap(CampusBalanceCard(
        isAuthenticated: true,
        isDemoMode: false,
        liquidGlass: false,
        fetch: () async => const CampusBalances(
          card: BalanceItem(amount: 15.0),
          network: null,
        ),
      )));
      await tester.pumpAndSettle();

      expect(find.textContaining('15.00'), findsOneWidget);
      expect(find.text('需连接校园网刷新'), findsOneWidget);
      expect(find.text('暂无数据'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'preserves cached network balance with note when off-campus refresh returns null network, then clears note on campus',
        (tester) async {
      var refreshPhase = 0;
      final saved = <CampusBalances>[];

      await tester.pumpWidget(_wrap(CampusBalanceCard(
        isAuthenticated: true,
        isDemoMode: false,
        liquidGlass: false,
        cacheKey: 'stu-offcampus',
        loadDiskCache: () async => (
          balances: const CampusBalances(
            card: BalanceItem(amount: 10.5),
            network: BalanceItem(amount: 20.0),
          ),
          cachedAt: DateTime.now().subtract(const Duration(minutes: 20)),
        ),
        saveDiskCache: (b) async => saved.add(b),
        fetch: () async {
          refreshPhase++;
          if (refreshPhase == 1) {
            return const CampusBalances(
              card: BalanceItem(amount: 88.0),
              network: null,
            );
          }
          return const CampusBalances(
            card: BalanceItem(amount: 88.5),
            network: BalanceItem(amount: 35.0),
          );
        },
      )));
      await tester.pumpAndSettle();

      expect(refreshPhase, 1);
      expect(find.textContaining('88.00'), findsOneWidget);
      expect(find.textContaining('20.00'), findsOneWidget);
      expect(find.text('上次缓存 · 需连校园网刷新'), findsOneWidget);
      expect(saved.last.card?.amount, 88.0);
      expect(saved.last.network?.amount, 20.0);

      await tester.tap(find.byKey(const ValueKey('balance_refresh_btn')));
      await tester.pumpAndSettle();

      expect(refreshPhase, 2);
      expect(find.textContaining('88.50'), findsOneWidget);
      expect(find.textContaining('35.00'), findsOneWidget);
      expect(find.text('上次缓存 · 需连校园网刷新'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('CampusBalanceService WebVPN fallback & SettingsRepository cache merge',
      () {
    test('retries via WebVPN when direct network fetch fails off-campus',
        () async {
      final client = MockClient((req) async {
        final isVpn = req.url.host == WebVpnService.webVpnHost;
        final path = req.url.path;

        if (!isVpn && req.url.host == 'ids.njust.edu.cn') {
          return http.Response(
            '',
            302,
            headers: {
              'location': 'https://ehall2.njust.edu.cn/login?ticket=ST-1',
            },
          );
        }
        if (!isVpn && path == '/login') {
          return http.Response(
            '',
            200,
            headers: {'set-cookie': 'WISCPSID=sid-1; Path=/'},
          );
        }
        if (isVpn && path.contains('/login')) {
          return http.Response(
            '<html>ehall2 ok</html>',
            200,
            headers: {'set-cookie': 'wengine_vpn_ticketwebvpn=v1; Path=/'},
          );
        }
        if (path.endsWith('/default/index.html')) {
          return http.Response(
            '<html></html>',
            200,
            headers: {'set-cookie': 'COM.WISEDU.CASP.SITEWID=site-1; Path=/'},
          );
        }
        if (path.endsWith('/getPageView')) {
          return _jsonResponse({
            'errcode': '0',
            'data': {
              'pageContext': {
                'showProgrammeEntity': {'platformType': 0},
                'pageInfoEntity': {
                  'cardLayout': jsonEncode([
                    {
                      'cardId': 'CUS_CARD_NEW_PERSONALDATA',
                      'cardWid': isVpn ? '88002' : '88001',
                    }
                  ]),
                },
              },
            },
          });
        }
        if (path.contains('/execCardMethod/')) {
          final payload = jsonDecode(req.body) as Map<String, dynamic>;
          final param = payload['param'] as Map<String, dynamic>;
          switch (payload['method']) {
            case 'getPersonalDataList':
              return _jsonResponse({
                'errcode': '0',
                'data': [
                  {'wid': 'w-card', 'title': '校园一卡通'},
                  {'wid': 'w-net', 'title': '校园网余额'},
                ],
              });
            case 'getPersonalDataDetail':
              if (param['wid'] == 'w-card') {
                return _jsonResponse({
                  'errcode': '0',
                  'data': {'mainInfo': '余额 <span>45.80</span> 元'},
                });
              }
              if (!isVpn) {
                return _jsonResponse({
                  'errcode': '500',
                  'errmsg': 'campus billing unreachable',
                });
              }
              return _jsonResponse({
                'errcode': '0',
                'data': {'mainInfo': '余额【28.50】元'},
              });
          }
        }
        return http.Response('unexpected ${req.url}', 404);
      });

      final session = NjustSession(client: client)..useWebVpn = true;
      final service = CampusBalanceService(session);
      final res = await service.fetchBalances();

      expect(res.card?.amount, 45.8);
      expect(res.network?.amount, 28.5);
    });

    test(
        'preserves direct card balance on network timeout when WebVPN retry also fails',
        () async {
      final client = MockClient((req) async {
        final isVpn = req.url.host == WebVpnService.webVpnHost;
        final path = req.url.path;

        if (!isVpn && req.url.host == 'ids.njust.edu.cn') {
          return http.Response(
            '',
            302,
            headers: {
              'location': 'https://ehall2.njust.edu.cn/login?ticket=ST-1',
            },
          );
        }
        if (!isVpn && path == '/login') {
          return http.Response(
            '',
            200,
            headers: {'set-cookie': 'WISCPSID=sid-1; Path=/'},
          );
        }
        if (!isVpn && path.endsWith('/default/index.html')) {
          return http.Response(
            '<html></html>',
            200,
            headers: {'set-cookie': 'COM.WISEDU.CASP.SITEWID=site-1; Path=/'},
          );
        }
        if (!isVpn && path.endsWith('/getPageView')) {
          return _jsonResponse({
            'errcode': '0',
            'data': {
              'pageContext': {
                'showProgrammeEntity': {'platformType': 0},
                'pageInfoEntity': {
                  'cardLayout': jsonEncode([
                    {
                      'cardId': 'CUS_CARD_NEW_PERSONALDATA',
                      'cardWid': '88001',
                    }
                  ]),
                },
              },
            },
          });
        }
        if (!isVpn && path.contains('/execCardMethod/')) {
          final payload = jsonDecode(req.body) as Map<String, dynamic>;
          final param = payload['param'] as Map<String, dynamic>;
          if (payload['method'] == 'getPersonalDataList') {
            return _jsonResponse({
              'errcode': '0',
              'data': [
                {'wid': 'w-card', 'title': '校园一卡通'},
                {'wid': 'w-net', 'title': '校园网余额'},
              ],
            });
          }
          if (param['wid'] == 'w-card') {
            return _jsonResponse({
              'errcode': '0',
              'data': {'mainInfo': '余额 <span>45.80</span> 元'},
            });
          }
          await Future<void>.delayed(const Duration(milliseconds: 120));
          return _jsonResponse({
            'errcode': '0',
            'data': {'mainInfo': '余额【28.50】元'},
          });
        }
        if (isVpn) {
          return http.Response('webvpn unavailable', 502);
        }
        return http.Response('unexpected ${req.url}', 404);
      });

      final session = NjustSession(client: client)..useWebVpn = true;
      final service = CampusBalanceService(
        session,
        networkDetailTimeout: const Duration(milliseconds: 30),
      );
      final res = await service.fetchBalances();

      expect(res.card?.amount, 45.8);
      expect(res.network, isNull);
    });

    test(
        'SettingsRepository.saveCampusBalancesCache keeps cached network when partial update has null network',
        () async {
      SharedPreferences.setMockInitialValues({});
      final repo = SettingsRepository();

      await repo.saveCampusBalancesCache(
        'stu-1',
        const CampusBalances(
          card: BalanceItem(amount: 10.0),
          network: BalanceItem(amount: 25.5, note: '2026-12-01'),
        ),
      );
      await repo.saveCampusBalancesCache(
        'stu-1',
        const CampusBalances(
          card: BalanceItem(amount: 12.0),
          network: null,
        ),
      );

      final loaded = await repo.loadCampusBalancesCache('stu-1');
      expect(loaded, isNotNull);
      expect(loaded!.balances.card?.amount, 12.0);
      expect(loaded.balances.network?.amount, 25.5);
      expect(loaded.balances.network?.note, '2026-12-01');
    });
  });
}
