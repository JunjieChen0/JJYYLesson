import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/lost_found_item.dart';
import 'package:njust_schedule/services/njust_ehall_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/views/lost_found_publish_page.dart';
import 'package:njust_schedule/views/my_lost_found_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Ehall {
  final posts = <({String path, Map<String, String> fields})>[];
  final deleted = <Map<String, String>>[];
  final listed = <String?>[];
  http.Response Function() answer = () => _json({'code': '0'});

  static http.Response _json(Object body) => http.Response.bytes(
        utf8.encode(jsonEncode(body)),
        200,
        headers: {'content-type': 'application/json;charset=UTF-8'},
      );

  late final client = MockClient((request) async {
    final path = request.url.path;
    if (path.endsWith('_insert.do')) {
      posts.add((path: path.split('/').last, fields: request.bodyFields));
      return answer();
    }
    if (path.endsWith('getUserDetails.do')) return _json({'userName': '张三'});
    if (path.endsWith('itemRemoveByWid.do')) {
      deleted.add(request.url.queryParameters);
      return _json({'success': true});
    }
    if (path.endsWith('getMyItemPagination.do')) {
      listed.add(request.bodyFields['type']);
      return _json({
        'totalSize': 1,
        'rows': [
          if (deleted.isEmpty)
            {'WID': 'w1', 'BT': '黑色雨伞', 'WPLX': 'WP_QT', 'WPMS': '长柄'},
        ],
      });
    }
    return http.Response('<html><body>ok</body></html>', 200);
  });

  late final service = NjustEhallService(NjustSession(client: client));
}

void main() {
  late _Ehall ehall;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ehall = _Ehall();
  });

  Future<List<bool?>> open(WidgetTester tester, Widget page) async {
    final session = NjustSession(client: ehall.client);
    session.cookieJar.saveFromResponse(
      Uri.parse('https://ids.njust.edu.cn/authserver/login'),
      {'set-cookie': 'A=x; Path=/authserver'},
    );
    final controller =
        await AppController.create(loadAssets: false, session: session);
    addTearDown(controller.dispose);
    final results = <bool?>[];
    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => results.add(
                await Navigator.push(
                  context,
                  MaterialPageRoute<bool>(builder: (_) => page),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return results;
  }

  Finder field(String key) => find.byKey(ValueKey('lost_found_field_$key'));

  LostFoundPublishPage page(LostFoundPostType type) => LostFoundPublishPage(
        ehall: ehall.service,
        postType: type,
        categories: LostFoundCategory.defaultCategories,
      );

  Future<void> send(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('lost_found_send')));
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester) async {
    await tester.enterText(field('title'), '捡到雨伞');
    await tester.enterText(field('description'), '黑色 & 长柄');
    await tester.enterText(field('contact'), '12345');
  }

  testWidgets('a found item is posted once, after asking', (tester) async {
    final results = await open(tester, page(LostFoundPostType.found));
    await send(tester);
    expect(find.text('请填写'), findsNWidgets(3));

    await fill(tester);
    await send(tester);
    expect(ehall.posts, isEmpty);
    await tester.tap(find.byKey(const ValueKey('lost_found_confirm')));
    await tester.pumpAndSettle();
    expect(ehall.posts.single.path, 'zl_insert.do');
    expect(ehall.posts.single.fields, {
      'BT': '捡到雨伞',
      'WPLX': 'WP_QT',
      'LXRXM': '张三',
      'LXFSLX': 'LXFS_SJ',
      'LXFS': '12345',
      'WPMS': '黑色 & 长柄',
      'LQDD': '线下联系自取',
    });
    expect(results, [true]);
  });

  testWidgets('a double tap asks and posts only once', (tester) async {
    final results = await open(tester, page(LostFoundPostType.found));
    await fill(tester);
    final button = find.byKey(const ValueKey('lost_found_send'));
    await tester.tap(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('lost_found_confirm')));
    await tester.pumpAndSettle();
    expect(ehall.posts, hasLength(1));
    expect(results, [true]);
  });

  testWidgets('a lost item needs neither place nor description', (
    tester,
  ) async {
    await open(tester, page(LostFoundPostType.lost));
    expect(field('place'), findsNothing);
    await tester.enterText(field('title'), '丢失钥匙');
    await tester.enterText(field('contact'), '12345');
    await send(tester);
    await tester.tap(find.byKey(const ValueKey('lost_found_confirm')));
    await tester.pumpAndSettle();
    expect(ehall.posts.single.path, 'xwxx_insert.do');
    expect(ehall.posts.single.fields.containsKey('LQDD'), isFalse);
  });

  for (final (name, answer, text) in [
    ('refused', () => _Ehall._json({'code': '1'}), '学校没有接受这次发布'),
    (
      'unclear',
      () => http.Response('', 302, headers: {'location': '/elsewhere'}),
      '没有收到学校的确认'
    ),
    ('failed on the server', () => http.Response('', 502), '没有收到学校的确认'),
    (
      'broken off',
      () => throw http.ClientException('connection closed'),
      '没有收到学校的确认'
    ),
  ]) {
    testWidgets('$name: stays open, and sends nothing twice', (tester) async {
      ehall.answer = answer;
      final results = await open(tester, page(LostFoundPostType.found));
      await fill(tester);
      await send(tester);
      await tester.tap(find.byKey(const ValueKey('lost_found_confirm')));
      await tester.pumpAndSettle();
      expect(find.textContaining(text), findsOneWidget);
      expect(ehall.posts, hasLength(1));
      expect(results, isEmpty);
    });
  }

  testWidgets('own posts are listed, and deleted after asking', (tester) async {
    final results = await open(
      tester,
      MyLostFoundPage(ehall: ehall.service, postType: LostFoundPostType.lost),
    );
    expect(ehall.listed, ['xw']);
    expect(find.text('黑色雨伞'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('lost_found_delete_w1')));
    await tester.pumpAndSettle();
    expect(ehall.deleted, isEmpty);
    await tester.tap(find.byKey(const ValueKey('lost_found_confirm')));
    await tester.pumpAndSettle();
    expect(ehall.deleted.single, {'WID': 'w1', 'type': 'sw'});
    expect(find.text('黑色雨伞'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(results, [true]);
  });
}
