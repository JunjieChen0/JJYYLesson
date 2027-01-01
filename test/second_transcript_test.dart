import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/second_transcript.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/pan_download_service.dart';
import 'package:njust_schedule/services/second_transcript_service.dart';
import 'package:njust_schedule/widgets/second_transcript_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Laid out like the school's page, with made-up contents.
String _transcriptHtml({String credits = '6.5', String rating = '良好'}) => '''
<html><body><form id="addOrUpdfrom">
<input type="hidden" id="randID"><input type="hidden" id="uuid" value="pdf-id">
<table class="font12">
<tr><th>姓名</th><td colspan="3">测试学生</td><th>性别</th><td>某</td></tr>
<tr><th>学号</th><td colspan="3">student1</td><th>出生日期</th><td>2000-01-01</td></tr>
<tr><th colspan="3">素质发展总学分</th><td> $credits </td>
<th>素质发展评价</th><td>$rating</td></tr></table>
<table><tr class="bg_til"><th><span>第一部分：素质发展表现</span></th></tr></table>
<table><tr class="table_tbody"><td><p>序号</p></td><td><p>竞赛名称</p></td>
<td><p>作品名称（团队名称）</p></td><td><p>赛事类型/级别</p></td>
<td><p>等级/名次</p></td><td><p>时间</p></td></tr>
<tr><td><p>1</p></td><td><p>数学竞赛</p></td><td><p></p></td>
<td><p>学科竞赛/省级</p></td><td><p>一等奖</p></td><td><p>2025-11</p></td></tr>
<tr><td><p>2</p></td><td><p>歌手大赛</p></td><td><p>某作品</p></td>
<td><p>文化艺术/校级</p></td><td><p>参与奖</p></td><td><p>2025-05</p></td></tr></table>
<table><tr class="table_tbody"><th rowspan="4"><p>劳动实践</p></th><th><p>序号</p></th>
<th><p>岗位名称</p></th><th><p>基地名称</p></th><th><p>时间</p></th></tr>
<tr><td>1</td><td>图书整理</td><td>图书馆</td><td>2025-04</td></tr></table>
<table><tr class="table_tbody"><th><p>序号</p></th><th><p>课程名称</p></th>
<th><p>选修项目数</p></th><th><p>累计选修学时</p></th><th><p>平均成绩</p></th></tr>
<tr><td>1</td><td>开放实验</td><td>2</td><td>8</td><td>90</td></tr></table>
<table><tr class="table_tbody"><th><p>序号</p></th><th><p>类型</p></th>
<th><p>课题名称</p></th><th><p>级别（获奖）</p></th><th><p>成绩</p></th><th><p>时间</p></th></tr>
<tr><td><p>1</p></td><td><p>科研训练</p></td><td><p>某课题</p></td>
<td><p>校级</p></td><td><p></p></td><td><p></p></td></tr>
<tr><td><p>2</p></td><td><p>毕业设计（论文）</p></td><td><p></p></td>
<td><p></p></td><td><p></p></td><td><p></p></td></tr></table>
</form><script>function downpdf(){ f.action = "/dekt2.0/szfzcjd/downPdf?xh=student1"; }</script>
${'<!-- filler -->' * 40}</body></html>''';

String _activitiesHtml(List<(String, String, String, String)> items) => '''
<html><body><div class="jx-w-box">累计获得总折合学时:<em class="sl_em">104</em>学时，
总学分:<em class="sl_em">6.5</em>分</div>
<form id="ff"><table class="bot_line"><tr><th>序号</th><th>活动/竞赛/成果</th>
<th>活动/竞赛/成果类型、等级</th><th>作品名称/团队名称</th><th>个人排名</th>
<th>折合学时</th><th>说明</th><th>填报人</th><th>填报时间</th><th>年度</th><th>操作</th></tr>
${[
      for (final (name, kind, hours, year) in items)
        '<tr><td>1</td><td>$name</td><td>$kind</td><td></td><td></td>'
            '<td>$hours</td><td></td><td>测试学生 student1</td>'
            '<td>2025-12-01</td><td>$year</td><td><a>详情</a></td></tr>',
    ].join()}</table></form>${'<!-- filler -->' * 80}</body></html>''';

const _expired = '<script>alert("页面过期，请重新登录");'
    'window.top.location.href="http://szfz.njust.edu.cn:80/dekt2.0/logout";</script>';

