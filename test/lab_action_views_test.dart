import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/pan_download_service.dart';
import 'package:njust_schedule/services/pdf_preview_service.dart';
import 'package:njust_schedule/views/lab_page.dart';
import 'package:njust_schedule/views/pdf_preview_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'school_site_fake_server.dart';
import 'school_site_pages_html.dart';

final _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9'
  'awAAAABJRU5ErkJggg==',
);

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
      mimeType: 'application/zip',
      location: '下载/$fileName',
    );
  }
}

class _FakePreview extends PdfPreviewService {
  http.Request? request;
  bool isReadable = true;
  bool isClosed = false;

  @override
  Future<PdfFile> load({
    required Future<http.Request> Function() createRequest,
    required void Function(int received, int? total) onProgress,
  }) async {
    request = await createRequest();
    if (!isReadable) throw const PdfUnreadableException();
    return PdfFile(path: 'x', pages: List.filled(3, const Size(600, 800)));
  }

  @override
  Future<Uint8List> render(PdfFile file, int page, int width) async => _pixel;

  @override
  Future<void> close() async => isClosed = true;
}

void main() {
  late FakeSchoolSites server;
  late _FakeDownloads downloads;
  late _FakePreview preview;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestWidgetsFlutterBinding.ensureInitialized();
    downloads = _FakeDownloads();
    preview = _FakePreview();
    server = FakeSchoolSites();
    server.pages.addAll({
      '/student/xkkebiao.aspx': (r) =>
          labTasksHtml(r.method == 'POST' ? r.bodyFields : {}),
      '/student/lbyx.aspx': (_) => labPreviewHtml,
      '/student/btnhd.aspx': (_) => labMessagesHtml(),
      '/student/btnpj.aspx': (_) => labRatingHtml(),
    });
  });

  Future<AppController> open(
    WidgetTester tester,
    String button, {
    Size size = const Size(400, 1600),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final session = NjustSession(client: server.client);
    final controller =
        await AppController.create(loadAssets: false, session: session);
    addTearDown(controller.dispose);
    session.cookieJar.saveFromResponse(
      Uri.parse('https://ids.njust.edu.cn/authserver/login'),
      {'set-cookie': 'OTHER=x; Path=/authserver'},
    );
    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: MaterialApp(
          home: MediaQuery.withClampedTextScaling(
            minScaleFactor: textScale,
            maxScaleFactor: textScale,
            child: LabPage(downloads: downloads, createPreview: () => preview),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(button));
    await tester.pumpAndSettle();
    await tester.tap(find.text(button));
    await tester.pumpAndSettle();
    return controller;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('a preparation shows its files', (tester) async {
    await open(tester, '预习报告');
    expect(find.text('示例实验一'), findsOneWidget);
    expect(find.text('预习截止 2026-12-29'), findsOneWidget);
    expect(find.textContaining('先看', findRichText: true), findsWidgets);
    expect(find.text('还没有提交'), findsOneWidget);

    await tap(tester, find.text('示例代码.zip'));
    expect(downloads.request!.url.pathSegments.last, '示例代码.zip');
    expect(downloads.request!.headers['Cookie'], contains('lab1'));
    expect(find.textContaining('下载/示例代码.zip'), findsOneWidget);
  });

  testWidgets('a lab not arranged yet says so', (tester) async {
    server.pages['/student/lbyx.aspx'] = (_) => '';
    await open(tester, '预习报告');
    expect(find.textContaining('这里还没有内容'), findsOneWidget);
    expect(find.text('去网页提交'), findsNothing);
  });

  testWidgets('a changed page leads to the school website', (tester) async {
    server.pages['/student/lbyx.aspx'] = (_) => '<html>新版</html>';
    await open(tester, '预习报告');
    expect(find.textContaining('页面格式有变化'), findsOneWidget);
    expect(find.text('打开学校网页'), findsOneWidget);
  });

  testWidgets('a PDF opens inside the app', (tester) async {
    await open(tester, '预习报告', size: const Size(400, 900));
    await tap(tester, find.text('示例指南(第一版).pdf'));
    expect(find.byType(PdfPagesView), findsOneWidget);
    expect(preview.request!.url.pathSegments.last, '示例指南(第一版).pdf');
    expect(find.text('第 1 / 3 页'), findsOneWidget);
    await tester.drag(find.byType(PdfPagesView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('第 2 / 3 页'), findsOneWidget);

    await tester.tap(find.byTooltip('下载'));
    await tester.pumpAndSettle();
    expect(downloads.request!.url.pathSegments.last, '示例指南(第一版).pdf');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(preview.isClosed, isTrue);
  });

  testWidgets('a PDF that cannot be shown can be downloaded', (tester) async {
    preview.isReadable = false;
    await open(tester, '预习报告');
    await tap(tester, find.text('示例指南(第一版).pdf'));
    expect(find.textContaining('无法在应用内预览'), findsOneWidget);
    expect(find.byTooltip('下载'), findsOneWidget);
  });

  testWidgets('zoomed in, the pages still scroll to both ends', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(400, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: PdfPagesView(
            pages: List.filled(3, const Size(600, 800)),
            render: (_, _) async => _pixel,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    double scale() => tester
        .widget<InteractiveViewer>(find.byType(InteractiveViewer))
        .transformationController!
        .value
        .getMaxScaleOnAxis();
    ScrollPosition list() =>
        tester.state<ScrollableState>(find.byType(Scrollable)).position;

    // Two fingers apart, starting upright, as the list also wants that.
    final one = await tester.startGesture(const Offset(200, 380));
    final two = await tester.startGesture(const Offset(200, 420), pointer: 7);
    for (var i = 0; i < 10; i++) {
      await one.moveBy(const Offset(0, -10));
      await two.moveBy(const Offset(0, 10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await one.up();
    await two.up();
    await tester.pumpAndSettle();
    expect(scale(), greaterThan(1.5));
    expect(list().pixels, 0);

    for (var i = 0; i < 12; i++) {
      await tester.timedDragFrom(
        const Offset(200, 700),
        const Offset(0, -600),
        const Duration(milliseconds: 300),
      );
      await tester.pumpAndSettle();
    }
    expect(list().pixels, list().maxScrollExtent);
    for (var i = 0; i < 12; i++) {
      await tester.timedDragFrom(
        const Offset(200, 100),
        const Offset(0, 600),
        const Duration(milliseconds: 300),
      );
      await tester.pumpAndSettle();
    }
    expect(list().pixels, 0);

    await tester.tapAt(const Offset(200, 300));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(const Offset(200, 300));
    await tester.pumpAndSettle();
    expect(scale(), closeTo(1, 0.01));
  });

  testWidgets('pages that scrolled past are not drawn', (tester) async {
    final drawn = <int>[];
    final first = Completer<Uint8List>();
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: PdfPagesView(
            pages: List.filled(80, const Size(600, 800)),
            render: (page, _) {
              drawn.add(page);
              return page == 0 ? first.future : Future.value(_pixel);
            },
          ),
        ),
      ),
    );
    for (var i = 0; i < 40; i++) {
      await tester.drag(find.byType(PdfPagesView), const Offset(0, -500));
      await tester.pump();
    }
    expect(drawn, [0]);
    first.complete(_pixel);
    await tester.pumpAndSettle();
    expect(drawn.length, lessThan(6));
    expect(drawn.last, greaterThan(10));
  });

  testWidgets('the page number follows the zoomed picture', (tester) async {
    tester.view
      ..physicalSize = const Size(400, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: PdfPagesView(
            pages: List.filled(3, const Size(600, 800)),
            render: (_, _) async => _pixel,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('第 1 / 3 页'), findsOneWidget);
    await tester.tapAt(const Offset(200, 780));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(const Offset(200, 780));
    await tester.pumpAndSettle();
    expect(find.text('第 2 / 3 页'), findsOneWidget);
  });

  testWidgets('turning the phone keeps the zoomed picture in sight', (tester) async {
    tester.view
      ..physicalSize = const Size(400, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: PdfPagesView(
            pages: List.filled(3, const Size(600, 800)),
            render: (_, _) async => _pixel,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(390, 780));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(const Offset(390, 780));
    await tester.pumpAndSettle();
    final zoom = tester
        .widget<InteractiveViewer>(find.byType(InteractiveViewer))
        .transformationController!;
    final scale = zoom.value.getMaxScaleOnAxis();
    expect(scale, greaterThan(2));
    expect(zoom.value.getTranslation().y, lessThan(400 * (1 - scale)));
    tester.view.physicalSize = const Size(800, 400);
    await tester.pumpAndSettle();
    expect(zoom.value.getMaxScaleOnAxis(), scale);
    expect(zoom.value.getTranslation().y, closeTo(400 * (1 - scale), 0.01));
  });

  testWidgets('a rating that arrives late closes only its own page', (
    tester,
  ) async {
    await open(tester, '实验评价');
    await tap(tester, find.byTooltip('总体评价 4 星'));
    await tap(tester, find.byTooltip('讲解清晰 5 星'));
    await tap(tester, find.text('有'));
    server.pages['/student/btnpj.aspx'] =
        (_) => "<script>alert('提交成功')</script>";
    final answer = Completer<void>();
    server.hold = (request) =>
        request.method == 'POST' ? answer.future : Future.value();
    await tap(tester, find.text('提交评价'));
    await tester.tap(find.widgetWithText(FilledButton, '提交评价').last);
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('别的'))),
    );
    await tester.pumpAndSettle();
    server.hold = null;
    final before = server.requestsTo('/student/xkkebiao.aspx').length;
    answer.complete();
    await tester.pumpAndSettle();
    expect(find.text('别的'), findsOneWidget);
    // The list below has been told.
    expect(
      server.requestsTo('/student/xkkebiao.aspx').length,
      greaterThan(before),
    );
    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.text('实验安排'), findsOneWidget);
    expect(find.text('提交评价'), findsNothing);
  });

  testWidgets('signing in as somebody else closes the page', (tester) async {
    final controller = await open(tester, '实验评价');
    expect(find.text('提交评价'), findsOneWidget);
    server.requests.clear();
    await controller.loginViewModel.importRawCookies('JSESSIONID=1');
    await tester.pumpAndSettle();
    expect(find.text('提交评价'), findsNothing);
    expect(find.text('实验安排'), findsOneWidget);
    // Only the new list asks the school, after signing in.
    expect(server.requests.first.url.host, 'ids.njust.edu.cn');
    expect(server.requestsTo('/student/xkkebiao.aspx'), hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('messages are listed', (tester) async {
    await open(tester, '交流互动');
    expect(find.text('示例消息'), findsOneWidget);
    expect(find.text('王老师'), findsOneWidget);
    expect(find.text('去网页发消息'), findsOneWidget);
  });

  testWidgets('a rating is sent after filling and confirming', (tester) async {
    Iterable<http.Request> sent() => server
        .requestsTo('/student/btnpj.aspx')
        .where((request) => request.method == 'POST');
    await open(tester, '实验评价');
    await tap(tester, find.text('提交评价'));
    expect(find.textContaining('请先给每一项打分'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tap(tester, find.byTooltip('总体评价 4 星'));
    await tap(tester, find.byTooltip('讲解清晰 5 星'));
    await tap(tester, find.text('有'));
    // Two quick taps ask only once.
    await tester.ensureVisible(find.text('提交评价'));
    await tester.pumpAndSettle();
    final submit = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '提交评价'),
    );
    submit.onPressed!();
    submit.onPressed!();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(sent(), isEmpty);

    server.pages['/student/btnpj.aspx'] =
        (_) => "<script>alert('提交成功')</script>";
    await tap(tester, find.text('提交评价'));
    await tester.tap(find.widgetWithText(FilledButton, '提交评价').last);
    await tester.pumpAndSettle();
    final form = sent().single.bodyFields;
    expect(form['ddlzong'], 'v4');
    expect(form[r'Repeater1$ctl01$ddlpj'], 'v5');
    expect((form['tbrs'], form['rbl1']), ('1', '1'));
    expect(find.text('评价已提交'), findsOneWidget);
    expect(find.text('实验安排'), findsOneWidget);
  });

  testWidgets('a failed rating keeps what was entered', (tester) async {
    await open(tester, '实验评价');
    await tap(tester, find.byTooltip('总体评价 4 星'));
    await tap(tester, find.byTooltip('讲解清晰 5 星'));
    await tap(tester, find.text('有'));
    await tester.enterText(find.byType(TextField).last, '器材充足');
    await tap(tester, find.text('提交评价'));
    await tester.tap(find.widgetWithText(FilledButton, '提交评价').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('没能确认'), findsOneWidget);
    expect(find.text('器材充足'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(9));

    // Refreshing keeps it too, until the school has closed the form.
    await tester.pump(const Duration(seconds: 5));
    Future<void> refresh() async {
      await tester.fling(find.text('总体评价'), const Offset(0, 500), 1500);
      await tester.pumpAndSettle();
    }

    await refresh();
    expect(find.text('器材充足'), findsOneWidget);
    server.pages['/student/btnpj.aspx'] =
        (_) => labRatingHtml(chosen: 2, text: '已收', isOpen: false);
    await refresh();
    expect(find.text('已收'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(4));
  });

  testWidgets('a closed rating cannot be sent', (tester) async {
    server.pages['/student/btnpj.aspx'] =
        (_) => labRatingHtml(chosen: 3, isOpen: false);
    await open(tester, '实验评价');
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(6));
    expect(find.text('提交评价'), findsNothing);
    expect(find.text('这份评价现在不能提交'), findsOneWidget);
  });

  for (final button in ['预习报告', '交流互动', '实验评价']) {
    testWidgets('$button fits a small screen with large text', (tester) async {
      await open(tester, button, size: const Size(320, 640), textScale: 1.6);
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView).last, const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
