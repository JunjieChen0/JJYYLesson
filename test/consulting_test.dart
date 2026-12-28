import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/consulting.dart';
import 'package:njust_schedule/services/consulting_service.dart';
import 'package:njust_schedule/services/njust_ehall_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/views/consulting_ask_page.dart';
import 'package:njust_schedule/views/consulting_detail_page.dart';
import 'package:njust_schedule/views/consulting_page.dart';
import 'package:njust_schedule/widgets/student_affairs_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Platform {
  final requests = <({String path, Map<String, String> fields})>[];
  int total = 21;
  int warnings = 0;
  String readTime = '2';
  http.Response Function() saved = () => json({'success': true});

  static http.Response json(Object body) => http.Response.bytes(
        utf8.encode(jsonEncode(body)),
        200,
        headers: {'content-type': 'application/json;charset=UTF-8'},
      );

  Iterable<Map<String, String>> to(String path) => requests
      .where((request) => request.path == path)
      .map((request) => request.fields);

  Map<String, Object?> _row(int index) => {
        'WID': 'q$index',
        'ZXBT': '示例问题$index',
        'WT': '第一行\n第二行 & 其他',
        'ZXQMC': '示例部门',
        'ZXLX': '咨询',
        'TWSJ': '2026-12-20 10:30:00',
        'ZT': index == 2 ? '0' : '1',
        'HFONE': '<p><br></p>',
        'HFFINAL': index == 2 ? null : '<p>可以的，<b>请到</b>大厅办理。</p>',
        'HFSJFINAL': '2026-12-21 09:00:00',
        'TWRXM': '提问人姓名',
        'TWR': '提问人学号',
        'LXFS': '提问人电话',
        'TP': null,
      };

  /// The school only lets in whoever asked for the routes of the application.
  bool isAllowed = false;

  /// Lets an answer come late.
  Future<void>? zonesHeldUp;

  late final client = MockClient((request) async {
    final path = request.url.path.split('/').last;
    if (request.method == 'POST') {
      requests.add((path: path, fields: request.bodyFields));
    }
    if (path == 'getRouteConfig.do') isAllowed = true;
    if (request.method == 'POST' && path != 'getUserDetails.do' && !isAllowed) {
      return http.Response.bytes(
        const [0xFF, 0xD8, 0xFF, 0xE0],
        403,
        headers: {'content-type': 'image/jpeg'},
      );
    }
    switch (path) {
      case 'queryConsultZoneByUser.do':
        await zonesHeldUp;
        return json({
          'list': [
            {'WID': 'z1', 'ZXQMC': '示例部门'},
            {'WID': 'z2', 'ZXQMC': '另一部门'},
          ],
        });
      case 'queryConsultingList.do':
        final page = int.parse(request.bodyFields['pageNumber']!);
        final first = (page - 1) * 20 + 1;
        return json({
          'total': '$total',
          'list': total == 0
              ? null
              : [for (var i = first; i <= total && i < first + 20; i++) _row(i)],
        });
      case 'queryMyConsultingList.do':
        return json({'total': '0', 'list': null});
      case 'cxyhxsfywcldjg.do':
        return json({
          'datas': {
            'cxyhxsfywcldjg': {
              'totalSize': warnings,
              'rows': [for (var i = 0; i < warnings; i++) {}],
            },
          },
        });
      case 'T_IT_ZXZX_REMIND_SET_QUERY.do':
        return json({
          'datas': {
            'T_IT_ZXZX_REMIND_SET_QUERY': {
              'rows': [
                {'CONTENT': '<p>第一条 文明提问</p>', 'READ_TIME': readTime},
              ],
            },
          },
        });
      case 'getUserDetails.do':
        return json({'userName': '示例同学'});
      case 'saveConsultInfo.do':
        return saved();
    }
    return http.Response('<html><body>ok</body></html>', 200);
  });
}

