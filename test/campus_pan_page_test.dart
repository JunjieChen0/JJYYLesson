import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/campus_pan_models.dart';
import 'package:njust_schedule/services/campus_pan_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/pan_download_service.dart';
import 'package:njust_schedule/views/campus_pan_page.dart';
import 'package:njust_schedule/views/features_page.dart';
import 'package:njust_schedule/views/innovation_page.dart';
import 'package:njust_schedule/views/lab_page.dart';
import 'package:njust_schedule/views/student_affairs_home_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

PanEntry _entry(int id, String name, {bool folder = false, bool allowed = true}) =>
    PanEntry(
      id: id,
      name: name,
      isFolder: folder,
      size: 2048,
      modifiedAt: DateTime(2026, 1, 2, 3, 4),
      canDownload: allowed,
    );

class _FakePan extends CampusPanService {
  _FakePan() : super(NjustSession());

  final calls = <(int, int)>[];
  Future<PanFolderPage> Function(int folder, int offset) reply =
      (folder, offset) async => const PanFolderPage(entries: [], total: 0);

  @override
  Future<PanFolderPage> listFolder(int folderId, {int offset = 0}) {
    calls.add((folderId, offset));
    return reply(folderId, offset);
  }

  @override
  Future<Uri> createDownloadUri(int fileId) async =>
      Uri.parse('http://pan.njust.edu.cn/$fileId?Policy=SECRET');
}

class _FakeDownloads extends PanDownloadService {
  Completer<SavedPanFile>? pending;
  int started = 0;
  final opened = <String>[];
  void Function(int, int?)? progress;

  @override
  void cancel() {
    final p = pending;
    if (p != null && !p.isCompleted) {
      p.completeError(const PanDownloadException(PanDownloadFailure.cancelled));
    }
  }

  @override
  Future<SavedPanFile> download({
    required Future<http.Request> Function() createRequest,
    required String fileName,
    required void Function(int received, int? total) onProgress,
  }) async {
    started++;
    progress = onProgress;
    (await createRequest()).url;
    return (pending = Completer()).future;
  }

  @override
  Future<bool> open(SavedPanFile file) async {
    opened.add(file.uri);
    return false;
  }
}

