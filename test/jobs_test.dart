import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/data/schedule_time_format.dart';
import 'package:njust_schedule/models/job_event.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/views/jobs_page.dart';
import 'package:njust_schedule/views/public_site_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'fake_web_view.dart';

String _day(int days) {
  final day = ScheduleTimeFormat.nowBeijing().add(Duration(days: days));
  return '${day.year}-${'${day.month}'.padLeft(2, '0')}-'
      '${'${day.day}'.padLeft(2, '0')}';
}

void main() {
  late FakeWebView view;
  late List<({String path, Map<String, dynamic> body})> asked;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WebViewPlatform.instance = view = FakeWebView();
    asked = [];
  });

  /// Refuses with a picture until the user was at the sign-in page.
  Future<AppController> open(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var isSignedIn = false;
    final session = NjustSession(
      client: MockClient((request) async {
        if (request.method == 'GET') {
          if (request.url.host == 'ids.njust.edu.cn') {
            isSignedIn = true;
            return http.Response(
              '',
              302,
              headers: {'location': 'https://ehall2.njust.edu.cn/login?ticket=1'},
            );
          }
          return http.Response(
            '<html></html>',
            200,
            headers: {
              'set-cookie': 'COM.WISEDU.CASP.SITEWID=1; Path=/, '
                  'WISCPSID=2; Path=/',
            },
          );
        }
        if (!isSignedIn) return http.Response('PNG', 502);
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        asked.add((path: request.url.path.split('/').last, body: body));
        final isFair = request.url.path.endsWith('getZphPageList');
        return http.Response.bytes(
          utf8.encode(jsonEncode({
            'success': true,
            'result': {
              'total': 2,
              'records': [
                if (isFair) ...[
                  {
                    'zphid': '1',
                    'zphmc': '示例招聘会',
                    'jbkssj': '${_day(3)} 14:30:00',
                    'jbjssj': '${_day(3)} 17:00:00',
                    'jbcd': '体育中心',
                    'lxr': '示例老师',
                    'lxdh': '025',
                  },
                  {
                    'zphid': '2',
                    'zphmc': '过去的招聘会',
                    'jbkssj': '${_day(-3)} 14:30:00',
                    'jbjssj': '${_day(-3)} 17:00:00',
                  },
                ] else
                  {
                    'xjhid': '3',
                    'xjhmc': '示例宣讲会',
                    'kssjd': '${_day(0)} 18：30-20：30',
                    'jssjd': '18：30-20：30',
                    'jbdd': '四教',
                    'zplxr': '张**',
                    'lxdh': '1***',
                  },
              ],
            },
          })),
          200,
        );
      }),
    );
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
        child: const MaterialApp(home: JobsPage()),
      ),
    );
    await tester.pumpAndSettle();
    return controller;
  }

  testWidgets('lists fairs and talks at the school', (tester) async {
    await open(tester);
    expect(asked.last.path, 'getZphPageList');
    expect(asked.last.body['xxdm'], '10288');
    expect(find.text('示例招聘会'), findsOneWidget);
    expect(find.text('3 天后'), findsOneWidget);
    expect(find.textContaining('14:30–17:00'), findsNWidgets(2));
    expect(find.text('联系人 示例老师 025'), findsOneWidget);
    expect(find.text('已结束'), findsOneWidget);
    expect(find.byTooltip('加入日程'), findsOneWidget);

    await tester.tap(find.text('宣讲会'));
    await tester.pumpAndSettle();
    expect(find.text('示例宣讲会'), findsOneWidget);
    expect(find.text('今天'), findsOneWidget);
    expect(find.textContaining('18:30-20:30'), findsOneWidget);
    expect(find.textContaining('张**'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('searches', (tester) async {
    await open(tester);
    await tester.enterText(find.byKey(const ValueKey('jobs_search')), ' 华为 ');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(asked.last.body['keyword'], '华为');
  });

  testWidgets('one of them goes into the agenda', (tester) async {
    final controller = await open(tester);
    await tester.tap(find.byTooltip('加入日程'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '示例招聘会'), findsOneWidget);
    // Adding it again changes the first.
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byKey(const ValueKey('agenda_save_btn')));
      await tester.pumpAndSettle();
      expect(controller.agendaViewModel.tasks, hasLength(1));
      if (i == 0) {
        await tester.tap(find.byTooltip('加入日程'));
        await tester.pumpAndSettle();
      }
    }
  });

  testWidgets('details are on the site', (tester) async {
    await open(tester);
    await tester.tap(find.text('示例招聘会'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byType(PublicSitePage), findsOneWidget);
    expect('${view.loaded.single}',
        'https://njust.91job.org.cn/sub-station/recruitmentDetail'
        '?zphid=1&xxdm=10288');
  });

  test('a time nobody can read is left out', () {
    final event = JobEvent.fromJson(JobEventKind.talk, {
      'xjhid': 1,
      'xjhmc': '某',
      'kssjd': '2026-12-28 下午',
      'jssjd': '下午',
    })!;
    expect(event.startMinutes, isNull);
    expect(event.startsAt, DateTime(2026, 12, 28));
    expect(JobEvent.fromJson(JobEventKind.talk, {'xjhid': 1}), isNull);
  });
}
