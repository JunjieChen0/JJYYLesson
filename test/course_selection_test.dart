import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/l10n/app_localizations.dart';
import 'package:njust_schedule/models/course_selection.dart';
import 'package:njust_schedule/services/course_selection_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/views/course_selection_courses_page.dart';
import 'package:njust_schedule/views/course_selection_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Same markup as the real page; [data] is what JWC adds to `initData`.
String _page({String data = '', String notice = ''}) => '''
<html><head><title>学生选课</title></head><body>
<table id="tbKxkc"><tr><th>学年学期</th><th>选课类别</th><th>选课阶段</th>
<th>选课阶段类别</th><th>选课开始时间</th><th>选课结束时间</th><th>操作</th></tr></table>
<script>
var syspath = "/njlgdx";
//所有可选课程
var xkkcData = new Array(); 
init();
function init(){
	if( '$notice'!=''){
	alert('$notice');
	}else {
		initData();
	}
}
function initData(){
	$data
	initLoad();
}
function funSearchKxkc(){
	for(var i = 0 ; i < xkkcData.length ; i++){
		var tmpKc = xkkcData[i];
	}
}
</script></body></html>''';

/// A row as JWC writes it. Numbers stay bare, texts are quoted.
String _row(String array, int index, List<Object> cells) => [
      '\t\tvar tmpKc = Array();',
      for (final (i, cell) in cells.indexed)
        if (array == 'xkkcData' && cells.length == 32 && i == 5)
          '\t\tif("0"=="0"){\n\t\t\ttmpKc[5] =$cell;\n\t\t}else{\n'
              '\t\t\ttmpKc[5]="0";\n\t\t}'
        else if (cells.length == 32 && i == 25)
          '\t\ttmpKc[25] = ""+"";'
        else
          '\t\ttmpKc[$i] = ${cell is String ? '"$cell"' : cell}; ',
      '\t\t$array[$index] = tmpKc;',
    ].join('\n');

String _round({
  int index = 0,
  String start = '2026-12-29 07:00',
  String end = '2027-01-04 11:00',
}) =>
    _row('xkkcData', index, [
      '2026-2027-2', '选修课', '一选', '必修课', start, end, '491', '101', '1',
    ]);

String _offered(
  int index,
  String id, {
  String name = '数字图像处理',
  String code = '06000001',
  String weeks = '2-6<br />2-6',
  String times = '星期一(04-05小节)<br />星期四(08-10小节)',
  int remaining = 96,
  int locked = 0,
}) =>
    _row('xkkcData', index, [
      ' ', name, '计算机学院', '任选', '2.0', remaining, 96, '教师甲', weeks, times, //
      'Ⅳ-A211', id, code, '0', '3', '32.0', '', '', '班级', '', //
      '', ',2,3,4,5,6,', ',104,105,408,409,410,', '', '0', '', '', '50', 'false', 0, //
      locked, '备注：无',
    ]);

String _selected(
  int index,
  String id, {
  String name = '操作系统',
  String code = '06000009',
  String weeks = '1-8',
  String times = '星期三(04-05小节)',
  String locked = '0',
}) =>
    _row('yxkcData', index, [
      id, name, '计算机学院', '一选', '3.0', weeks, times, '', '48.0', 'Ⅳ-B101', //
      '教师乙', 'GUID', '必修', locked, '1', '', '', 90, '', '', 90, '', code,
    ]);

String _coursePage(List<String> rows) => '''
<html><head><title>选课</title></head><body>
<table id="tbKxkc"><tr><th>操作</th><th>课程名称</th><th>分组名</th><th>专业方向</th>
<th>课序号</th><th>余量</th><th>教师</th><th>周次</th><th>时间</th><th>学分</th>
<th>课程属性</th><th>地点</th><th>备注</th></tr></table>
<script>
//所有可选课程
var xkkcData = new Array(); 
//已选课程数据
var yxkcData = new Array();
function initData(){
${rows.join('\n')}
	initLoad();
}
function funExistsYxkc(jx0404id){
	for(var i = 0 ; i < yxkcData.length ; i++){
		if(yxkcData[i][0] == jx0404id ){ return yxkcData[i]; }
	}
}
function funSearchYxkc(){ var tmpKcX = xkkcData[ii]; }
</script></body></html>''';

