import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/course_selection.dart';
import 'package:njust_schedule/services/course_selection_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/views/course_selection_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Same markup as the real page; [data] is what JWC adds to the script.
String _page({String data = '', String notice = '', String rows = ''}) => '''
<html><head><title>学生选课</title></head><body>
<table id="tbKxkc"><tr><th>学年学期</th><th>选课类别</th><th>选课阶段</th>
<th>选课阶段类别</th><th>选课开始时间</th><th>选课结束时间</th><th>操作</th></tr>$rows</table>
<script>
var syspath = "/njlgdx";
//所有可选课程
var xkkcData = new Array(); $data
init();
function init(){
	if( '$notice'!=''){
	alert('$notice');
	}else {
		initData();
	}
}
function funSearchKxkc(){
	for(var i = 0 ; i < xkkcData.length ; i++){
		var tmpKc = xkkcData[i];
	}
}
</script></body></html>''';

const _fields =
    "'2026-2027-2','通识选修课','第一轮','网上选课','2027-01-05 12:30','2027-01-08 23:00','Z1','B1','01'";

void main() {
  List<SelectionRound> parse(String html) =>
      CourseSelectionService.parseRounds(html).rounds;

  group('parseRounds', () {
    test('reads the empty page as no rounds', () {
      expect(parse(_page()), isEmpty);
    });

    test('reads rounds however the script adds them', () {
      for (final data in [
        'xkkcData[0] = [$_fields];',
        'xkkcData[0]=new Array($_fields);',
        'xkkcData.push([$_fields]);',
        'xkkcData[xkkcData.length] = [${_fields.replaceAll("'", '"')}];',
      ]) {
        final round = parse(_page(data: data)).single;
        expect(round.semester, '2026-2027-2', reason: data);
        expect(round.category, '通识选修课');
        expect(round.stage, '第一轮');
        expect(round.stageType, '网上选课');
        expect(round.startText, '2027-01-05 12:30');
        expect(round.endText, '2027-01-08 23:00');
      }
    });

    test('reads several rounds and rows written into the table', () {
      expect(
        parse(_page(data: 'xkkcData[0] = [$_fields];\nxkkcData[1] = [$_fields];')),
        hasLength(2),
      );
      const row = '<tr><td>2026-2027-2</td><td>必修</td><td>第一轮</td><td></td>'
          '<td>2027-01-05</td><td>2027-01-08</td><td>进入选课</td></tr>';
      expect(parse(_page(rows: row)).single.category, '必修');
    });

    test('never reports an unknown page as empty', () {
      for (final html in [
        '<html><body>系统维护中</body></html>',
        _page(data: 'xkkcData = loadRounds();'),
        _page(data: 'var t = [$_fields]; xkkcData[0] = t;'),
        _page(data: "xkkcData[0] = ['2026-2027-2','必修'];"),
        _page().replaceAll('xkkcData', 'other'),
      ]) {
        expect(() => parse(html), throwsFormatException, reason: html);
      }
    });

    test('keeps the message shown by JWC', () {
      expect(
        CourseSelectionService.parseRounds(_page(notice: '不在选课时间')).notice,
        '不在选课时间',
      );
    });
  });

  test('round status follows Beijing time', () {
    SelectionRoundStatus at(DateTime now, {String end = '2027-01-08 23:00'}) =>
        SelectionRound(
          semester: '',
          category: '',
          stage: '',
          stageType: '',
          startText: '2027-01-05 12:30',
          endText: end,
        ).statusAt(now);

    expect(at(DateTime.utc(2027, 1, 5, 4, 29)), SelectionRoundStatus.upcoming);
    expect(at(DateTime.utc(2027, 1, 5, 4, 30)), SelectionRoundStatus.open);
    expect(at(DateTime.utc(2027, 1, 8, 15)), SelectionRoundStatus.ended);
    expect(
      at(DateTime.utc(2027, 1, 8, 15, 59), end: '2027-01-08'),
      SelectionRoundStatus.open,
    );
    expect(
      at(DateTime.utc(2027, 1, 6), end: '另行通知'),
      SelectionRoundStatus.unknown,
    );
  });

  group('page', () {
    late String body;
    late List<http.Request> requests;

    setUp(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('com.junjie.jjyylesson/system_integration'),
        (call) async => null,
      );
    });

    Future<void> open(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      requests = [];
      final session = NjustSession(
        client: MockClient((request) async {
          requests.add(request);
          return http.Response.bytes(
            utf8.encode(body),
            200,
            headers: {'content-type': 'text/html;charset=UTF-8'},
          );
        }),
      );
      final controller =
          await AppController.create(loadAssets: false, session: session);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(home: CourseSelectionPage()),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('says that no round is announced', (tester) async {
      body = _page();
      await open(tester);
      expect(find.text('学校暂未公布选课轮次'), findsOneWidget);
      expect(find.text('去教务处官网选课'), findsOneWidget);
      // Only reads; HEAD is the check of the network route.
      expect(requests.map((r) => r.method).toSet(), {'HEAD', 'GET'});
    });

    testWidgets('lists rounds with their status', (tester) async {
      body = _page(
        data: 'xkkcData[0] = [${_fields.replaceAll('2027-01', '2020-01')}];',
      );
      await open(tester);
      expect(find.text('第一轮'), findsOneWidget);
      expect(find.text('已结束'), findsOneWidget);
      expect(find.text('2020-01-05 12:30 至 2020-01-08 23:00'), findsOneWidget);
    });

    testWidgets('sends people to JWC when the page is not understood', (
      tester,
    ) async {
      body = _page(data: 'xkkcData = loadRounds();');
      await open(tester);
      expect(find.text('没能识别学校的选课页面，请到教务处官网查看'), findsOneWidget);
      expect(find.text('学校暂未公布选课轮次'), findsNothing);
    });

    testWidgets('asks to sign in when the session expired', (tester) async {
      body = '<html><body><form id="pwdFromId"></form></body></html>';
      await open(tester);
      expect(find.text('去登录'), findsOneWidget);
      expect(find.text('学校暂未公布选课轮次'), findsNothing);
    });
  });
}
