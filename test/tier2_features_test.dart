import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/l10n/l10n.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/reminder_settings.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/services/library_opac_service.dart';
import 'package:njust_schedule/services/peer_schedule_codec.dart';
import 'package:njust_schedule/services/webdav_backup_service.dart';
import 'package:njust_schedule/services/widget_schedule_evaluator.dart';
import 'package:njust_schedule/views/peer_schedule_page.dart';
import 'package:njust_schedule/widgets/peer_qr_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PeerScheduleCodec v2 compact QR codec', () {
    test('encodes ultra-compact v2 privacy bitmask token and decodes cleanly', () {
      final courses = [
        CourseBlockData(
          id: '1',
          name: '数据结构与算法',
          teacher: '李老师',
          classroom: '四工B201',
          weekday: 2,
          startSection: 3,
          endSection: 4,
          weekSpec: WeekSpec.parse('1-16周'),
        ),
        CourseBlockData(
          id: '2',
          name: '软件工程实践',
          teacher: '王老师',
          classroom: '二工101',
          weekday: 4,
          startSection: 6,
          endSection: 7,
          weekSpec: WeekSpec.parse('2-14双周'),
        ),
      ];

      final v1 = PeerScheduleCodec.encodeFromSchedule(
        nickname: '张三',
        semester: '2025-2026-2',
        baseCourses: courses,
        privacyOnly: true,
      );
      final v2 = PeerScheduleCodec.encodeCompactV2(
        nickname: '张三',
        semester: '2025-2026-2',
        baseCourses: courses,
        privacyOnly: true,
      );

      expect(v2.startsWith('JJYY-PEER-v2:'), isTrue);
      expect(v2.length, lessThanOrEqualTo(v1.length));

      final decodedV2 = PeerScheduleCodec.decode('好友分享给你：$v2 扫码导入');
      expect(decodedV2.nickname, '张三');
      expect(decodedV2.privacyOnly, isTrue);
      expect(decodedV2.slots.length, 2);
      expect(decodedV2.busyAt(week: 3, weekday: 2, section: 3), isNotEmpty);
      expect(decodedV2.busyAt(week: 3, weekday: 4, section: 6), isEmpty);
      expect(decodedV2.busyAt(week: 4, weekday: 4, section: 6), isNotEmpty);

      // v1 backward compatibility intact
      final decodedV1 = PeerScheduleCodec.decode(v1);
      expect(decodedV1.slots.length, 2);
    });

    testWidgets('QrMatrixWidget renders v2 QR code cleanly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: QrMatrixWidget(data: 'JJYY-PEER-v2:testPayload12345'),
            ),
          ),
        ),
      );
      expect(find.byType(CustomPaint), findsWidgets);
      expect(tester.takeException(), isNull);
    });
    test('rejects oversized peer tokens beyond zip-bomb safety limits', () {
      final oversized = 'JJYY-PEER-v2:${'A' * PeerScheduleCodec.maxTokenInputLength}';
      expect(
        () => PeerScheduleCodec.decode(oversized),
        throwsFormatException,
      );

      final tooManyCompressedBytes = base64UrlEncode(
        List<int>.filled(PeerScheduleCodec.maxCompressedBytes + 16, 65),
      );
      expect(
        () => PeerScheduleCodec.decode('JJYY-PEER-v1:$tooManyCompressedBytes'),
        throwsFormatException,
      );
    });
  });

  group('WebDavBackupService', () {
    test('rejects insecure http URLs and cross-origin WebDAV href targets', () async {
      final service = WebDavBackupService(
        client: MockClient((_) async => http.Response('', 200)),
      );
      const insecureCfg = WebDavConfig(
        serverUrl: 'http://dav.example.com/dav/',
        username: 'user',
        remoteDir: 'JJYY',
      );
      await expectLater(
        service.testConnection(insecureCfg, 'secret'),
        throwsA(isA<WebDavException>()),
      );

      const httpsCfg = WebDavConfig(
        serverUrl: 'https://dav.jianguoyun.com/dav/',
        username: 'user',
        remoteDir: 'JJYYLesson',
      );
      await expectLater(
        service.downloadBackup(
          config: httpsCfg,
          password: 'secret',
          hrefOrName: 'https://evil.example.com/steal.jjyybackup',
        ),
        throwsA(isA<WebDavException>()),
      );
      await expectLater(
        service.deleteBackup(
          config: httpsCfg,
          password: 'secret',
          hrefOrName: '../other/secret.jjyybackup',
        ),
        throwsA(isA<WebDavException>()),
      );
    });
    test('supports PROPFIND list, MKCOL, PUT upload, GET download, and DELETE', () async {
      final calls = <String>[];
      final client = MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        if (request.method == 'PROPFIND') {
          if (request.headers['Depth'] == '0') {
            return http.Response('<D:multistatus/>', 207);
          }
          return http.Response(
            '''
            <D:multistatus xmlns:D="DAV:">
              <D:response>
                <D:href>/dav/JJYYLesson/jjyy_2026-04-01.jjyybackup</D:href>
                <D:propstat><D:prop>
                  <D:getcontentlength>512</D:getcontentlength>
                  <D:getlastmodified>Wed, 01 Apr 2026 12:00:00 GMT</D:getlastmodified>
                </D:prop></D:propstat>
              </D:response>
            </D:multistatus>
            ''',
            207,
          );
        }
        if (request.method == 'PUT') {
          return http.Response('', 201);
        }
        if (request.method == 'GET') {
          return http.Response('{"schemaVersion":2}', 200);
        }
        if (request.method == 'DELETE') {
          return http.Response('', 204);
        }
        return http.Response('Not Found', 404);
      });

      final service = WebDavBackupService(client: client);
      const cfg = WebDavConfig(
        serverUrl: 'https://dav.jianguoyun.com/dav/',
        username: 'user@njust.edu.cn',
        remoteDir: 'JJYYLesson',
      );

      await service.testConnection(cfg, 'app_pass_123');
      await service.uploadBackup(
        config: cfg,
        password: 'app_pass_123',
        fileName: 'jjyy_2026-04-01.jjyybackup',
        bytes: utf8.encode('{"schemaVersion":2}'),
      );
      final files = await service.listBackups(cfg, 'app_pass_123');
      expect(files.length, 1);
      expect(files.first.name, 'jjyy_2026-04-01.jjyybackup');

      final downloaded = await service.downloadBackup(
        config: cfg,
        password: 'app_pass_123',
        hrefOrName: files.first.href,
      );
      expect(utf8.decode(downloaded), '{"schemaVersion":2}');

      await service.deleteBackup(
        config: cfg,
        password: 'app_pass_123',
        hrefOrName: files.first.href,
      );
      expect(calls.any((c) => c.startsWith('PUT ')), isTrue);
      expect(calls.any((c) => c.startsWith('DELETE ')), isTrue);
    });
  });

  group('Teacher/Course public schedule parser & Library OPAC', () {
    test('parses Huiwen OPAC catalog search and reader loan list HTML + schedules reminders', () {
      const searchHtml = '''
        <ol id="search_book_list">
          <li class="book_list_info">
            <h3><span>图书</span><a href="item.php?marc_no=00012345">1. 深入理解计算机系统</a> TP316/12</h3>
            <p><span>馆藏复本：6 可借：2</span> Randal E. Bryant</p>
          </li>
        </ol>
      ''';
      final books = LibraryOpacService.parseOpacSearchHtml(searchHtml);
      expect(books.length, 1);
      expect(books.first.title, '深入理解计算机系统');
      expect(books.first.marcNo, '00012345');
      expect(books.first.callNumber, 'TP316/12');

      const loanHtml = '''
        <table class="table_line">
          <tr><th>条码号</th><th>题名</th><th>借阅日期</th><th>应还日期</th><th>续借</th><th>馆藏地</th></tr>
          <tr>
            <td>B998877</td>
            <td>算法导论</td>
            <td>2026-03-01</td>
            <td>2026-04-10</td>
            <td>1</td>
            <td>三楼中文库</td>
          </tr>
        </table>
      ''';
      final loans = LibraryOpacService.parseReaderLoanListHtml(loanHtml);
      expect(loans.length, 1);
      expect(loans.first.title, '算法导论');
      expect(loans.first.dueDate, DateTime(2026, 4, 10));
      expect(loans.first.renewCount, 1);

      final reminders = WidgetScheduleEvaluator.buildReminderQueue(
        schedule: const ScheduleResult(semester: '2025-2026-2', courses: []),
        baseCourses: const [],
        adjustments: const [],
        exams: const [],
        semesterStart: DateTime(2026, 2, 23),
        totalWeeks: 20,
        reminderSettings: const ReminderSettings(),
        libraryLoans: loans,
        now: DateTime(2026, 4, 1, 8, 0),
      );
      expect(reminders.where((r) => r.kind == 'library').length, 2);
      expect(reminders.first.launchRoute, 'library');
    });
  });

  group('Peer QR widget & scanner channel integration', () {
    test('computeQuietPadding guarantees >= 4 modules for low and dense QRs', () {
      const lowModules = 29;
      const size = 216.0;
      final lowPadding = QrMatrixWidget.computeQuietPadding(size, lowModules);
      final lowModulePx = (size - lowPadding * 2) / lowModules;
      expect(lowPadding, greaterThanOrEqualTo(lowModulePx * 4 - 1e-6));

      const denseModules = 81;
      final densePadding =
          QrMatrixWidget.computeQuietPadding(size, denseModules);
      final denseModulePx = (size - densePadding * 2) / denseModules;
      expect(densePadding, greaterThanOrEqualTo(12.0));
      expect(densePadding, greaterThanOrEqualTo(denseModulePx * 4 - 1e-6));
    });

    testWidgets(
      'QrMatrixWidget handles payloads exceeding QR Version 40 without throwing',
      (tester) async {
        final rng = math.Random(42);
        const chars =
            'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_';
        final oversized = List.generate(
          3600,
          (_) => chars[rng.nextInt(chars.length)],
        ).join();
        expect(QrMatrixWidget.canEncode(oversized), isFalse);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: QrMatrixWidget(data: oversized, size: 216),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text(appL10n.peerQrOverflowHint), findsOneWidget);
      },
    );

    testWidgets(
      'PeerSchedulePage handles valid scan, user cancel, and PlatformException',
      (tester) async {
        const channel =
            MethodChannel('com.junjie.jjyylesson/system_integration');
        String? nextScanResult;
        PlatformException? nextScanError;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'scanQrCode') {
            final err = nextScanError;
            if (err != null) throw err;
            return nextScanResult;
          }
          return null;
        });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(channel, null);
        });

        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        addTearDown(() {
          debugDefaultTargetPlatformOverride = null;
        });

        final controller = await AppController.create(loadAssets: false);
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          AppScope(
            controller: controller,
            child: const MaterialApp(home: PeerSchedulePage()),
          ),
        );
        await tester.pumpAndSettle();

        // 1. User cancels scanner -> returns null, no error SnackBar shown.
        nextScanResult = null;
        nextScanError = null;
        await tester.tap(find.byKey(const ValueKey('peer_scan_qr_btn')));
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar), findsNothing);
        expect(find.text('对比成员 (1人已参与)'), findsOneWidget);

        // 2. Native scanner throws PlatformException -> surfaces peer16 SnackBar.
        nextScanError = PlatformException(
          code: 'SCAN_LAUNCH_FAILED',
          message: 'camera unavailable',
        );
        await tester.tap(find.byKey(const ValueKey('peer_scan_qr_btn')));
        await tester.pumpAndSettle();
        expect(find.textContaining('camera unavailable'), findsOneWidget);
        ScaffoldMessenger.of(
          tester.element(find.byType(Scaffold)),
        ).clearSnackBars();
        await tester.pumpAndSettle();

        // 3. Valid JJYY-PEER-v2 token -> imports classmate profile.
        nextScanError = null;
        nextScanResult = PeerScheduleCodec.encodeCompactV2(
          nickname: '扫码同学',
          semester: '2026-2027-1',
          baseCourses: [
            CourseBlockData(
              id: 'qr1',
              name: '计算机网络',
              classroom: '四工A302',
              weekday: 3,
              startSection: 3,
              endSection: 4,
              weekSpec: WeekSpec.parse('1-16(周)'),
            ),
          ],
          totalWeeks: 20,
          privacyOnly: false,
        );
        await tester.tap(find.byKey(const ValueKey('peer_scan_qr_btn')));
        await tester.pumpAndSettle();
        expect(find.text('扫码同学'), findsOneWidget);
        expect(find.text('对比成员 (2人已参与)'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
