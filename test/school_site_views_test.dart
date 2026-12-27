import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/agenda_models.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/pan_download_service.dart';
import 'package:njust_schedule/views/agenda_page.dart';
import 'package:njust_schedule/views/innovation_page.dart';
import 'package:njust_schedule/views/lab_action_pages.dart';
import 'package:njust_schedule/views/lab_page.dart';
import 'package:njust_schedule/views/school_site_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'fake_web_view.dart';
import 'school_site_fake_server.dart';
import 'school_site_pages_html.dart';

const _tasks = '/student/xkkebiao.aspx';
const _topics = '/XuanTi/StudentChoose';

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
      location: '下载/$fileName',
    );
  }
}

void main() {
  late FakeSchoolSites server;
  late FakeWebView view;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestWidgetsFlutterBinding.ensureInitialized();
    WebViewPlatform.instance = view = FakeWebView();
    server = FakeSchoolSites();
    server.pages.addAll({
      _tasks: (r) => labTasksHtml(r.method == 'POST' ? r.bodyFields : {}),
      '/student/cjlook.aspx': (r) =>
          labGradesHtml(r.method == 'POST' ? r.bodyFields : {}),
      '/gzc_index/List_kfyy2.aspx': (r) =>
          labRoomsHtml(r.method == 'POST' ? r.bodyFields : {}),
      '/System/Home/Index': (_) => innovationHomeHtml,
      for (final MapEntry(:key, :value) in innovationListsHtml.entries)
        key: (_) => value,
      _topics: (r) => innovationTopicsHtml(r.url.queryParameters),
      '/CXCY/NJUST/DownloadData': (_) => innovationMaterialsHtml,
      '/CXCY/NJUST/DownloadData/Detail/d1': (_) => innovationMaterialHtml,
    });
  });

  Future<AppController> open(
    WidgetTester tester,
    Widget page, {
    bool signedIn = true,
    double textScale = 1,
    Size size = const Size(400, 2400),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final session = NjustSession(client: server.client);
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
          home: MediaQuery.withClampedTextScaling(
            minScaleFactor: textScale,
            maxScaleFactor: textScale,
            child: page,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return controller;
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  group('lab courses', () {
    testWidgets('shows the schedule and switches the course', (tester) async {
      await open(tester, const LabPage());
      expect(find.text('示例实验一'), findsOneWidget);
      expect(find.text('2026-12-30 14:00-16:00 第18周星期三7-8节'), findsOneWidget);
      expect(find.text('机房1001 · 王老师 · 2 学时'), findsWidgets);
      expect(find.text('预习截止 2026-12-29 · 报告截止 2027-01-06'), findsOneWidget);
      await tap(tester, '示例课程乙');
      expect(find.text('乙课实验'), findsOneWidget);
      expect(find.text('示例实验一'), findsNothing);
      expect(server.requestsTo(_tasks), hasLength(2));
    });

    testWidgets('keeps the deadlines of the current term', (tester) async {
      final controller = await open(tester, const LabPage());
      List<String> deadlines() => [
            for (final lab in controller.agendaViewModel.labs)
              '${lab.course} ${lab.name} ${agendaDayKey(lab.due)}',
          ];
      expect(deadlines(), [
        '示例课程甲 示例实验一 2026-12-29',
        '示例课程甲 示例实验一 2027-01-06',
      ]);
      final kept = deadlines();
      await tap(tester, '2026-2027-1夏秋学期');
      await tap(tester, '2025-2026春季学期');
      expect(deadlines(), kept);
    });

    testWidgets('the agenda asks for all courses', (tester) async {
      final controller = await open(tester, const AgendaPage());
      await tester.tap(find.byKey(const ValueKey('agenda_load_labs')));
      await tester.pumpAndSettle();
      expect(server.requestsTo(_tasks), hasLength(2));
      expect(
        {for (final lab in controller.agendaViewModel.labs) lab.course},
        contains('示例课程甲'),
      );
      expect(find.textContaining('个实验截止日期'), findsOneWidget);

      server.pages[_tasks] = (_) => 'broken';
      final kept = controller.agendaViewModel.labs.length;
      await tester.tap(find.byKey(const ValueKey('agenda_load_labs')));
      await tester.pumpAndSettle();
      expect(find.textContaining('页面格式有变化'), findsOneWidget);
      expect(controller.agendaViewModel.labs, hasLength(kept));
    });

    testWidgets('switches the term', (tester) async {
      await open(tester, const LabPage());
      await tap(tester, '2026-2027-1夏秋学期');
      await tap(tester, '2025-2026春季学期');
      expect(find.text('这个学期没有实验课'), findsOneWidget);
      expect(find.text('2025-2026春季学期'), findsOneWidget);
    });

    testWidgets('a failed switch keeps the old choice', (tester) async {
      await open(tester, const LabPage());
      server.pages[_tasks] = (_) => 'broken';
      await tap(tester, '示例课程乙');
      expect(find.text('示例实验一'), findsOneWidget);
      expect(find.textContaining('页面格式有变化'), findsOneWidget);
      final chip = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, '示例课程甲'),
      );
      expect(chip.selected, isTrue);
      expect(chip.onSelected, isNotNull);
    });

    testWidgets('a refresh that arrives late does not switch back', (
      tester,
    ) async {
      await open(tester, const LabPage(), size: const Size(400, 1000));
      final late = Completer<void>();
      server.hold = (request) async {
        if (request.url.path == _tasks && request.method == 'GET') {
          await late.future;
        }
      };
      Future<void> wait() async {
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await tester.fling(find.text('示例实验一'), const Offset(0, 400), 1000);
      await wait();
      expect(server.requestsTo(_tasks), hasLength(2));
      // The refresh indicator covers the middle of the button.
      await tester.tapAt(
        tester.getTopLeft(find.text('示例课程乙')) + const Offset(4, 4),
      );
      await wait();
      expect(find.text('乙课实验'), findsOneWidget);
      late.complete();
      await tester.pumpAndSettle();
      await tester.fling(find.text('乙课实验'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(find.text('乙课实验'), findsOneWidget);
    });

    testWidgets('handing in happens on the school page', (tester) async {
      server.pages['/student/lbyx.aspx'] = (_) => labPreviewHtml;
      await open(tester, const LabPage());
      await tap(tester, '预习报告');
      await tester.tap(find.text('去网页提交'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SchoolSitePage), findsOneWidget);
      expect('${view.loaded.single}',
          'https://syjx.njust.edu.cn/student/lbyx.aspx?id=1&sid=S1');
      expect(view.cookies.single.value, 'lab1');
      expect(server.signIns, 1);

      final before = server.requestsTo(_tasks).length;
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(LabReportPage), findsOneWidget);
      expect(server.requestsTo(_tasks).length, greaterThan(before));
    });

    testWidgets('other parts load when first shown and are kept', (
      tester,
    ) async {
      await open(tester, const LabPage());
      expect(server.requestsTo('/student/cjlook.aspx'), isEmpty);
      await tap(tester, '成绩');
      expect(find.text('92'), findsOneWidget);
      expect(find.text('未打成绩'), findsOneWidget);
      await tap(tester, '开放预约');
      expect(find.text('房间1-1'), findsOneWidget);
      expect(find.text('房间2-1'), findsOneWidget);
      expect(find.text('去预约'), findsNWidgets(2));
      await tap(tester, '成绩');
      expect(server.requestsTo('/student/cjlook.aspx'), hasLength(1));
    });

    testWidgets('actions stand in one row', (tester) async {
      await open(tester, const LabPage(), size: const Size(360, 1600));
      final tops = {
        for (final label in ['预习报告', '交流互动', '实验评价'])
          tester.getTopLeft(find.widgetWithText(FilledButton, label)).dy,
      };
      expect(tops, hasLength(1));
    });

    testWidgets('asks to sign in', (tester) async {
      await open(tester, const LabPage(), signedIn: false);
      expect(find.text('登录统一认证后即可打开'), findsOneWidget);
      expect(server.requests, isEmpty);
    });
  });

  group('innovation projects', () {
    testWidgets('shows how far a project is', (tester) async {
      await open(tester, const InnovationPage());
      expect(find.text('省级选题'), findsOneWidget);
      expect(find.text('示例项目'), findsOneWidget);
      expect(find.text('学校发布项目'), findsOneWidget);
      expect(find.text('已交 1 / 3'), findsOneWidget);
      expect(find.text('等待提交结题报告 · 总分 88.5'), findsOneWidget);
      expect(find.text('中期检查'), findsNothing);
    });

    testWidgets('continuing opens the page for that step', (tester) async {
      await open(tester, const InnovationPage());
      await tester.tap(find.text('去办理').last);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(view.loaded.single.path, '/JieTi/Declare/AddZongJie');
      expect(view.cookies.single.value, 'bqw1');
    });

    testWidgets('topics are searched, filtered and go on', (tester) async {
      await open(tester, const InnovationPage());
      await tap(tester, '选题库');
      expect(find.text('选题b1-1'), findsOneWidget);
      expect(find.text('选题b1-2'), findsOneWidget);
      expect(find.text('共 2 个选题'), findsOneWidget);

      await tap(tester, '级别');
      expect(find.text('全部'), findsOneWidget);
      await tap(tester, '省级');
      expect(
        server.requestsTo(_topics).last.url.queryParameters['ApplyItemLevel'],
        '省级',
      );

      await tester.enterText(find.byType(TextField), '没有');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('没有符合条件的选题'), findsOneWidget);
    });

    testWidgets('a filter that failed is not used later', (tester) async {
      await open(tester, const InnovationPage());
      await tap(tester, '选题库');
      final page = server.pages[_topics]!;
      server.pages[_topics] = (_) => 'broken';
      await tap(tester, '级别');
      await tap(tester, '省级');
      expect(find.text('选题b1-1'), findsOneWidget);
      server.pages[_topics] = page;
      await tester.enterText(find.byType(TextField), '选题');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      final query = server.requestsTo(_topics).last.url.queryParameters;
      expect(query['XuanTiName'], '选题');
      expect(query['ApplyItemLevel'] ?? '', isEmpty);
    });

    testWidgets('a filter counts even when a search overtakes it', (
      tester,
    ) async {
      await open(tester, const InnovationPage());
      await tap(tester, '选题库');
      final late = Completer<void>();
      server.hold = (request) async {
        final query = request.url.queryParameters;
        if (query['XuanTiName'] == '' && query['ApplyItemLevel'] == '省级') {
          await late.future;
        }
      };
      await tap(tester, '级别');
      await tester.tap(find.text('省级').last);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.enterText(find.byType(TextField), '选题');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump(const Duration(milliseconds: 500));
      late.complete();
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '题');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(
        server.requestsTo(_topics).last.url.queryParameters['ApplyItemLevel'],
        '省级',
      );
    });

    testWidgets('a filter stays while a search with it is on its way', (
      tester,
    ) async {
      await open(tester, const InnovationPage());
      await tap(tester, '选题库');
      final filtered = Completer<void>();
      final searched = Completer<void>();
      server.hold = (request) async {
        final query = request.url.queryParameters;
        if (query['XuanTiName'] == '选题') return searched.future;
        if (query['ApplyItemLevel'] == '省级') return filtered.future;
      };
      Future<void> search(String text) async {
        await tester.enterText(find.byType(TextField), text);
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pump(const Duration(milliseconds: 500));
      }

      await tap(tester, '级别');
      await tester.tap(find.text('省级').last);
      await tester.pump(const Duration(milliseconds: 500));
      await search('选题');
      filtered.complete();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      await search('题');
      expect(
        server.requestsTo(_topics).last.url.queryParameters['ApplyItemLevel'],
        '省级',
      );
      searched.complete();
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('pulling down while a filter loads keeps the filter', (
      tester,
    ) async {
      await open(tester, const InnovationPage(), size: const Size(400, 1000));
      await tap(tester, '选题库');
      final filtered = Completer<void>();
      final refreshed = Completer<void>();
      var filteredRequests = 0;
      server.hold = (request) async {
        if (request.url.queryParameters['ApplyItemLevel'] != '省级') return;
        await (filteredRequests++ == 0 ? filtered : refreshed).future;
      };
      Future<void> wait() async {
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await tap(tester, '级别');
      await tester.tap(find.text('省级').last);
      await wait();
      await tester.fling(find.text('选题b1-1'), const Offset(0, 400), 1000);
      await wait();
      expect(filteredRequests, 2);
      filtered.complete();
      await wait();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      refreshed.complete();
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('files are saved to the phone', (tester) async {
      final downloads = _FakeDownloads();
      await open(tester, InnovationPage(downloads: downloads));
      await tester.tap(find.byTooltip('导出 PDF · 立项'));
      await tester.pumpAndSettle();
      expect(downloads.request!.url.path, '/Item/Declare/ExportWord');
      expect(find.textContaining('下载/立项-示例项目.pdf'), findsOneWidget);

      await tap(tester, '资料');
      await tap(tester, '示例指南.pdf');
      expect(
        downloads.request!.url.path,
        '/DownloadData4Index/DownloadFile4Attachment/f1',
      );
      expect(find.textContaining('下载/示例指南.pdf'), findsOneWidget);
    });

    testWidgets('another account starts over', (tester) async {
      final controller = await open(tester, const InnovationPage());
      final before = server.signIns;
      await controller.loginViewModel.importRawCookies('JSESSIONID=1');
      await tester.pumpAndSettle();
      expect(server.signIns, before + 1);
    });
  });

  for (final (name, page) in [
    ('lab', const LabPage()),
    ('innovation', const InnovationPage()),
  ]) {
    testWidgets('$name fits a small screen with large text', (tester) async {
      await open(tester, page, textScale: 1.6, size: const Size(320, 640));
      expect(tester.takeException(), isNull);
      for (final label in name == 'lab' ? ['成绩', '开放预约'] : ['选题库', '资料']) {
        await tap(tester, label);
        expect(tester.takeException(), isNull);
      }
    });
  }
}