class _Site {
  bool casSignedIn = true;
  bool sessionOpen = false;
  String transcript = _transcriptHtml();
  String? activities = _activitiesHtml([
    ('数学竞赛', '学科竞赛、一等奖', '80', '2025'),
    ('整理图书', '劳动实践', '24', '2024'),
  ]);
  int status = 200;

  /// The school's gateway sends everything to its own error page.
  bool isDown = false;
  final requests = <http.Request>[];

  late final http.Client client = MockClient((request) async {
    requests.add(request);
    final url = request.url;
    http.Response html(String body, [int status = 200]) => http.Response(
          body,
          status,
          headers: {'content-type': 'text/html;charset=utf-8'},
        );
    if (url.host == 'error.njust.edu.cn') return html('<title>出错啦</title>');
    if (isDown && url.host == 'szfz.njust.edu.cn') {
      return http.Response('', 302, headers: {
        'location': 'https://error.njust.edu.cn/errorpage/errorTips502.html',
      });
    }
    if (url.host == 'ids.njust.edu.cn') {
      if (!casSignedIn) return html('<form id="pwdFromId">');
      return http.Response('', 302, headers: {
        'location': '${url.queryParameters['service']}?ticket=ST-secret',
      });
    }
    expect(url.scheme, 'https', reason: 'tickets never travel unencrypted');
    if (url.path.endsWith('/welcomenlg')) {
      if (url.queryParameters.containsKey('ticket')) {
        sessionOpen = true;
        return html('<frameset></frameset>');
      }
      // The site itself asks CAS to come back without encryption.
      return http.Response('', 302, headers: {
        'location': 'https://ids.njust.edu.cn:443/authserver/login'
            '?service=http%3A%2F%2Fszfz.njust.edu.cn%2Fdekt2.0%2Fwelcomenlg',
      });
    }
    if (!sessionOpen) return html(_expired);
    if (status != 200) return html('error', status);
    if (url.path.endsWith('/querySzfzcjd_xs')) return html(transcript);
    final list = activities;
    return list == null ? html('error', 500) : html(list);
  });
}

class _FakeDownloads extends PanDownloadService {
  http.Request? request;

  @override
  Future<SavedPanFile> download({
    required Future<http.Request> Function() createRequest,
    required String fileName,
    required void Function(int received, int? total) onProgress,
  }) async {
    request = await createRequest();
    return SavedPanFile(
      uri: 'content://1',
      mimeType: 'application/pdf',
      location: '下载/JJYY课表/$fileName',
    );
  }
}

