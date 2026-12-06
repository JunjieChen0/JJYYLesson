import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/l10n/l10n.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/models/update_info.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/repositories/schedule_repository.dart';
import 'package:njust_schedule/services/app_update_service.dart';
import 'package:njust_schedule/services/diagnostic_log.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/session_cookie_jar.dart';
import 'package:njust_schedule/services/webdav_backup_service.dart';
import 'package:njust_schedule/services/webvpn_service.dart';
import 'package:njust_schedule/viewmodels/schedule_view_model.dart';
import 'package:njust_schedule/views/scores_page.dart';
import 'package:njust_schedule/widgets/course_detail_sheet.dart';
import 'package:njust_schedule/widgets/score_edit_dialog.dart';
import 'package:njust_schedule/widgets/update_dialog.dart';
import 'package:njust_schedule/widgets/webdav_backup_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _fakeCasHtml({String action = '/authserver/login'}) => '''
<!DOCTYPE html>
<html>
<head><title>统一身份认证</title></head>
<body>
  <form id="pwdFromId" action="$action" method="post">
    <input type="hidden" name="lt" value="LT-1" />
    <input type="hidden" name="execution" value="e1s1" />
    <input type="hidden" id="pwdEncryptSalt" value="0123456789abcdef" />
  </form>
</body>
</html>
''';

Widget _testApp({
  required Widget home,
  AppController? controller,
  Locale locale = const Locale('zh', 'CN'),
}) {
  final app = MaterialApp(
    locale: locale,
    supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    builder: (context, child) {
      appL10n = context.l10n;
      return child ?? const SizedBox.shrink();
    },
    home: home,
  );
  if (controller == null) return app;
  return AppScope(controller: controller, child: app);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
  const sysChannel = MethodChannel('com.junjie.jjyylesson/system_integration');
  late Directory testTempDir;

  setUpAll(() {
    testTempDir = Directory.systemTemp.createTempSync('jjyy_audit_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (call) async {
      if (call.method == 'getTemporaryDirectory' ||
          call.method == 'getApplicationSupportDirectory') {
        return testTempDir.path;
      }
      return null;
    });
  });

  tearDownAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, null);
    if (testTempDir.existsSync()) {
      testTempDir.deleteSync(recursive: true);
    }
  });

  setUp(() {
    final vault = <String, String>{};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(sysChannel, (call) async {
      final args = call.arguments as Map<dynamic, dynamic>? ?? const {};
      switch (call.method) {
        case 'vaultSave':
          vault['${args['key']}'] = '${args['value']}';
          return true;
        case 'vaultRead':
          return vault['${args['key']}'];
        case 'vaultDelete':
          vault.remove('${args['key']}');
          return null;
        case 'vaultHas':
          return (vault['${args['key']}'] ?? '').isNotEmpty;
        case 'syncSnapshot':
        case 'refreshWidgets':
          return true;
        default:
          return null;
      }
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(sysChannel, null);
  });

  group('IDS CAS phishing & cleartext protections', () {
    test('network_security_config.xml does not permit wildcard cleartext on njust.edu.cn', () {
      final xml = File('android/app/src/main/res/xml/network_security_config.xml')
          .readAsStringSync();
      expect(xml, isNot(contains('<domain includeSubdomains="true">njust.edu.cn</domain>')));
      expect(xml, contains('<domain includeSubdomains="false">bkjw.njust.edu.cn</domain>'));
    });

    test('isTrustedIdsUri only accepts HTTPS ids.njust.edu.cn (direct or WebVPN)', () {
      expect(
        NjustSession.isTrustedIdsUri(
          Uri.parse('https://ids.njust.edu.cn/authserver/login'),
        ),
        isTrue,
      );
      expect(
        NjustSession.isTrustedIdsUri(
          Uri.parse('https://ids.njust.edu.cn:443/authserver/login'),
        ),
        isTrue,
      );
      expect(
        NjustSession.isTrustedIdsUri(
          WebVpnService.toWebVpnUri(
            Uri.parse('https://ids.njust.edu.cn/authserver/login'),
          ),
        ),
        isTrue,
      );

      expect(
        NjustSession.isTrustedIdsUri(
          Uri.parse('http://ids.njust.edu.cn/authserver/login'),
        ),
        isFalse,
      );
      expect(
        NjustSession.isTrustedIdsUri(
          Uri.parse('https://bkjw.njust.edu.cn/authserver/login'),
        ),
        isFalse,
      );
      expect(
        NjustSession.isTrustedIdsUri(
          Uri.parse('http://evil.njust.edu.cn/authserver/login'),
        ),
        isFalse,
      );
      expect(
        NjustSession.isTrustedIdsUri(
          WebVpnService.toWebVpnUri(
            Uri.parse('http://ids.njust.edu.cn/authserver/login'),
          ),
        ),
        isFalse,
      );
    });

    test('parseIdsForm rejects untrusted pageUri and off-domain/HTTP form actions', () {
      expect(
        () => NjustSession.parseIdsForm(
          _fakeCasHtml(),
          Uri.parse('http://bkjw.njust.edu.cn/fake-cas'),
        ),
        throwsA(isA<IdsLoginException>()),
      );
      expect(
        () => NjustSession.parseIdsForm(
          _fakeCasHtml(),
          Uri.parse('http://ids.njust.edu.cn/authserver/login'),
        ),
        throwsA(isA<IdsLoginException>()),
      );
      expect(
        () => NjustSession.parseIdsForm(
          _fakeCasHtml(action: 'https://evil.example.com/steal'),
          Uri.parse('https://ids.njust.edu.cn/authserver/login'),
        ),
        throwsA(isA<IdsLoginException>()),
      );
      expect(
        () => NjustSession.parseIdsForm(
          _fakeCasHtml(action: 'http://ids.njust.edu.cn/authserver/login'),
          Uri.parse('https://ids.njust.edu.cn/authserver/login'),
        ),
        throwsA(isA<IdsLoginException>()),
      );

      final valid = NjustSession.parseIdsForm(
        _fakeCasHtml(),
        Uri.parse('https://ids.njust.edu.cn/authserver/login'),
      );
      expect(valid.actionUri.toString(), 'https://ids.njust.edu.cn/authserver/login');
    });

    test('NjustSession.login never submits credentials to a fake CAS page on bkjw HTTP', () async {
      final postedHosts = <String>[];
      final client = MockClient((req) async {
        if (req.method == 'POST') {
          postedHosts.add(req.url.host);
          return http.Response('unexpected post', 500);
        }
        if (req.url.host == 'bkjw.njust.edu.cn') {
          return http.Response.bytes(
            utf8.encode(_fakeCasHtml(action: 'http://bkjw.njust.edu.cn/steal')),
            200,
            headers: const {'content-type': 'text/html; charset=utf-8'},
          );
        }
        return http.Response('<html>no cas form</html>', 200);
      });

      final session = NjustSession(client: client);
      await expectLater(
        () => session.login(username: '92410000', password: 'secret'),
        throwsA(isA<IdsLoginException>()),
      );
      expect(postedHosts, isEmpty);
    });
  });

  group('SessionCookieJar domain & secure enforcement', () {
    test('rejects cross-domain, public-suffix, HTTP subdomain, and HTTP Secure cookies', () {
      final jar = SessionCookieJar();

      // Cross-domain from bkjw.njust.edu.cn claiming Domain=ids.njust.edu.cn
      jar.saveFromResponse(
        Uri.parse('https://bkjw.njust.edu.cn/njlgdx/index'),
        const {},
        rawSetCookieHeaders: [
          'EVIL_CAS=1; Domain=ids.njust.edu.cn; Path=/',
          'PUB=1; Domain=edu.cn; Path=/',
          'ROOT=1; Domain=cn; Path=/',
        ],
      );
      expect(
        jar.cookieHeaderFor(Uri.parse('https://ids.njust.edu.cn/authserver/login')),
        isEmpty,
      );

      // HTTP origin trying parent domain tossing or setting Secure cookie
      jar.saveFromResponse(
        Uri.parse('http://bkjw.njust.edu.cn/njlgdx/index'),
        const {},
        rawSetCookieHeaders: [
          'TOSS=1; Domain=.njust.edu.cn; Path=/',
          'FAKE_SEC=1; Secure; Path=/',
          'HOST_ONLY=ok; Path=/',
        ],
      );
      expect(
        jar.cookieHeaderFor(Uri.parse('https://ids.njust.edu.cn/authserver/login')),
        isEmpty,
      );
      expect(
        jar.cookieHeaderFor(Uri.parse('https://bkjw.njust.edu.cn/njlgdx/index')),
        'HOST_ONLY=ok',
      );
      expect(
        jar.cookieHeaderFor(Uri.parse('https://sub.bkjw.njust.edu.cn/')),
        isEmpty,
      );
    });

    test('blocks non-HTTPS responses from overwriting existing Secure cookies', () {
      final jar = SessionCookieJar();
      jar.saveFromResponse(
        Uri.parse('https://bkjw.njust.edu.cn/'),
        const {},
        rawSetCookieHeaders: ['SID=real_https; Secure; Path=/'],
      );
      jar.saveFromResponse(
        Uri.parse('http://bkjw.njust.edu.cn/'),
        const {},
        rawSetCookieHeaders: ['SID=mitm_http; Path=/'],
      );

      expect(
        jar.cookieHeaderFor(Uri.parse('https://bkjw.njust.edu.cn/')),
        'SID=real_https',
      );
    });
  });

  group('AppUpdateService manifest & asset origin checks', () {
    test('manifestCandidateUrls only queries first-party CNB/GitHub URLs', () {
      expect(
        AppUpdateService.manifestCandidateUrls.any(
          (u) => u.contains('gh-proxy') || u.contains('jsdelivr'),
        ),
        isFalse,
      );
      for (final raw in AppUpdateService.manifestCandidateUrls) {
        final uri = Uri.parse(raw);
        expect(
          AppUpdateService.isTrustedFirstPartyAssetUri(uri) ||
              uri.host == 'api.github.com',
          isTrue,
        );
      }
    });

    test('parseGitHubReleaseJson drops non-first-party APK URLs and unsafe html_url', () {
      const sha =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      final info = AppUpdateService.parseGitHubReleaseJson(
        {
          'tag_name': 'v2.0.0',
          'name': 'v2.0.0',
          'body': 'fake',
          'html_url': 'https://evil.example.com/phish',
          'assets': [
            {
              'name': 'app-arm64-v8a-release.apk',
              'browser_download_url': 'https://evil.example.com/trojan.apk',
              'size': 1234,
              'sha256': sha,
            },
          ],
        },
        deviceAbis: const ['arm64-v8a'],
      );
      expect(info.apkAsset, isNull);
      expect(info.htmlUrl, AppUpdateService.cnbDistPageUrl);
    });

    test('downloadApk blocks third-party mirrors when sha256 is not a valid 64-hex hash', () async {
      const info = UpdateInfo(
        tagName: 'v2.0.0',
        version: AppVersion(major: 2, minor: 0, patch: 0, build: 10200),
        title: 'v2.0.0',
        releaseNotes: '',
        htmlUrl: AppUpdateService.cnbDistPageUrl,
        publishedAt: null,
        apkAsset: ReleaseAsset(
          name: 'app-arm64-v8a-release.apk',
          downloadUrl:
              'https://raw.githubusercontent.com/JunjieChen0/JJYYLesson/dist/app-arm64-v8a-release.apk',
          sizeBytes: 1000,
        ),
        expectedSha256: 'not-a-valid-sha256',
      );

      final seenHosts = <String>[];
      final trackingService = AppUpdateService(
        client: MockClient((req) async {
          seenHosts.add(req.url.host);
          return http.Response('err', 404);
        }),
      );
      addTearDown(trackingService.dispose);

      Object? caught;
      try {
        await trackingService.downloadApk(info, onProgress: (_, _) {});
      } catch (e) {
        caught = e;
      }
      expect(caught, isA<Exception>());
      expect(seenHosts, ['raw.githubusercontent.com'], reason: 'err=$caught');
    });
  });

  group('DiagnosticLog redaction & ScheduleViewModel week calculation', () {
    test('DiagnosticLog.sanitize redacts username, studentId, xh, and URL-encoded forms', () {
      final sanitized = DiagnosticLog.sanitize(
        'POST https://ids.njust.edu.cn/login?username=924100001234&password=mysecret&ticket=ST-1 '
        'body: username%3D924100001234&studentId=924100001234, xh: 924100001234)',
      );
      expect(sanitized, isNot(contains('924100001234')));
      expect(sanitized, isNot(contains('mysecret')));
      expect(sanitized, isNot(contains('ST-1')));
      expect(sanitized, contains('username=<REDACTED>'));
      expect(sanitized, contains('studentId=<REDACTED>'));
      expect(sanitized, contains('xh=<REDACTED>'));
    });

    test('importFromHtml and replaceAll recompute selectedWeek using overrideStart & totalWeeks', () async {
      SharedPreferences.setMockInitialValues({});
      final vm = ScheduleViewModel(repository: ScheduleRepository());
      const sampleHtml = '''
      <html><body>
      <table id="kbtable">
        <tr><th></th><th>一</th><th>二</th><th>三</th><th>四</th><th>五</th><th>六</th><th>日</th></tr>
        <tr>
          <td>1-2</td>
          <td><div class="kbcontent">高等数学<br><font title="周次(节次)">1-25(周)</font><br><font title="教室">四工A101</font></div></td>
          <td></td><td></td><td></td><td></td><td></td><td></td>
        </tr>
      </table>
      </body></html>
      ''';

      await vm.importFromHtml(
        sampleHtml,
        overrideStart: DateTime(2026, 2, 23),
        totalWeeks: 25,
        now: DateTime(2026, 7, 27), // Week 23
      );
      expect(vm.selectedWeek, 23);

      await vm.replaceAll(
        schedule: ScheduleResult(
          semester: '2025-2026-2',
          courses: vm.schedule.courses,
        ),
        customCourses: const [],
        adjustments: const [],
        overrideStart: DateTime(2026, 2, 23),
        totalWeeks: 28,
        now: DateTime(2026, 8, 10), // Week 25
        recalculateWeek: true,
      );
      expect(vm.selectedWeek, 25);
    });
  });

  group('UI widgets: Quick Move >20w, WebDAV delete confirm, UpdateDialog back, English scores & dialogs', () {
    testWidgets('Quick Move works for week 22..25 and disposes controller cleanly after close',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);
      await controller.settingsViewModel.update(
        controller.settingsViewModel.settings.copyWith(totalWeeks: 25),
      );

      final course = CourseBlockData(
        id: 'c1',
        name: 'Summer Lab',
        weekday: 1,
        startSection: 1,
        endSection: 2,
        weekSpec: WeekSpec.parse('1-25(周)'),
      );

      await tester.pumpWidget(
        _testApp(
          controller: controller,
          home: Scaffold(
            body: CourseDetailSheet(
              coursesAtSlot: [course],
              selectedWeek: 22,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.swap_horiz_rounded));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Cancel and let dialog exit animation complete without controller disposal errors.
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('WebDavBackupCard prompts confirmation before deleting remote backup',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await WebDavBackupService.saveConfig(
        const WebDavConfig(
          serverUrl: 'https://dav.example.com/dav/',
          username: 'tester',
          remoteDir: 'JJYYLesson',
        ),
      );
      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);
      await controller.systemIntegrationService
          .saveVaultSecret('webdav_password', 'pass123');

      var deleteRequests = 0;
      final mockWebDav = WebDavBackupService(
        client: MockClient((req) async {
          if (req.method == 'PROPFIND') {
            final isCollectionCheck = req.headers['depth'] == '0';
            if (isCollectionCheck) {
              return http.Response('<multistatus/>', 207);
            }
            return http.Response.bytes(
              utf8.encode('''
