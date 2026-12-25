import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:njust_schedule/data/release_notes.dart';
import 'package:njust_schedule/models/update_info.dart';
import 'package:njust_schedule/services/app_update_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testTempDir;

  setUpAll(() {
    testTempDir = Directory.systemTemp.createTempSync('jjyy_update_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async {
        if (call.method == 'getTemporaryDirectory' ||
            call.method == 'getApplicationSupportDirectory') {
          return testTempDir.path;
        }
        return null;
      },
    );
  });

  tearDownAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      null,
    );
    if (testTempDir.existsSync()) {
      testTempDir.deleteSync(recursive: true);
    }
  });

  test('fallback version constants match pubspec.yaml version', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(r'^version:\s*([0-9.]+)\+(\d+)\s*$', multiLine: true)
        .firstMatch(pubspec);
    expect(match, isNotNull, reason: 'pubspec.yaml must declare name+code');
    expect(AppUpdateService.fallbackVersionName, match!.group(1));
    expect(AppUpdateService.fallbackVersionCode, int.parse(match.group(2)!));
  });

  test('ReleaseNotes.current matches current app version and has highlights', () {
    expect(ReleaseNotes.current.versionName, AppUpdateService.fallbackVersionName);
    expect(ReleaseNotes.current.versionCode, AppUpdateService.fallbackVersionCode);
    expect(ReleaseNotes.current.highlights, isNotEmpty);
  });

  test('version codes follow the formula and never go backwards', () {
    // Android refuses to install a lower code over a higher one.
    const lastOldStyleCode = 10236;
    final codes = [for (final e in ReleaseNotes.entries) e.versionCode];
    for (var i = 1; i < codes.length; i++) {
      expect(codes[i - 1], greaterThan(codes[i]));
    }
    if (ReleaseNotes.current.versionCode > lastOldStyleCode) {
      final v = AppVersion.parse(ReleaseNotes.current.versionName);
      expect(
        ReleaseNotes.current.versionCode,
        v.major * 10000 + v.minor * 100 + v.patch,
      );
    }
  });

  group('AppVersion & GitHub Release parsing', () {
    test('AppVersion.parse compares semantic versions and build codes', () {
      final v130 = AppVersion.parse('1.3.0+10130');
      final v131 = AppVersion.parse('v1.3.1');
      final v130HigherBuild = AppVersion.parse('1.3.0+10131');

      expect(v130.displayName, '1.3.0');
      expect(v130.build, 10130);
      expect(v131.isNewerThan(v130), isTrue);
      expect(v130.isNewerThan(v131), isFalse);
      expect(v130HigherBuild.isNewerThan(v130), isTrue);
    });

    test('selectBestApkAsset matches device ABI order and skips .sha1/.sha256', () {
      const assets = [
        ReleaseAsset(
          name: 'app-arm64-v8a-release.apk.sha1',
          downloadUrl: 'https://example.com/arm64.sha1',
          sizeBytes: 40,
        ),
        ReleaseAsset(
          name: 'app-armeabi-v7a-release.apk',
          downloadUrl: 'https://example.com/armeabi.apk',
          sizeBytes: 18000000,
        ),
        ReleaseAsset(
          name: 'app-arm64-v8a-release.apk',
          downloadUrl: 'https://example.com/arm64.apk',
          sizeBytes: 20000000,
        ),
        ReleaseAsset(
          name: 'app-x86_64-release.apk',
          downloadUrl: 'https://example.com/x86_64.apk',
          sizeBytes: 21000000,
        ),
      ];

      expect(
        AppUpdateService.selectBestApkAsset(assets, ['arm64-v8a', 'armeabi-v7a'])
            ?.name,
        'app-arm64-v8a-release.apk',
      );
      expect(
        AppUpdateService.selectBestApkAsset(assets, ['x86_64'])?.name,
        'app-x86_64-release.apk',
      );
      expect(
        AppUpdateService.selectBestApkAsset(assets, ['mips'])?.name,
        'app-armeabi-v7a-release.apk',
      );
    });

    test('parseGitHubReleaseJson extracts ABI asset and matching SHA-256', () {
      const expectedArm64Hash =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      const expectedV7aHash =
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

      final json = {
        'tag_name': 'v1.3.1',
        'name': 'JJYY课表 v1.3.1',
        'body': '''
优化课表加载性能
$expectedArm64Hash  app-arm64-v8a-release.apk
$expectedV7aHash  app-armeabi-v7a-release.apk
''',
        'html_url': 'https://github.com/JunjieChen0/JJYYLesson/releases/tag/v1.3.1',
        'published_at': '2026-12-02T08:00:00Z',
        'assets': [
          {
            'name': 'app-armeabi-v7a-release.apk',
            'browser_download_url':
                'https://github.com/JunjieChen0/JJYYLesson/releases/download/v1.3.1/app-armeabi-v7a-release.apk',
            'size': 19000000,
          },
          {
            'name': 'app-arm64-v8a-release.apk',
            'browser_download_url':
                'https://github.com/JunjieChen0/JJYYLesson/releases/download/v1.3.1/app-arm64-v8a-release.apk',
            'size': 21000000,
          },
        ],
      };

      final info = AppUpdateService.parseGitHubReleaseJson(
        json,
        deviceAbis: const ['arm64-v8a'],
      );
      expect(info.version.displayName, '1.3.1');
      expect(info.apkAsset?.name, 'app-arm64-v8a-release.apk');
      expect(info.expectedSha256, expectedArm64Hash);
    });

    test('parseGitHubReleaseJson prefers per-asset sha256 and parses mirror_urls', () {
      const assetSha =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
      final json = {
        'tag_name': 'v1.3.3',
        'name': 'JJYY课表 v1.3.3',
        'body': '无校验文本的更新说明',
        'html_url': 'https://cnb.cool/CJJJYY/JJYYLesson/-/tree/dist',
        'assets': [
          {
            'name': 'app-arm64-v8a-release.apk',
            'browser_download_url':
                'https://cnb.cool/CJJJYY/JJYYLesson/-/git/raw/dist/app-arm64-v8a-release.apk',
            'mirror_urls': [
              'https://raw.githubusercontent.com/JunjieChen0/JJYYLesson/dist/app-arm64-v8a-release.apk',
            ],
            'size': 21300000,
            'sha256': assetSha,
          },
        ],
      };

      final info = AppUpdateService.parseGitHubReleaseJson(
        json,
        deviceAbis: const ['arm64-v8a'],
      );
      expect(info.version.displayName, '1.3.3');
      expect(info.expectedSha256, assetSha);
      expect(
        info.apkAsset?.mirrorUrls,
        const [
          'https://raw.githubusercontent.com/JunjieChen0/JJYYLesson/dist/app-arm64-v8a-release.apk',
        ],
      );
    });

    test('buildDownloadCandidateUrls keeps CNB direct and expands GitHub mirrors', () {
      const asset = ReleaseAsset(
        name: 'app-arm64-v8a-release.apk',
        downloadUrl:
            'https://cnb.cool/CJJJYY/JJYYLesson/-/git/raw/dist/app-arm64-v8a-release.apk',
        sizeBytes: 21300000,
        mirrorUrls: [
          'https://raw.githubusercontent.com/JunjieChen0/JJYYLesson/dist/app-arm64-v8a-release.apk',
        ],
      );

      final uris = AppUpdateService.buildDownloadCandidateUrls(asset)
          .map((u) => u.toString())
          .toList();

      expect(uris, [
        'https://cnb.cool/CJJJYY/JJYYLesson/-/git/raw/dist/app-arm64-v8a-release.apk',
        'https://gh-proxy.org/https://raw.githubusercontent.com/JunjieChen0/JJYYLesson/dist/app-arm64-v8a-release.apk',
        'https://gh-proxy.com/https://raw.githubusercontent.com/JunjieChen0/JJYYLesson/dist/app-arm64-v8a-release.apk',
        'https://raw.githubusercontent.com/JunjieChen0/JJYYLesson/dist/app-arm64-v8a-release.apk',
      ]);
      expect(
        uris.any((u) => u.contains('gh-proxy') && u.contains('cnb.cool')),
        isFalse,
      );
    });
  });

  group('AppUpdateService network checks & downloads', () {
    test('checkForUpdate queries CNB update.json first and skips api.github.com', () async {
      SharedPreferences.setMockInitialValues({});
      final requestedUrls = <String>[];

      final client = MockClient((req) async {
        requestedUrls.add(req.url.toString());
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'tag_name': 'v9.9.0',
              'name': 'JJYY课表 v9.9.0',
              'body': '来自 CNB dist 清单的新版本',
              'html_url': 'https://cnb.cool/CJJJYY/JJYYLesson/-/tree/dist',
              'assets': [
                {
                  'name': 'app-arm64-v8a-release.apk',
                  'browser_download_url':
                      'https://cnb.cool/CJJJYY/JJYYLesson/-/git/raw/dist/app-arm64-v8a-release.apk',
                  'mirror_urls': [
                    'https://raw.githubusercontent.com/JunjieChen0/JJYYLesson/dist/app-arm64-v8a-release.apk',
                  ],
                  'size': 21000000,
                  'sha256':
                      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
                },
              ],
            }),
          ),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = AppUpdateService(client: client);
      addTearDown(service.dispose);

      final res = await service.checkForUpdate(force: true);
      expect(res.hasUpdate, isTrue);
      expect(res.latest?.version.displayName, '9.9.0');
      expect(requestedUrls.length, 1);
      expect(
        requestedUrls.first,
        'https://cnb.cool/CJJJYY/JJYYLesson/-/git/raw/dist/update.json',
      );
      expect(requestedUrls.any((u) => u.contains('api.github.com')), isFalse);
    });

    test('checkForUpdate skips invalid 200 HTML response and 404 sources, falls back to releases/latest', () async {
      SharedPreferences.setMockInitialValues({});
      final requestedUrls = <String>[];

      final client = MockClient((req) async {
        final u = req.url.toString();
        requestedUrls.add(u);
        if (u.contains('cnb.cool')) {
          return http.Response('{"message":"Not Found"}', 404);
        }
        if (u.contains('gh-proxy.org') || u.contains('gh-proxy.com')) {
          return http.Response('<html>Proxy maintenance</html>', 200);
        }
        if (u.contains('dist/update.json') || u.contains('@dist/update.json')) {
          return http.Response('{"message":"Not Found"}', 404);
        }
        if (u.contains('api.github.com')) {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'tag_name': 'v9.9.1',
                'name': 'v9.9.1',
                'body': '回退到 Release API',
                'html_url':
                    'https://github.com/JunjieChen0/JJYYLesson/releases/tag/v9.9.1',
                'assets': [
                  {
                    'name': 'app-arm64-v8a-release.apk',
                    'browser_download_url':
                        'https://github.com/JunjieChen0/JJYYLesson/releases/download/v9.9.1/app-arm64-v8a-release.apk',
                    'size': 20000000,
                  },
                ],
              }),
            ),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final service = AppUpdateService(client: client);
      addTearDown(service.dispose);

      final res = await service.checkForUpdate(force: true);
      expect(res.hasUpdate, isTrue);
      expect(res.latest?.version.displayName, '9.9.1');
      expect(requestedUrls.any((u) => u.contains('api.github.com')), isTrue);
    });

    test('checkForUpdate handles 404, newer release, and ignoreTag', () async {
      SharedPreferences.setMockInitialValues({});
      var status = 404;

      final client = MockClient((req) async {
        if (status == 404) {
          return http.Response('{"message":"Not Found"}', 404);
        }
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'tag_name': 'v9.9.0',
              'name': 'v9.9.0',
              'body': '新增功能',
              'html_url':
                  'https://github.com/JunjieChen0/JJYYLesson/releases/tag/v9.9.0',
              'assets': [
                {
                  'name': 'app-arm64-v8a-release.apk',
                  'browser_download_url':
                      'https://github.com/JunjieChen0/JJYYLesson/releases/download/v9.9.0/app-arm64-v8a-release.apk',
                  'size': 20000000,
                },
              ],
            }),
          ),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = AppUpdateService(client: client);
      addTearDown(service.dispose);

      final emptyRes = await service.checkForUpdate(force: true);
      expect(emptyRes.noReleaseYet, isTrue);
      expect(emptyRes.hasUpdate, isFalse);

      status = 200;
      final newerRes = await service.checkForUpdate(force: false);
      expect(newerRes.hasUpdate, isTrue);
      expect(newerRes.latest?.version.displayName, '9.9.0');

      await service.ignoreTag('v9.9.0');
      final ignoredRes = await service.checkForUpdate(force: false);
      expect(ignoredRes.hasUpdate, isFalse);

      final forcedRes = await service.checkForUpdate(force: true);
      expect(forcedRes.hasUpdate, isTrue);
    });

    test('downloadApk tries CNB directly first, falls back to gh-proxy.org mirror, and verifies SHA-256', () async {
      final validApkBytes = <int>[0x50, 0x4B, 0x03, 0x04, 1, 2, 3, 4, 5, 6];
      final validSha = sha256.convert(validApkBytes).toString();

      var cnbFail = true;
      var returnHtml = false;
      final requestedUrls = <String>[];

      final client = MockClient((req) async {
        final url = req.url.toString();
        requestedUrls.add(url);
        if (returnHtml) {
          return http.Response('<html>Not an APK</html>', 200);
        }
        if (cnbFail && url.contains('cnb.cool')) {
          return http.Response('CNB unavailable', 502);
        }
        return http.Response.bytes(validApkBytes, 200);
      });

      final service = AppUpdateService(client: client);
      addTearDown(service.dispose);

      final info = UpdateInfo(
        tagName: 'v1.4.0',
        version: AppVersion.parse('1.4.0'),
        title: 'v1.4.0',
        releaseNotes: '',
        htmlUrl: AppUpdateService.cnbDistPageUrl,
        publishedAt: null,
        apkAsset: const ReleaseAsset(
          name: 'app-arm64-v8a-release.apk',
          downloadUrl:
              'https://cnb.cool/CJJJYY/JJYYLesson/-/git/raw/dist/app-arm64-v8a-release.apk',
          mirrorUrls: [
            'https://raw.githubusercontent.com/JunjieChen0/JJYYLesson/dist/app-arm64-v8a-release.apk',
          ],
          sizeBytes: 10,
        ),
        expectedSha256: validSha,
      );

      final path = await service.downloadApk(
        info,
        onProgress: (_, _) {},
      );
      expect(File(path).existsSync(), isTrue);
      expect(
        requestedUrls.first,
        'https://cnb.cool/CJJJYY/JJYYLesson/-/git/raw/dist/app-arm64-v8a-release.apk',
      );
      expect(requestedUrls[1], startsWith('https://gh-proxy.org/'));
      await File(path).delete();

      // Reject mismatched SHA-256
      cnbFail = false;
      final badHashInfo = UpdateInfo(
        tagName: info.tagName,
        version: info.version,
        title: info.title,
        releaseNotes: info.releaseNotes,
        htmlUrl: info.htmlUrl,
        publishedAt: info.publishedAt,
        apkAsset: info.apkAsset,
        expectedSha256:
            'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
      );
      await expectLater(
        () => service.downloadApk(badHashInfo, onProgress: (_, _) {}),
        throwsException,
      );

      // Reject HTML payload
      returnHtml = true;
      await expectLater(
        () => service.downloadApk(info, onProgress: (_, _) {}),
        throwsException,
      );
    });
  });
}