void main() {
  late _FakePan pan;
  late _FakeDownloads downloads;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    pan = _FakePan();
    downloads = _FakeDownloads();
  });

  Future<AppController> open(WidgetTester tester, {bool signedIn = true}) async {
    final controller = await AppController.create(
      loadAssets: false,
      session: NjustSession(
        client: MockClient((_) async => http.Response('', 200)),
      ),
    );
    addTearDown(controller.dispose);
    if (signedIn) {
      controller.session.cookieJar.saveFromResponse(
        Uri.parse('https://ids.njust.edu.cn/authserver/login'),
        {'set-cookie': 'CASTGC=x; Path=/authserver'},
      );
    }
    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      CampusPanPage(service: pan, downloads: downloads),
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
    return controller;
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  testWidgets('opens folders and back returns to the parent', (tester) async {
    pan.reply = (folder, _) async => PanFolderPage(
          entries: folder == 0
              ? [_entry(5, '资料', folder: true), _entry(6, 'a.pdf')]
              : [_entry(7, '内层.txt')],
          total: folder == 0 ? 2 : 1,
        );
    await open(tester);
    expect(find.text('a.pdf'), findsOneWidget);
    expect(find.text('2.0 KB · 2026-01-02 03:04'), findsOneWidget);
    expect(find.text('云盘传输未加密，公共 Wi-Fi 下请谨慎使用'), findsOneWidget);

    await tester.tap(find.text('资料'));
    await tester.pumpAndSettle();
    expect(find.text('内层.txt'), findsOneWidget);
    expect(find.text('a.pdf'), findsNothing);

    await back(tester);
    expect(find.text('a.pdf'), findsOneWidget);
    await back(tester);
    expect(find.byType(CampusPanPage), findsNothing);
  });

  testWidgets('loads the next part at the end of the list', (tester) async {
    pan.reply = (_, offset) async => PanFolderPage(
          entries: [
            for (var i = offset; i < offset + 20; i++) _entry(i, '文件$i'),
          ],
          total: 40,
        );
    await open(tester);
    expect(pan.calls, [(0, 0)]);
    await tester.scrollUntilVisible(
      find.text('文件39'),
      400,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(pan.calls, [(0, 0), (0, 20)]);
  });

  testWidgets('a slow answer for a left folder is ignored', (tester) async {
    final slow = Completer<PanFolderPage>();
    pan.reply = (folder, _) => folder == 0
        ? Future.value(
            PanFolderPage(entries: [_entry(5, '资料', folder: true)], total: 1),
          )
        : slow.future;
    await open(tester);
    await tester.tap(find.text('资料'));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    slow.complete(PanFolderPage(entries: [_entry(8, '迟到')], total: 1));
    await tester.pumpAndSettle();
    expect(find.text('迟到'), findsNothing);
    expect(find.byKey(const ValueKey('pan_entry_5')), findsOneWidget);
  });

  testWidgets('downloads one file at a time, then opens it', (tester) async {
    pan.reply = (_, _) async => PanFolderPage(
          entries: [_entry(6, 'a.pdf'), _entry(7, 'b.pdf')],
          total: 2,
        );
    await open(tester);
    await tester.tap(find.byTooltip('下载').first);
    await tester.pump();
    expect(find.text('正在下载 a.pdf'), findsOneWidget);
    await tester.tap(find.byTooltip('下载').last);
    await tester.pump();
    expect(find.text('请等当前文件下载完成'), findsOneWidget);
    expect(downloads.started, 1);

    downloads.pending!.complete(
      const SavedPanFile(
        uri: 'content://1',
        mimeType: 'application/pdf',
        location: 'Download/JJYY课表/a.pdf',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('已保存到 Download/JJYY课表/a.pdf'), findsOneWidget);
    await tester.tap(find.text('打开'));
    await tester.pump();
    expect(downloads.opened, ['content://1']);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('leaving during a download asks first', (tester) async {
    pan.reply = (_, _) async =>
        PanFolderPage(entries: [_entry(6, 'a.pdf')], total: 1);
    await open(tester);
    await tester.tap(find.byTooltip('下载'));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('继续下载'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(CampusPanPage), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('离开'));
    await tester.pumpAndSettle();
    expect(find.byType(CampusPanPage), findsNothing);
    expect(downloads.pending!.isCompleted, isTrue);
  });

  testWidgets('download errors never show the signed link', (tester) async {
    pan.reply = (_, _) async =>
        PanFolderPage(entries: [_entry(6, 'a.pdf')], total: 1);
    await open(tester);
    await tester.tap(find.byTooltip('下载'));
    await tester.pump();
    downloads.pending!.completeError(
      http.ClientException(
        'reset',
        Uri.parse('http://pan.njust.edu.cn/f?Policy=SECRET'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('下载失败：a.pdf'), findsOneWidget);
    expect(find.textContaining('SECRET'), findsNothing);
    expect(find.text('连接云盘失败，请检查网络后重试'), findsOneWidget);
  });

  testWidgets('files without permission are not requested', (tester) async {
    pan.reply = (_, _) async => PanFolderPage(
          entries: [_entry(6, 'a.pdf', allowed: false)],
          total: 1,
        );
    await open(tester);
    await tester.tap(find.byTooltip('下载'));
    await tester.pump();
    expect(find.text('没有下载这个文件的权限'), findsOneWidget);
    expect(downloads.started, 0);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('a rejected client points to the browser', (tester) async {
    pan.reply = (_, _) async => throw const PanApiException(
          CampusPanService.clientRejectedCode,
          'banned',
        );
    await open(tester);
    expect(find.text('云盘不再接受应用内访问，请在浏览器中使用'), findsOneWidget);
    expect(find.text('在浏览器打开'), findsOneWidget);
  });

  testWidgets('students without a drive are sent to the activation page once', (
    tester,
  ) async {
    final launched = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        launched.add((call.arguments as Map)['url'] as String);
        return true;
      },
    );
    final page = '${CampusPanService.activationUri}';
    pan.reply =
        (_, _) async => throw const PanAccountRefusedException('用户不存在');
    await open(tester);
    expect(launched, [page]);
    expect(find.textContaining('你还没有开通校园云盘'), findsOneWidget);

    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(launched, [page], reason: 'not again by itself');
    await tester.tap(find.text('去开通'));
    await tester.pumpAndSettle();
    expect(launched, [page, page]);

    // Registered meanwhile.
    pan.reply =
        (_, _) async => PanFolderPage(entries: [_entry(1, 'a.pdf')], total: 1);
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('a.pdf'), findsOneWidget);
    expect(find.text('去开通'), findsNothing);
  });

  testWidgets('an unclear refusal only offers the activation page', (
    tester,
  ) async {
    pan.reply = (_, _) async => throw const PanAccountRefusedException('登录失败');
    await open(tester);
    expect(find.textContaining('登录失败'), findsOneWidget);
    expect(find.text('去开通'), findsOneWidget);
  });

  testWidgets('asks to sign in without a campus session', (tester) async {
    await open(tester, signedIn: false);
    expect(find.text('登录统一认证后即可查看云盘文件'), findsOneWidget);
    expect(pan.calls, isEmpty);
  });

  testWidgets('an expired campus session asks to sign in', (tester) async {
    pan.reply = (_, _) async => throw const IdsLoginException('已过期');
    // No saved password, so the app cannot renew the session by itself.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('com.junjie.jjyylesson/system_integration'),
      (_) async => null,
    );
    await open(tester);
    expect(find.text('已过期'), findsOneWidget);
    expect(find.text('去登录'), findsOneWidget);
  });

  group('feature cards', () {
    const launcher = MethodChannel('plugins.flutter.io/url_launcher');
    late List<String> launched;
    late bool launches;

    setUp(() {
      launched = [];
      launches = true;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(launcher, (call) async {
        if (call.method != 'launch') return null;
        launched.add((call.arguments as Map)['url'] as String);
        return launches;
      });
    });

    Future<void> tapCard(WidgetTester tester, String key) async {
      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(home: FeaturesPage()),
        ),
      );
      await tester.pumpAndSettle();
      final card = find.byKey(ValueKey(key));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();
    }

    testWidgets('student affairs opens in the app on Android', (tester) async {
      await tapCard(tester, 'feature_card_xg');
      expect(find.byType(StudentAffairsHomePage), findsOneWidget);
      expect(launched, isEmpty);
    });

    testWidgets(
      'student affairs opens its CAS sign-in in the browser elsewhere',
      (tester) async {
        await tapCard(tester, 'feature_card_xg');
        expect(launched, ['https://xg.njust.edu.cn/sso']);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'the link is copied when no browser opens',
      (tester) async {
        launches = false;
        String? copied;
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'Clipboard.setData') {
              copied = (call.arguments as Map)['text'] as String;
            }
            return null;
          },
        );
        await tapCard(tester, 'feature_card_xg');
        expect(copied, 'https://xg.njust.edu.cn/sso');
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    for (final (card, page, site) in [
      ('feature_card_lab', LabPage, 'https://syjx.njust.edu.cn/casLogin.aspx'),
      (
        'feature_card_innovation',
        InnovationPage,
        'https://bqw.njust.edu.cn:81/CXCY/NJUST',
      ),
    ]) {
      testWidgets('$card opens in the app on Android', (tester) async {
        await tapCard(tester, card);
        expect(find.byType(page), findsOneWidget);
        expect(launched, isEmpty);
      });

      testWidgets(
        '$card opens in the browser elsewhere',
        (tester) async {
          await tapCard(tester, card);
          expect(launched, [site]);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );
    }

    testWidgets('the drive opens in the app on Android', (tester) async {
      await tapCard(tester, 'feature_card_pan');
      expect(find.byType(CampusPanPage), findsOneWidget);
      expect(launched, isEmpty);
    });

    testWidgets(
      'the drive opens its own page in the browser elsewhere',
      (tester) async {
        await tapCard(tester, 'feature_card_pan');
        expect(find.byType(CampusPanPage), findsNothing);
        expect(launched, ['http://pan.njust.edu.cn/']);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  });
}