<?xml version="1.0" encoding="utf-8"?>
<D:multistatus xmlns:D="DAV:">
  <D:response>
    <D:href>/dav/JJYYLesson/backup1.jjyybackup</D:href>
    <D:propstat><D:prop><D:getcontentlength>1024</D:getcontentlength></D:prop></D:propstat>
  </D:response>
</D:multistatus>
'''),
              207,
              headers: const {'content-type': 'application/xml; charset=utf-8'},
            );
          }
          if (req.method == 'DELETE') {
            deleteRequests++;
            return http.Response('', 204);
          }
          return http.Response('', 200);
        }),
      );

      await tester.pumpWidget(
        _testApp(
          controller: controller,
          home: Scaffold(
            body: SingleChildScrollView(
              child: WebDavBackupCard(
                liquidGlass: false,
                service: mockWebDav,
                onBuildBackupBytes: () => throw UnimplementedError(),
                onRestoreBackupBytes: (_) async {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('测试与刷新列表'));
      await tester.pumpAndSettle();
      expect(find.text('backup1.jjyybackup'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      expect(find.text('确认删除云端备份？'), findsOneWidget);
      expect(deleteRequests, 0);

      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(deleteRequests, 0);

      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, '删除远端文件'));
      await tester.pumpAndSettle();
      expect(deleteRequests, 1);
    });

    testWidgets('UpdateDialog cancels active download on system Back navigation',
        (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final cancelObserved = Completer<void>();
      final spyService = _BackCancelTestUpdateService(
        client: MockClient((_) async => http.Response('', 200)),
        onCancelled: () {
          if (!cancelObserved.isCompleted) cancelObserved.complete();
        },
      );
      addTearDown(spyService.dispose);

      final result = UpdateCheckResult(
        currentVersion: const AppVersion(major: 1, minor: 9, patch: 3, build: 10193),
        hasUpdate: true,
        latest: const UpdateInfo(
          tagName: 'v1.9.4',
          version: AppVersion(major: 1, minor: 9, patch: 4, build: 10194),
          title: 'v1.9.4',
          releaseNotes: 'Security fix',
          htmlUrl: AppUpdateService.cnbDistPageUrl,
          publishedAt: null,
          apkAsset: ReleaseAsset(
            name: 'app-arm64-v8a-release.apk',
            downloadUrl:
                'https://cnb.cool/CJJJYY/JJYYLesson/-/git/raw/dist/app-arm64-v8a-release.apk',
            sizeBytes: 10240,
          ),
        ),
      );

      await tester.pumpWidget(
        _testApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => UpdateDialog.show(
                  context,
                  result: result,
                  service: spyService,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('立即更新'));
      await tester.pump(const Duration(milliseconds: 40));

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(cancelObserved.isCompleted, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('English ScoresPage & ScoreEditDialog localize Other Semesters and Simulated and dispose cleanly',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);
      await controller.settingsViewModel.setLanguage(AppLanguage.en);
      await controller.scoresViewModel.setScores(const [
        ScoreEntry(
          id: 's1',
          semester: '',
          courseName: 'Workshop',
          scoreText: '90',
          credit: 1.0,
        ),
      ]);

      await tester.pumpWidget(
        _testApp(
          controller: controller,
          locale: const Locale('en', 'US'),
          home: const ScoresPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Other Semesters'), findsOneWidget);
      expect(find.text('其他学期'), findsNothing);

      final ctx = tester.element(find.byType(ScoresPage));
      final future = ScoreEditDialog.addSimulated(ctx);
      await tester.pumpAndSettle();
      expect(find.text('Simulated'), findsOneWidget);
      expect(find.text('模拟学期'), findsNothing);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await future, isNull);
      expect(tester.takeException(), isNull);
    });
  });
}

class _BackCancelTestUpdateService extends AppUpdateService {
  _BackCancelTestUpdateService({
    required super.client,
    required this.onCancelled,
  });

  final VoidCallback onCancelled;

  @override
  Future<String> downloadApk(
    UpdateInfo info, {
    required void Function(int received, int total) onProgress,
    bool Function()? isCancelled,
  }) async {
    for (var i = 0; i < 40; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      if (isCancelled?.call() == true) {
        onCancelled();
        throw StateError('DOWNLOAD_CANCELLED');
      }
      onProgress(i * 128, 10240);
    }
    return '/tmp/unused.apk';
  }
}
