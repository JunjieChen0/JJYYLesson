import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/services/backup_service.dart';
import 'package:njust_schedule/services/onboarding_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _channel = MethodChannel('com.junjie.jjyylesson/system_integration');

/// What reaches the running app from Android: opened backups and screenshots.
void main() {
  late Uint8List? backup;
  late String? route;
  late List<bool> watched;

  setUp(() {
    backup = null;
    route = null;
    watched = [];
    TestWidgetsFlutterBinding.ensureInitialized()
        .defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
      switch (call.method) {
        case 'consumeLaunchRoute':
          final next = route;
          route = null;
          return next;
        case 'takeIncomingBackup':
          return backup;
        case 'watchScreenshots':
          watched.add((call.arguments as Map)['enabled'] as bool);
      }
      return null;
    });
  });

  Future<AppController> start(WidgetTester tester, {bool demo = false}) async {
    SharedPreferences.setMockInitialValues({
      OnboardingService.keyOnboardingCompleted: true,
    });
    final controller = await AppController.create(
      loadAssets: false,
      enableOnboardingGate: false,
      enableAutoUpdateCheck: false,
    );
    addTearDown(controller.dispose);
    if (demo) {
      await controller.loginViewModel.enterDemoMode();
    } else {
      controller.loginViewModel.setAuthenticatedForTest(true);
    }
    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    await tester.pumpAndSettle();
    return controller;
  }

  Future<void> openFile(WidgetTester tester) async {
    route = 'backup_file';
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  group('a backup opened from another app', () {
    final bytes = BackupService.encodeBackupBytes(
      BackupPayload(
        schemaVersion: BackupService.currentSchemaVersion,
        exportedAt: DateTime(2026, 12, 1),
        schedule: null,
        customCourses: const [],
        adjustments: const [],
        scores: const [
          ScoreEntry(
            id: 's',
            semester: '2026-2027-1',
            courseName: '备份里的课',
            scoreText: '90',
            credit: 2,
          ),
        ],
        cetScores: const [],
        exams: const [],
        settings: const AppSettings(),
      ),
    );

    testWidgets('is restored only after confirming', (tester) async {
      final controller = await start(tester);
      backup = bytes;
      await openFile(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(controller.scoresViewModel.baseScores, isEmpty);

      await openFile(tester);
      await tester.tap(find.text('确认覆盖恢复'));
      await tester.pumpAndSettle();
      expect(
        controller.scoresViewModel.baseScores.single.courseName,
        '备份里的课',
      );
    });

    testWidgets('that cannot be read is reported', (tester) async {
      await start(tester);
      for (final broken in [null, Uint8List.fromList(const [1, 2, 3])]) {
        backup = broken;
        await openFile(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.textContaining('打不开这个备份文件'), findsOneWidget);
      }
    });

    testWidgets('is refused in demo mode', (tester) async {
      await start(tester, demo: true);
      backup = bytes;
      await openFile(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.textContaining('请先退出演示模式'), findsOneWidget);
    });
  });

  group('screenshots', () {
    Future<void> takeScreenshot(WidgetTester tester) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        _channel.name,
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('onScreenshot'),
        ),
        (_) {},
      );
      await tester.pumpAndSettle();
    }

    testWidgets('get a hint on the grades and settings tabs only', (
      tester,
    ) async {
      await start(tester);
      expect(watched, isEmpty);
      await tester.tap(find.text('成绩').last);
      await tester.pumpAndSettle();
      expect(watched, [true]);
      await takeScreenshot(tester);
      expect(find.textContaining('分享前记得打码'), findsOneWidget);

      await tester.tap(find.text('功能').last);
      await tester.pumpAndSettle();
      expect(watched, [true, false]);
      await tester.tap(find.text('设置').last);
      await tester.pumpAndSettle();
      expect(watched, [true, false, true]);
    });

    testWidgets('are ignored in demo mode', (tester) async {
      await start(tester, demo: true);
      await tester.tap(find.text('成绩').last);
      await tester.pumpAndSettle();
      expect(watched, isEmpty);
    });
  });
}