void main() {
  late _Platform platform;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    platform = _Platform();
  });

  Future<void> open(WidgetTester tester, {double width = 400}) async {
    await tester.binding.setSurfaceSize(Size(width, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final session = NjustSession(client: platform.client);
    session.cookieJar.saveFromResponse(
      Uri.parse('https://ids.njust.edu.cn/authserver/login'),
      {'set-cookie': 'A=x; Path=/authserver'},
    );
    final controller =
        await AppController.create(loadAssets: false, session: session);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: const MaterialApp(home: ConsultingPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  test('whoever asked is not kept', () {
    final question = ConsultingQuestion.fromJson(platform._row(1));
    expect(
      [
        question.title,
        question.html,
        question.zone,
        question.type,
        question.replyHtml,
        question.firstReplyHtml,
        question.photoToken,
      ].join(),
      isNot(contains('提问人')),
    );
    expect(question.askedAt, '2026-12-20 10:30');
  });

  testWidgets('lists questions with their answers and loads more', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('共 21 条'), findsOneWidget);
    expect(find.text('示例问题1'), findsOneWidget);
    expect(find.text('第一行 第二行 & 其他'), findsWidgets);
    expect(find.text('示例部门回复：可以的，请到大厅办理。'), findsWidgets);
    expect(find.text('未回复'), findsOneWidget);
    expect(find.textContaining('提问人'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('示例问题21'),
      600,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(platform.to('queryConsultingList.do').last['pageNumber'], '2');
    expect(tester.takeException(), isNull);
  });

  testWidgets('searches and filters', (tester) async {
    await open(tester, width: 320);
    await tester.enterText(
      find.byKey(const ValueKey('consulting_search')),
      ' 奖学金 ',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.tap(find.text('咨询部门'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('另一部门'));
    await tester.pumpAndSettle();
    final last = platform.to('queryConsultingList.do').last;
    expect(last['search'], '奖学金');
    expect(last['consultZone'], 'z2');
    expect(last['consultType'], 'ALL');
    expect(platform.to('queryConsultZoneByUser.do'), hasLength(1));

    platform.total = 0;
    await tester.enterText(
      find.byKey(const ValueKey('consulting_search')),
      '没有',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('没有符合条件的咨询'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows one question in full', (tester) async {
    await open(tester);
    await tester.tap(find.text('示例问题1'));
    await tester.pumpAndSettle();
    expect(find.byType(ConsultingDetailPage), findsOneWidget);
    expect(find.textContaining('第一行\n第二行', findRichText: true),
        findsOneWidget);
    // An empty first reply is left out.
    expect(find.text('预回复'), findsNothing);
    expect(find.text('示例部门 · 2026-12-21 09:00'), findsOneWidget);
  });

  testWidgets('own questions load when first shown', (tester) async {
    await open(tester);
    expect(platform.to('queryMyConsultingList.do'), isEmpty);
    await tester.tap(find.text('我的咨询'));
    await tester.pumpAndSettle();
    expect(platform.to('queryMyConsultingList.do').single['consultState'], '0');
    expect(find.text('你还没有提过问题'), findsOneWidget);
  });

  group('asking', () {
    Future<void> openForm(WidgetTester tester) async {
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('consulting_ask')));
      // Loading, then the seconds to read.
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.tap(find.byKey(const ValueKey('consulting_agree')));
      await tester.pumpAndSettle();
    }

    Finder field(String key) => find.byKey(ValueKey('consulting_field_$key'));

    Future<void> fill(WidgetTester tester) async {
      await tester.tap(field('zone'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('另一部门').last);
      await tester.pumpAndSettle();
      await tester.enterText(field('title'), '标题');
      await tester.enterText(field('text'), '内容 & 符号');
      await tester.enterText(field('phone'), '12345');
    }

    Future<void> send(WidgetTester tester) async {
      await tester.tap(find.byKey(const ValueKey('consulting_send')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('lost_found_confirm')));
      await tester.pumpAndSettle();
    }

    testWidgets('the rules have to be read first', (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('consulting_ask')));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.textContaining('文明提问'), findsOneWidget);
      expect(find.textContaining('姓名和学号'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('consulting_agree')));
      await tester.pump();
      expect(find.byKey(const ValueKey('consulting_send')), findsNothing);
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.tap(find.byKey(const ValueKey('consulting_agree')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('consulting_send')), findsOneWidget);
    });

    testWidgets('is sent once, after asking', (tester) async {
      await openForm(tester);
      await tester.tap(find.byKey(const ValueKey('consulting_send')));
      await tester.pumpAndSettle();
      expect(find.text('请选择咨询部门'), findsOneWidget);
      expect(platform.to('saveConsultInfo.do'), isEmpty);
      await fill(tester);
      await send(tester);
      expect(platform.to('saveConsultInfo.do').single, {
        'ZXBT': '标题',
        'ZXQID': 'z2',
        'ZXLXID': ConsultingType.question.id,
        'WT': '内容 & 符号',
        'HOW_TODO': '',
        'TP': '',
        'GK': 'NO',
        'XXTX': '1',
        'LXFS': '12345',
        'TWRXM': '示例同学',
        'LY': '0',
      });
      expect(find.byType(ConsultingAskPage), findsNothing);
      expect(platform.to('queryMyConsultingList.do'), isNotEmpty);
    });

    testWidgets('a late refresh leaves the chosen office alone', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('consulting_ask')));
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      final late = Completer<void>();
      platform.zonesHeldUp = late.future;
      unawaited(
        tester
            .state<XgLoaderState<ConsultingRules>>(
              find.byType(XgLoader<ConsultingRules>),
            )
            .reload(),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byKey(const ValueKey('consulting_agree')));
      await tester.pumpAndSettle();
      await fill(tester);
      late.complete();
      await tester.pumpAndSettle();
      await send(tester);
      expect(platform.to('saveConsultInfo.do').single['ZXQID'], 'z2');
      expect(tester.takeException(), isNull);
    });

    testWidgets('an unclear answer does not invite a second try', (
      tester,
    ) async {
      platform.saved = () => throw http.ClientException('gone');
      await openForm(tester);
      await fill(tester);
      await send(tester);
      expect(platform.to('saveConsultInfo.do'), hasLength(1));
      expect(find.textContaining('不要重复提问'), findsOneWidget);
      expect(find.byType(ConsultingAskPage), findsOneWidget);
    });

    testWidgets('what the school says is shown', (tester) async {
      platform.saved = () =>
          _Platform.json({'success': false, 'msg': '今天的次数用完了'});
      await openForm(tester);
      await fill(tester);
      await send(tester);
      expect(find.text('今天的次数用完了'), findsOneWidget);
    });

    testWidgets('a warning has to be confirmed on the site', (tester) async {
      platform.warnings = 1;
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('consulting_ask')));
      await tester.pumpAndSettle();
      expect(find.textContaining('平台使用提醒'), findsOneWidget);
      expect(find.byKey(const ValueKey('consulting_agree')), findsNothing);
    });
  });

  test('a list in another shape is an error', () async {
    final service = ConsultingService(
      NjustEhallService(
        NjustSession(
          client: MockClient((_) async => _Platform.json({'code': '0'})),
        ),
      ),
    );
    await expectLater(
      service.loadQuestions(
        (zone: 'ALL', type: 'ALL', state: 'ALL', search: ''),
      ),
      throwsA(isA<Exception>()),
    );
  });
}