const _entry =
    SelectionEntry(roundId: '491', selectionId: '101', category: '1');

void main() {
  List<SelectionRound> parse(String html) =>
      CourseSelectionService.parseRounds(html).rounds;

  group('parseRounds', () {
    test('reads the empty page as no rounds', () {
      expect(parse(_page()), isEmpty);
    });

    test('reads the rounds of an open selection', () {
      final rounds =
          parse(_page(data: '${_round()}\n${_round(index: 1)}'));
      expect(rounds, hasLength(2));
      final round = rounds.first;
      expect(round.semester, '2026-2027-2');
      expect(round.category, '选修课');
      expect(round.stage, '一选');
      expect(round.stageType, '必修课');
      expect(round.startText, '2026-12-29 07:00');
      expect(round.endText, '2027-01-04 11:00');
      expect(
        CourseSelectionService.coursesUri(round.entry!).toString(),
        'https://bkjw.njust.edu.cn/njlgdx/xk/getXkInfo'
        '?jx0502zbid=491&jx0502id=101&xklb=1',
      );
    });

    test('never reports an unknown page as empty', () {
      for (final html in [
        '<html><body>系统维护中</body></html>',
        _page(data: 'xkkcData.push(loadRound());'),
        _page(data: 'var t = [1]; xkkcData[0] = t;'),
        _page(data: _row('xkkcData', 0, ['2026-2027-2', '必修'])),
        _page(data: _round().replaceFirst('"491"', 'findId()')),
        _page(data: _round().replaceFirst('tmpKc[2]', 'tmpKc[20]')),
        _page().replaceAll('xkkcData', 'other'),
        _page().replaceAll('选课开始时间', '其他'),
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

  group('parseCourses', () {
    test('reads offered and selected classes', () {
      final courses = CourseSelectionService.parseCourses(
        _coursePage([
          _offered(0, 'A1'),
          _offered(1, 'S1'),
          _offered(2, 'A2', locked: 1),
          _selected(0, 'S1'),
          _selected(1, 'S2', locked: '1'),
        ]),
      );
      expect(courses.offered.map((c) => c.id), ['A1', 'A2']);
      expect(courses.offered.map((c) => c.canAct), [true, false]);
      expect(courses.selected.map((c) => c.canAct), [true, false]);
      expect(courses.selectedCredits, 6);

      final offered = courses.offered.first;
      expect(offered.name, '数字图像处理');
      expect(offered.teacher, '教师甲');
      expect(offered.remaining, '96');
      expect(offered.remark, '备注：无');
      expect(
        offered.meetings,
        ['2-6周 星期一(04-05小节)', '2-6周 星期四(08-10小节)'],
      );
      final selected = courses.selected.first;
      expect(selected.name, '操作系统');
      expect(selected.teacher, '教师乙');
      expect(selected.place, 'Ⅳ-B101');
      expect(selected.stage, '一选');
      expect(selected.code, '06000009');
    });

    test('reads a long list quickly', () {
      final html = _coursePage([
        for (var i = 0; i < 400; i++) _offered(i, 'A$i'),
        for (var i = 0; i < 10; i++) _selected(i, 'S$i'),
      ]);
      final watch = Stopwatch()..start();
      expect(CourseSelectionService.parseCourses(html).offered, hasLength(400));
      expect(watch.elapsed, lessThan(const Duration(seconds: 3)));
    });

    test('reads a round without classes', () {
      final courses = CourseSelectionService.parseCourses(_coursePage([]));
      expect(courses.offered, isEmpty);
      expect(courses.selected, isEmpty);
    });

    test('never reports an unknown page as empty', () {
      for (final html in [
        _coursePage(['yxkcData.push(x);']),
        _coursePage([_offered(0, 'A1').replaceFirst('"A1"', 'id()')]),
        _coursePage([]).replaceAll('余量', '其他'),
        _coursePage([]).replaceAll('var yxkcData', 'var other'),
      ]) {
        expect(
          () => CourseSelectionService.parseCourses(html),
          throwsFormatException,
        );
      }
    });
  });

  test('conflicts need the same week, day and period', () {
    SelectionClass at(String weeks, String times) =>
        CourseSelectionService.parseCourses(
          _coursePage([_offered(0, 'A1', weeks: weeks, times: times)]),
        ).offered.single;
    final base = at('1-8', '星期三(04-05小节)');

    expect(base.conflictsWith(at('8-10', '星期三(05-06小节)')), isTrue);
    expect(base.conflictsWith(at('9-16', '星期三(04-05小节)')), isFalse);
    expect(base.conflictsWith(at('1-8', '星期四(04-05小节)')), isFalse);
    expect(base.conflictsWith(at('1-8', '星期三(06-07小节)')), isFalse);
    expect(
      base.conflictsWith(at('9<br />1-8', '星期一(01小节)<br />星期三(04-05小节)')),
      isTrue,
    );
    final unreadable = at('1-8', '另行通知');
    expect(base.conflictsWith(unreadable), isFalse);
    expect(unreadable.hasUnreadableTime, isTrue);
    expect(at('', '').hasUnreadableTime, isFalse);
  });

  group('parseReply', () {
    SelectionReply reply(String body) =>
        CourseSelectionService.parseReply(body, 'xkFlag');

    test('reads what JWC decided', () {
      final done = reply('{"xkFlag":true,"msgContent":"选课成功！"}');
      expect(done.isDone, isTrue);
      expect(done.message, '选课成功！');
      final refused = reply('{"xkFlag":false,"msgContent":"时间<b>冲突</b>"}');
      expect(refused.isDone, isFalse);
      expect(refused.message, '时间冲突');
      expect(reply('{"flag1":2,"msgContent":"未登录"}').isDone, isFalse);
      expect(reply('{"flag1":3,"xkFlag":true}').isDone, isFalse);
    });

    test('takes nothing else for an answer', () {
      for (final body in ['', '<html></html>', '[]', '{"msgContent":"好"}']) {
        expect(
          () => reply(body),
          throwsA(isA<SelectionOutcomeUnknown>()),
          reason: body,
        );
      }
    });
  });

  group('requests', () {
    late List<http.Request> requests;
    CourseSelectionService service(http.Response Function() answer) {
      requests = [];
      return CourseSelectionService(
        NjustSession(
          client: MockClient((request) async {
            requests.add(request);
            return answer();
          }),
        ),
      );
    }

    http.Response json(String body) => http.Response.bytes(
          utf8.encode(body),
          200,
          headers: {'content-type': 'text/html;charset=UTF-8'},
        );
    final item = CourseSelectionService.parseCourses(
      _coursePage([_offered(0, 'A1')]),
    ).offered.single;

    test('selecting sends the same fields as the page of JWC', () async {
      await service(() => json('{"xkFlag":true}')).select(_entry, item);
      final request = requests.single;
      expect(request.method, 'POST');
      expect(request.url.path, '/njlgdx/xk/processXk');
      expect(request.bodyFields, {
        'jx0502id': '101',
        'jx0404id': 'A1',
        'jx0502zbid': '491',
        'xf': '2.0',
        'kch': '06000001',
        'zxs': '32.0',
        'kcsx': '3',
        'szkcfl': '',
        'kkzcmx': ',2,3,4,5,6,',
        'kcsjmx': ',104,105,408,409,410,',
      });
    });

    test('dropping sends only the ids', () async {
      await service(() => json('{"txFlag":true}')).drop(_entry, item);
      expect(requests.single.url.path, '/njlgdx/xk/processTx');
      expect(requests.single.bodyFields, {
        'jx0502id': '101',
        'jx0404id': 'A1',
        'jx0502zbid': '491',
      });
    });

    test('a lost answer is unknown and nothing is sent again', () async {
      await expectLater(
        service(() => throw http.ClientException('reset')).select(_entry, item),
        throwsA(isA<SelectionOutcomeUnknown>()),
      );
      expect(requests, hasLength(1));
    });

    test('a sign-in page asks to sign in and nothing is sent again', () async {
      await expectLater(
        service(() => json('<form id="pwdFromId"></form>'))
            .select(_entry, item),
        throwsA(isA<IdsLoginException>()),
      );
      expect(requests, hasLength(1));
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
        data: _round(start: '2020-01-05 12:30', end: '2020-01-08 23:00'),
      );
      await open(tester);
      expect(find.text('必修课 · 一选'), findsOneWidget);
      expect(find.text('已结束'), findsOneWidget);
      expect(find.text('2020-01-05 12:30 至 2020-01-08 23:00'), findsOneWidget);
    });

    testWidgets('sends people to JWC when the page is not understood', (
      tester,
    ) async {
      body = _page(data: 'xkkcData.push(loadRound());');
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

  group('classes page', () {
    late List<http.Request> requests;
    late List<String> rows;

    /// Answers to requests that change something; null is a lost connection.
    late String? Function(http.Request request) answer;
    late bool listsFail;
    late bool listsHang;

    List<http.Request> posts() =>
        requests.where((request) => request.method == 'POST').toList();

    setUp(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('com.junjie.jjyylesson/system_integration'),
        (call) async => null,
      );
      requests = [];
      listsFail = false;
      listsHang = false;
      answer = (_) => null;
      rows = [
        _offered(0, 'A1'),
        _offered(1, 'A2', name: '计算机网络', code: '06000002', times: '星期三(04-05小节)', weeks: '1-8'),
        _selected(0, 'S1'),
      ];
    });

    http.Response page(String body) => http.Response.bytes(
          utf8.encode(body),
          200,
          headers: {'content-type': 'text/html;charset=UTF-8'},
        );

    Future<void> open(
      WidgetTester tester, {
      bool isDemo = false,
      Locale? locale,
    }) async {
      tester.view.physicalSize = const Size(360, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final session = NjustSession(
        client: MockClient((request) async {
          requests.add(request);
          if (request.method == 'POST') {
            final body = answer(request);
            if (body == null) throw http.ClientException('reset');
            return page(body);
          }
          if (request.url.path.endsWith('getXkInfo')) {
            if (listsHang) return Completer<http.Response>().future;
            if (listsFail) throw http.ClientException('reset');
            return page(_coursePage(rows));
          }
          return page(_page(data: _round()));
        }),
      );
      session.cookieJar.saveFromResponse(
        CourseSelectionService.roundsUri,
        const {},
        rawSetCookieHeaders: const ['JSESSIONID=x; Path=/'],
      );
      final controller =
          await AppController.create(loadAssets: false, session: session);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: isDemo
                ? CourseSelectionCoursesPage(
                    service: DemoCourseSelectionService(session),
                    round: SelectionRound(
                      semester: '',
                      category: '',
                      stage: '一选',
                      stageType: '专业选修课',
                      startText: '2026-12-29 07:00',
                      endText: '2027-01-04 11:00',
                    ),
                    entry: _entry,
                  )
                : const CourseSelectionPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (!isDemo) {
        await tester.tap(find.text('必修课 · 一选'));
        await tester.pumpAndSettle();
      }
    }

    Finder button(String id, String label) => find.descendant(
          of: find.byKey(ValueKey('selection_$id')),
          matching: find.text(label),
        );

    testWidgets('lists, searches and hides clashes', (tester) async {
      await open(tester, locale: const Locale('zh'));
      expect(find.text('可选 2'), findsOneWidget);
      expect(find.text('已选 1'), findsOneWidget);
      expect(find.text('余量 96'), findsNWidgets(2));
      expect(find.text('和「操作系统」时间冲突'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('selection_no_conflict')));
      await tester.pumpAndSettle();
      expect(find.text('计算机网络'), findsNothing);
      expect(find.text('数字图像处理'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('selection_search')),
        '网络',
      );
      await tester.pumpAndSettle();
      expect(find.text('没有符合条件的课程'), findsOneWidget);
      expect(posts(), isEmpty);
    });

    testWidgets('sends nothing without a confirmation', (tester) async {
      await open(tester, locale: const Locale('zh'));
      await tester.tap(button('A1', '选课'));
      await tester.pumpAndSettle();
      expect(find.text('选这门课？'), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(posts(), isEmpty);
    });

    testWidgets('selects once and reads the lists again', (tester) async {
      await open(tester, locale: const Locale('zh'));
      answer = (_) {
        rows = [_selected(0, 'S1'), _selected(1, 'A1', name: '数字图像处理')];
        return '{"xkFlag":true,"msgContent":"选课成功！"}';
      };
      await tester.tap(button('A1', '选课'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('selection_confirm_btn')));
      await tester.pumpAndSettle();
      expect(posts().single.bodyFields['jx0404id'], 'A1');
      expect(find.text('选课成功！'), findsOneWidget);
      expect(find.text('已选 2'), findsOneWidget);
    });

    testWidgets('drops once after a warning', (tester) async {
      await open(tester, locale: const Locale('zh'));
      answer = (_) {
        rows = [_offered(0, 'A1')];
        return '{"txFlag":true,"msgContent":""}';
      };
      await tester.tap(find.text('已选 1'));
      await tester.pumpAndSettle();
      await tester.tap(button('S1', '退选'));
      await tester.pumpAndSettle();
      expect(find.text('退选后名额可能被别人选走，不一定能再选上。'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('selection_confirm_btn')));
      await tester.pumpAndSettle();
      expect(posts().single.url.path, '/njlgdx/xk/processTx');
      expect(find.text('退选成功'), findsOneWidget);
      expect(find.text('已选 0'), findsOneWidget);
    });

    testWidgets('settles a lost answer by reading the lists', (tester) async {
      await open(tester, locale: const Locale('zh'));
      answer = (_) {
        rows = [_selected(0, 'S1'), _selected(1, 'A1')];
        return null;
      };
      await tester.tap(button('A1', '选课'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('selection_confirm_btn')));
      await tester.pumpAndSettle();
      expect(posts(), hasLength(1));
      expect(find.textContaining('这门课在已选课程里'), findsOneWidget);
    });

    testWidgets('waits longer than usual and says that JWC is busy', (
      tester,
    ) async {
      await open(tester, locale: const Locale('zh'));
      Navigator.of(tester.element(find.byType(CourseSelectionCoursesPage)))
          .pop();
      await tester.pumpAndSettle();

      listsHang = true;
      await tester.tap(find.text('必修课 · 一选'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 50));
      expect(find.text('选课期间学校服务器较慢，可能要等一分钟左右'), findsOneWidget);
      await tester.pump(const Duration(seconds: 15));
      await tester.pumpAndSettle();
      expect(find.text('学校服务器太忙，没有及时答复，请稍后重试'), findsOneWidget);
    });

    testWidgets('allows nothing more while the lists are out of date', (
      tester,
    ) async {
      await open(tester, locale: const Locale('zh'));
      listsFail = true;
      await tester.tap(button('A1', '选课'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('selection_confirm_btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('结果未知'), findsOneWidget);
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      expect(find.text('列表可能不是最新的，请刷新后再操作。'), findsOneWidget);
      await tester.tap(button('A1', '选课'));
      await tester.pumpAndSettle();
      expect(find.text('选这门课？'), findsNothing);
      expect(posts(), hasLength(1));
    });

    testWidgets('demo mode stays offline and fits in English', (tester) async {
      await open(tester, isDemo: true, locale: const Locale('en'));
      await tester.tap(button('11', 'Select'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('selection_confirm_btn')));
      await tester.pumpAndSettle();
      expect(find.text('选课成功（演示）'), findsOneWidget);
      expect(find.text('Selected 3'), findsOneWidget);
      expect(
        requests.where((r) => r.url.path.contains('/xk/')),
        isEmpty,
      );
    });
  });
}
