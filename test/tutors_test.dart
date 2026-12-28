import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/teaching_summary.dart';
import 'package:njust_schedule/models/tutor.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/services/school_site_client.dart';
import 'package:njust_schedule/services/tutor_service.dart';
import 'package:njust_schedule/views/teacher_course_query_page.dart';
import 'package:njust_schedule/views/tutor_detail_page.dart';
import 'package:njust_schedule/views/tutors_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _profile = '''
<h1 class="news_title">示例甲</h1>
<ul><li class="news"><span class="title">工作单位：</span><span class="txt">示例楼</span></li>
<li class="news"><span class="title"> 导师类型/类别： </span>校内&nbsp;博导</li>
<li class="news"><span class="title">邮编：</span><span class="txt"></span></li></ul>
<div class="post"><div class="tt"><h3 class="tit"><span class="title">教育经历</span></h3></div>
<div class="con"><p>某大学 博士</p></div></div>
<div class="post"><div class="tt"><h3 class="tit"><span class="title">发表论文</span></h3></div>
<div class="con"></div></div>''';

class _Site {
  final queries = <Map<String, String>>[];

  /// How many answers carry the fields of another request.
  int mixedUp = 0;

  static Map<String, Object> _tutor(String name, String guidance, int site) => {
        'columnId': 1,
        'siteId': site,
        'title': name,
        'cnUrl': 'http://teacher.njust.edu.cn/a/$name/list.htm',
        'career': name == '示例丙' ? '研究员（自然科学）' : '教授',
        'department': '示例学院$site',
        'headerPic': '/_res/articleType/none.jpg',
        'exField5': '示例学科',
        'exField6': guidance,
        'exField7': '校内',
      };

  late final client = MockClient((request) async {
    if (request.method == 'GET') {
      return http.Response.bytes(utf8.encode(_profile), 200);
    }
    final fields = request.bodyFields;
    queries.add(fields);
    Object body;
    if (fields['articleType'] == '0') {
      body = {
        'total': 2,
        'data': [
          {'collegeId': 4, 'fullDepartName': '示例学院4', 'count': 9},
          {'collegeId': 6, 'fullDepartName': '示例学院6', 'count': 3},
        ],
      };
    } else if (mixedUp > 0) {
      mixedUp--;
      body = {
        'total': 3,
        'data': [
          {'title': '示例甲', 'visitCount': 7},
        ],
      };
    } else {
      body = {
        'total': 3,
        'data': [
          _tutor('示例甲', '博导、硕导', 4),
          _tutor('示例乙', '硕士生导师', 4),
          _tutor('示例丙', '博士生导师', 6),
        ],
      };
    }
    return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
  });
}

CourseBlockData _block(
  String name, {
  int weekday = 1,
  int start = 1,
  int end = 3,
  String weeks = '1-16',
  String teacher = '示例甲',
}) =>
    CourseBlockData(
      id: name,
      name: name,
      teacher: teacher,
      weekday: weekday,
      startSection: start,
      endSection: end,
      weekSpec: WeekSpec.parse(weeks),
    );

void main() {
  late _Site site;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    site = _Site();
  });

  Future<void> open(WidgetTester tester, {double width = 400}) async {
    await tester.binding.setSurfaceSize(Size(width, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = await AppController.create(loadAssets: false);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: MaterialApp(
          home: TutorsPage(
            createService: () => TutorService(client: site.client),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<dynamic> lastConditions() =>
      jsonDecode(site.queries.last['conditions']!) as List<dynamic>;

  testWidgets('lists supervisors without signing in', (tester) async {
    await open(tester, width: 320);
    expect(find.text('共 3 人'), findsOneWidget);
    expect(find.text('示例乙'), findsOneWidget);
    expect(find.text('博导'), findsNWidgets(2));
    expect(find.text('硕导'), findsNWidgets(2));
    expect(site.queries.last['returnInfos'], isNot(contains('exField1')));
    expect(site.queries.last['returnInfos'], isNot(contains('phone')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('searches every college and filters', (tester) async {
    await open(tester);
    await tester.enterText(find.byKey(const ValueKey('tutor_search')), '激光%');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(site.queries.last['conditions'], contains('%激光%'));
    expect(site.queries.last['conditions'], isNot(contains('激光%%')));
    expect(site.queries.last['conditions'], contains('exAttribute1'));
    await tester.tap(find.text('学院'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('示例学院6').last);
    await tester.pumpAndSettle();
    expect(
      lastConditions(),
      contains(equals({'field': 'ownDepartment', 'value': '6', 'judge': '='})),
    );
  });

  testWidgets('an answer to somebody else is asked for again', (tester) async {
    site.mixedUp = 2;
    await open(tester);
    expect(find.text('博导'), findsNWidgets(2));
  });

  test('what belongs to somebody else is never shown', () async {
    site.mixedUp = 100;
    final service = TutorService(client: site.client);
    const everyone =
        (kind: TutorKind.everyone, collegeId: '', career: '', search: '');
    await expectLater(
      service.load(everyone),
      throwsA(isA<SchoolSiteException>()),
    );
    await expectLater(
      service.loadStats(renew: true),
      throwsA(isA<SchoolSiteException>()),
    );
    site.mixedUp = 0;
    expect((await service.loadStats(renew: true)).total, 3);
  });

  testWidgets('shows the page of a teacher and leads to the courses', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('示例甲'));
    await tester.pumpAndSettle();
    expect(find.byType(TutorDetailPage), findsOneWidget);
    expect(find.text('示例楼'), findsOneWidget);
    expect(find.text('导师类型/类别'), findsOneWidget);
    expect(find.text('校内 博导'), findsOneWidget);
    expect(find.text('邮编'), findsNothing);
    expect(find.text('教育经历'), findsOneWidget);
    expect(find.text('发表论文'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('tutor_courses')));
    await tester.pumpAndSettle();
    expect(find.byType(TeacherCourseQueryPage), findsOneWidget);
    expect(find.widgetWithText(TextField, '示例甲'), findsOneWidget);
  });

  testWidgets('counts by college and leads back to one', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('tutor_stats')));
    await tester.pumpAndSettle();
    expect(find.text('2 人 · 博导 1'), findsOneWidget);
    expect(find.text('研究员'), findsOneWidget);
    await tester.tap(find.text('示例学院6'));
    await tester.pumpAndSettle();
    expect(find.text('共 3 人'), findsOneWidget);
    expect(site.queries.last['conditions'], contains('ownDepartment'));
  });

  test('pages of other sites are not opened', () {
    final tutor = Tutor.fromJson({
      'title': '甲',
      'cnUrl': 'https://example.com/x',
      'headerPic': '/a.jpg',
    })!;
    expect(tutor.page, isNull);
    expect('${tutor.photo}', 'https://teacher.njust.edu.cn/a.jpg');
    expect(Tutor.fromJson({'title': ' '}), isNull);
  });

  test('adds up lessons, counting shared ones once', () {
    final summary = TeachingSummary.of([
      _block('甲课'),
      _block('甲课'),
      _block('乙课', weekday: 3, start: 4, end: 5, weeks: '1-8'),
      _block('乙课', weekday: 3, start: 4, end: 5, weeks: '9-16'),
    ]);
    expect(summary.courses, [
      (name: '甲课', sections: 48),
      (name: '乙课', sections: 32),
    ]);
    expect(summary.sections, 80);
    expect(summary.teachers, 1);
    expect(summary.busiestWeekday, 1);
    expect(
      TeachingSummary.of([_block('甲课', end: 2), _block('甲课')]).sections,
      80,
    );
    expect(TeachingSummary.of([_block('甲课', weeks: '')]).busiestWeekday, null);
  });
}