void main() {
  late _Site site;
  late NjustSession session;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    site = _Site();
    session = NjustSession(client: site.client);
  });

  group('reading', () {
    test('signs in when needed and reads every section', () async {
      final transcript = await SecondTranscriptService(session).load();
      expect(transcript.credits, 6.5);
      expect(transcript.rating, '良好');
      expect(transcript.contests.map((e) => e.name), ['数学竞赛', '歌手大赛']);
      expect(transcript.contests.last.work, '某作品');
      expect(transcript.contests.first.result, '一等奖');
      expect(transcript.labour.single.kind, '图书馆');
      expect(transcript.experiments.single.average, '90');
      // The second row only names a type.
      expect(transcript.projects.single.name, '某课题');
      expect(transcript.activities!.totalHours, '104');
      expect(transcript.activities!.items.last.hours, '24');

      final list = site.requests.last;
      expect(list.method, 'POST');
      expect(list.bodyFields['pageSize'], '500');
      final log = session.log.exportText();
      expect(log, isNot(contains('ST-secret')));
      expect(log, isNot(contains('测试学生')));
    });

    test('an open session is used without another sign-in', () async {
      site.sessionOpen = true;
      await SecondTranscriptService(session).load();
      expect(site.requests, hasLength(2));
    });

    test('asks for a campus sign-in when CAS has expired', () async {
      site.casSignedIn = false;
      await expectLater(
        SecondTranscriptService(session).load(),
        throwsA(isA<IdsLoginException>()),
      );
    });

    test('a failing activity list leaves the transcript', () async {
      site.activities = null;
      final transcript = await SecondTranscriptService(session).load();
      expect(transcript.activities, isNull);
      expect(transcript.contests, isNotEmpty);
    });

    test('a changed page and an outage are reported', () async {
      site.transcript = '<html>${'x' * 2000}</html>';
      final service = SecondTranscriptService(session);
      await expectLater(
        service.load(),
        throwsA(isA<SecondTranscriptException>()),
      );
      site.status = 502;
      await expectLater(
        service.load(),
        throwsA(
          isA<SecondTranscriptException>()
              .having((e) => e.message, 'message', contains('502')),
        ),
      );
    });

    test('the error page of the school is no expired sign-in', () async {
      site.isDown = true;
      await expectLater(
        SecondTranscriptService(session).load(),
        throwsA(
          isA<SecondTranscriptException>()
              .having((e) => e.message, 'message', contains('502')),
        ),
      );
      expect(site.requests, hasLength(2), reason: 'no sign-in is attempted');
    });

    test('a new student has no credits and no rows yet', () {
      final empty = SecondTranscriptService.parseTranscript(
        _transcriptHtml(credits: '', rating: ''),
      );
      expect(empty.credits, 0);
      expect(empty.nextLevel, TranscriptLevel.pass);
      expect(
        SecondTranscriptService.parseActivities(_activitiesHtml([])).items,
        isEmpty,
      );
    });
  });

  test('the next level follows the thresholds', () {
    TranscriptLevel? next(double credits) =>
        SecondTranscript(credits: credits, rating: '').nextLevel;
    expect(next(3.9), TranscriptLevel.pass);
    expect(next(4), TranscriptLevel.good);
    expect(next(6.5), TranscriptLevel.excellent);
    expect(next(8), isNull);
  });

  group('tab', () {
    Future<void> open(
      WidgetTester tester, {
      bool signedIn = true,
      PanDownloadService? downloads,
      Size size = const Size(400, 1400),
      double textScale = 1,
    }) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = size;
      addTearDown(tester.view.reset);
      final controller =
          await AppController.create(loadAssets: false, session: session);
      addTearDown(controller.dispose);
      if (signedIn) {
        session.cookieJar.saveFromResponse(
          Uri.parse('https://ids.njust.edu.cn/authserver/login'),
          {'set-cookie': 'OTHER=x; Path=/authserver'},
        );
      }
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: Scaffold(body: SecondTranscriptView(downloads: downloads)),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the credits and the way to the next level', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('6.5'), findsOneWidget);
      expect(find.text('良好'), findsOneWidget);
      expect(find.text('再得 1.5 学分可达到优秀 · 累计 104 学时'), findsOneWidget);
      // Personal details of the page stay out.
      expect(find.textContaining('测试学生'), findsNothing);
      expect(find.textContaining('student1'), findsNothing);
      expect(find.textContaining('2000-01-01'), findsNothing);
    });

    testWidgets('filters the activities by year', (tester) async {
      await open(tester);
      expect(find.text('整理图书'), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, '2025'));
      await tester.pumpAndSettle();
      expect(find.text('整理图书'), findsNothing);
      expect(find.text('80 学时'), findsOneWidget);
    });

    testWidgets('asks to sign in without a campus session', (tester) async {
      await open(tester, signedIn: false);
      expect(find.text('登录统一认证后即可查看第二成绩单'), findsOneWidget);
      expect(site.requests, isEmpty);
    });

    testWidgets('shows an outage and loads again', (tester) async {
      site.status = 502;
      await open(tester);
      expect(find.text('第二成绩单系统暂时无法访问（502）'), findsOneWidget);
      site.status = 200;
      await tester.tap(find.text('重试'));
      await tester.pumpAndSettle();
      expect(find.text('6.5'), findsOneWidget);
    });

    testWidgets('downloads the PDF with the page’s own identifiers', (
      tester,
    ) async {
      final downloads = _FakeDownloads();
      await open(tester, downloads: downloads);
      await tester.tap(find.byKey(const ValueKey('transcript_download')));
      await tester.pumpAndSettle();
      final request = downloads.request!;
      expect(request.method, 'POST');
      expect(
        '${request.url}',
        'https://szfz.njust.edu.cn/dekt2.0/szfzcjd/downPdf?xh=student1',
      );
      expect(request.bodyFields['uuid'], 'pdf-id');
      expect(find.textContaining('下载/JJYY课表/第二成绩单.pdf'), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets('fits a small screen with large text', (tester) async {
      await open(tester, size: const Size(320, 568), textScale: 1.5);
      await tester.drag(find.byType(ListView), const Offset(0, -900));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
