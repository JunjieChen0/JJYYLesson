import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/student_affairs_client.dart';
import 'package:njust_schedule/views/student_affairs_home_page.dart';
import 'package:njust_schedule/views/student_affairs_page.dart';
import 'package:njust_schedule/views/student_leave_form_page.dart';
import 'package:njust_schedule/views/student_leave_page.dart';
import 'package:njust_schedule/views/student_notice_pages.dart';
import 'package:njust_schedule/widgets/signature_pad.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'fake_web_view.dart';
import 'student_affairs_fake_server.dart';

void main() {
  late FakeStudentAffairs server;
  late FakeWebView view;
  late List<String> launched;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    server = FakeStudentAffairs();
    WebViewPlatform.instance = view = FakeWebView();
    launched = [];
    final messenger =
        TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        if (call.method == 'launch') {
          launched.add((call.arguments as Map)['url'] as String);
        }
        return true;
      },
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.junjie.jjyylesson/system_integration'),
      (_) async => null,
    );
  });

  Future<void> openHome(
    WidgetTester tester, {
    bool signedIn = true,
    Size size = const Size(400, 900),
    Brightness brightness = Brightness.light,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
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
          theme: ThemeData(brightness: brightness),
          home: StudentAffairsHomePage(
            client: StudentAffairsClient(session, client: server.client),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    final target = find.text(text).last;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('the home page shows to-dos, shortcuts and notices', (
    tester,
  ) async {
    await openHome(tester);
    expect(find.text('临时补助'), findsOneWidget);
    expect(find.text('2 项'), findsOneWidget);
    expect(find.text('请假申请'), findsOneWidget);
    expect(find.text('测试通知'), findsOneWidget);
    expect(find.text('未读'), findsOneWidget);
    expect(launched, isEmpty);
  });

  testWidgets('functions can be searched on the home page', (tester) async {
    await openHome(tester);
    final search = find.byKey(const ValueKey('xg_search'));
    await tester.enterText(search, '91');
    await tester.pumpAndSettle();
    expect(find.text('在读证明'), findsNothing);
    expect(find.text('临时补助'), findsNothing);
    await tapText(tester, '91job');
    expect(launched, ['https://njust.91job.org.cn/x']);

    await tester.enterText(search, '没有这个');
    await tester.pumpAndSettle();
    expect(find.text('没有找到相关功能'), findsOneWidget);

    // Back ends the search before it leaves the page.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('没有这个'), findsNothing);
    expect(find.text('临时补助'), findsOneWidget);
  });

  testWidgets('all functions are listed by group', (tester) async {
    await openHome(tester);
    await tester.tap(find.byKey(const ValueKey('xg_all_functions')));
    await tester.pumpAndSettle();
    expect(find.byType(StudentFunctionsPage), findsOneWidget);
    expect(find.text('日常事务'), findsOneWidget);
    await tapText(tester, '91job');
    expect(launched, ['https://njust.91job.org.cn/x']);
  });

  testWidgets('a notice shows its text, links and attachments', (tester) async {
    await openHome(tester);
    await tapText(tester, '测试通知');
    expect(find.byType(StudentNoticePage), findsOneWidget);
    expect(find.text('第一段'), findsOneWidget);
    expect(find.text('第二段\n换行 链接'), findsOneWidget);
    expect(find.text('查看原网页'), findsNothing);
    expect(find.text('附件一.pdf'), findsOneWidget);
    await tapText(tester, '链接');
    expect(launched, ['https://example.com/a']);
  });

  testWidgets('a notice lays out its tables', (tester) async {
    void answer(String content) {
      server.overrides['receive-notice-detail/notice-1'] =
          () => FakeStudentAffairs.json({
                'uuid': 'notice-1',
                'noticeTitle': '测试通知',
                'noticeContent': content,
              });
    }

    String row(List<String> cells) =>
        '<tr>${cells.map((cell) => '<td>$cell</td>').join()}</tr>';
    String table(int columns) => '<table>'
        '<tr><td colspan="$columns"><b>名单$columns</b></td></tr>'
        '${row([for (var i = 0; i < columns; i++) '<b>表头$i</b>'])}'
        '${row([for (var i = 0; i < columns; i++) '第$i列的内容'])}'
        '</table>';

    answer('${table(2)}<p style="text-align:right">落款</p><p><img src="x"></p>');
    await openHome(tester);
    await tapText(tester, '测试通知');
    expect(tester.takeException(), isNull);
    expect(find.text('名单2'), findsOneWidget);
    double left(String text) => tester.getTopLeft(find.text(text)).dx;
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('表头0'), top('表头1'));
    expect(left('表头0'), lessThan(left('表头1')));
    expect(top('第0列的内容'), greaterThan(top('表头0')));
    expect(find.text('左右滑动看其余列'), findsNothing);
    // The rows fill the card even when the columns need less.
    expect(tester.getSize(find.byType(Table)).width, greaterThan(300));
    expect(find.text('原文含有图片，这里没有显示'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    answer('${table(8)}${table(9)}');
    await tapText(tester, '测试通知');
    expect(tester.takeException(), isNull);
    expect(find.text('左右滑动看其余列'), findsOneWidget);
    expect(find.text('原文含有图片，这里没有显示'), findsNothing);
    final before = left('第8列的内容');
    await tester.drag(find.text('第0列的内容').last, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(left('第8列的内容'), lessThan(before));
  });

  testWidgets('asks to sign in without a campus session', (tester) async {
    await openHome(tester, signedIn: false);
    expect(find.text('登录统一认证后即可打开学工系统'), findsOneWidget);
    expect(server.requests, isEmpty);
  });

  testWidgets('offers the desktop site when the system fails', (tester) async {
    server.overrides['xg-agg-pc/cas/login'] = () => http.Response('<html>', 502);
    await openHome(tester);
    expect(find.text('学工系统暂时无法访问（502）'), findsOneWidget);
    expect(find.text('打开电脑版'), findsOneWidget);
  });

  group('school pages', () {
    Future<void> openPage(WidgetTester tester) async {
      final function = find.text('在读证明').last;
      await tester.ensureVisible(function);
      await tester.tap(function);
      // The progress bar keeps moving until the page has arrived.
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(find.byType(StudentAffairsPage), findsOneWidget);
    }

    Future<void> arrive(WidgetTester tester, String path) async {
      final url = 'https://xg.njust.edu.cn/mobile$path';
      view.delegate.started(url);
      view.delegate.progress(100);
      view.delegate.finished(url);
      view.delegate.urlChange(UrlChange(url: url));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
    }

    testWidgets('open signed in, in the app colours, without the browser', (
      tester,
    ) async {
      await openHome(tester);
      view.title = '在读证明申请';
      await openPage(tester);
      final entry = view.pages.single;
      expect(entry.baseUrl, startsWith('https://xg.njust.edu.cn/mobile/'));
      expect(entry.html, contains('"token-1"'));
      expect(
        entry.html,
        contains('"https://xg.njust.edu.cn/mobile/enrollmentCertificate"'),
      );
      // A name cannot break out of the script.
      expect('</script>'.allMatches(entry.html), hasLength(1));

      await arrive(tester, '/enrollmentCertificate/apply');
      expect(view.scripts.last, contains('--van-primary-color'));
      expect(find.text('在读证明申请'), findsOneWidget);
      expect(launched, isEmpty);
    });

    testWidgets('back follows the site, then returns to the app', (
      tester,
    ) async {
      await openHome(tester);
      await openPage(tester);
      await arrive(tester, '/enrollmentCertificate/apply');
      view.routerHasPrevious = true;
      // The arrow does the same as the system's back.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(view.wentBack, 1);
      view.routerHasPrevious = false;
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(view.wentBack, 1);
      expect(find.byType(StudentAffairsPage), findsNothing);
      expect(view.cookiesCleared, 1);
      expect(view.storageCleared, 1);
    });

    testWidgets('the school overview leads back to the app once', (
      tester,
    ) async {
      await openHome(tester);
      await openPage(tester);
      await arrive(tester, '/stuhall/studentindex');
      expect(find.byType(StudentAffairsPage), findsNothing);
      expect(find.byType(StudentAffairsHomePage), findsOneWidget);
    });
  });

  group('leave', () {
    Future<void> openLeave(
      WidgetTester tester, {
      Size size = const Size(400, 900),
    }) async {
      await openHome(tester, size: size);
      await tapText(tester, '请假申请');
      expect(find.byType(StudentLeavePage), findsOneWidget);
    }

    Future<void> pickTime(WidgetTester tester, String key) async {
      final field = find.byKey(ValueKey(key));
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.tap(field);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    Future<void> openForm(WidgetTester tester) async {
      await tester.tap(find.text('新增请假'));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('请假须知正文'), findsOneWidget);
      expect(find.text('已阅读'), findsNothing);
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.tap(find.text('已阅读'));
      await tester.pumpAndSettle();
      expect(find.byType(StudentLeaveFormPage), findsOneWidget);
    }

    Future<void> fillForm(WidgetTester tester) async {
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      Future<void> type(String label, String text) async {
        final field = find.widgetWithText(TextFormField, label);
        await tester.ensureVisible(field);
        await tester.enterText(field, text);
        await tester.pump();
      }

      await tap(find.text('事假'));
      await pickTime(tester, 'leave_begin');
      // The end starts from the beginning; move it to the next month.
      final end = find.byKey(const ValueKey('leave_end'));
      await tap(end);
      await tester.tap(find.byTooltip('Next month'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await type('请假原因', '测试原因');
      await type('监护人电话', '13900000000');
      await tap(find.byKey(const ValueKey('leave_told_true')));
      await tap(find.byKey(const ValueKey('leave_area')));
      for (final area in ['江苏省', '苏州市', '姑苏区']) {
        await tester.tap(find.text(area).last);
        await tester.pumpAndSettle();
      }
      expect(find.text('江苏省苏州市姑苏区'), findsOneWidget);
      await type('详细地址', '某路');
      await type('行程说明', '测试行程');
      await type('外出联系人', '乙');
      await type('与本人关系', '朋友');
      await type('联系电话', '13900000001');
    }

    testWidgets('lists requests with their state', (tester) async {
      await openLeave(tester);
      expect(find.text('在校期间共请假 3 次，4 天 5 小时'), findsOneWidget);
      expect(find.text('等待辅导员审批'), findsOneWidget);
      expect(find.text('1 天 14 小时 0 分钟'), findsOneWidget);
    });

    testWidgets('withdraws only after a confirmation', (tester) async {
      await openLeave(tester);
      await tapText(tester, '测试原因');
      expect(find.text('测试行程'), findsOneWidget);
      await tapText(tester, '撤销申请');
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(server.to('leaveInfo/remove'), isEmpty);
      await tapText(tester, '撤销申请');
      await tester.tap(find.widgetWithText(FilledButton, '撤销申请').last);
      await tester.pumpAndSettle();
      expect(server.to('leaveInfo/remove'), hasLength(1));
      expect(find.text('已撤销'), findsOneWidget);
    });

    testWidgets('an empty form is not sent', (tester) async {
      await openLeave(tester);
      await openForm(tester);
      await tester.tap(find.byKey(const ValueKey('leave_next')));
      await tester.pumpAndSettle();
      expect(find.text('还有内容没有填好，请检查标红的地方'), findsOneWidget);
      expect(server.to('leaveInfo/apply'), isEmpty);
    });

    testWidgets('is submitted only after the promise is signed', (
      tester,
    ) async {
      await openLeave(tester);
      await openForm(tester);
      await fillForm(tester);
      await tester.tap(find.byKey(const ValueKey('leave_next')));
      await tester.pumpAndSettle();
      expect(find.text('承诺书正文'), findsOneWidget);
      expect(server.to('leaveInfo/apply'), isEmpty);

      final submit = find.byKey(const ValueKey('leave_submit'));
      await tester.tap(submit);
      await tester.pump();
      expect(find.text('请先签名'), findsOneWidget);

      await tester.drag(find.byType(SignaturePad), const Offset(80, 30));
      await tester.pump();
      await tester.runAsync(() async {
        await tester.tap(submit);
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await tester.pumpAndSettle();
      final body = jsonDecode(server.to('leaveInfo/apply').single.body) as Map;
      final info = body['leaveInfoReqDto'] as Map;
      expect(info['mobileNumber'], '13800000000');
      expect(info['guarderName'], '监护人甲');
      final picture =
          (info['signatureAttachmentBase64'] as String).split(',').last;
      expect(base64Decode(picture).sublist(1, 4), utf8.encode('PNG'));
      expect(find.byType(StudentLeaveFormPage), findsNothing);
      expect(find.text('请假申请已提交'), findsOneWidget);
    });

    testWidgets('an unclear answer sends the student to the list', (
      tester,
    ) async {
      server.config = {
        ...server.config,
        'needSign': false,
        'needLeavePromise': false,
      };
      server.overrides['leaveInfo/apply'] = () => http.Response('<html>', 504);
      await openLeave(tester);
      await openForm(tester);
      await fillForm(tester);
      await tester.tap(find.byKey(const ValueKey('leave_next')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, '提交申请'));
      await tester.pumpAndSettle();
      expect(find.text('没有收到学校的回复'), findsOneWidget);
      await tester.tap(find.text('去列表确认'));
      await tester.pumpAndSettle();
      expect(find.byType(StudentLeaveFormPage), findsNothing);
      expect(server.to('leaveInfo/apply'), hasLength(1));
    });

    testWidgets('leaving a started form asks first', (tester) async {
      await openLeave(tester);
      await openForm(tester);
      await tapText(tester, '事假');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('放弃填写？'), findsOneWidget);
      await tester.tap(find.text('放弃'));
      await tester.pumpAndSettle();
      expect(find.byType(StudentLeavePage), findsOneWidget);
    });

    testWidgets('fits a small screen', (tester) async {
      await openLeave(tester, size: const Size(320, 568));
      await openForm(tester);
      await fillForm(tester);
      await tester.tap(find.byKey(const ValueKey('leave_next')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('leave_submit')).hitTestable(),
          findsOneWidget);
    });
  });
}
