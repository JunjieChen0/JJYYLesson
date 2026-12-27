import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/data/release_notes.dart';
import 'package:njust_schedule/services/whats_new_service.dart';
import 'package:njust_schedule/views/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const nextNote = ReleaseNoteEntry(
    versionName: '1.6.7',
    versionCode: 10167,
    title: '新增更新说明弹窗',
    highlights: [
      '每次应用更新完成后首次打开展示简洁更新说明',
      '可在设置页随时重新查看版本更新日志',
    ],
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('WhatsNewService version gating', () {
    test('seeds baseline silently on 1.6.6+10166 without showing prompt', () async {
      final service = WhatsNewService();
      await service.initialize(
        enablePrompt: true,
        currentVersionCodeOverride: 10166,
        checkPlatformInstallTime: false,
      );

      expect(service.pendingNote, isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(WhatsNewService.keyLastSeenVersionCode), 10166);
    });

    test('skips prompt on brand-new fresh install of 1.6.7+', () async {
      final service = WhatsNewService();
      await service.initialize(
        enablePrompt: true,
        currentVersionCodeOverride: 10167,
        noteOverride: nextNote,
        checkPlatformInstallTime: false,
        isFreshInstallHint: true,
      );

      expect(service.pendingNote, isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(WhatsNewService.keyLastSeenVersionCode), 10167);
    });

    test('queues prompt once when upgrading from 10166 to 10167', () async {
      SharedPreferences.setMockInitialValues({
        WhatsNewService.keyLastSeenVersionCode: 10166,
      });

      final service = WhatsNewService();
      await service.initialize(
        enablePrompt: true,
        currentVersionCodeOverride: 10167,
        noteOverride: nextNote,
        checkPlatformInstallTime: false,
      );

      expect(service.pendingNote, isNotNull);
      expect(service.pendingNote!.versionName, '1.6.7');

      final consumed = await service.consumePendingNote();
      expect(consumed?.versionCode, 10167);
      expect(service.pendingNote, isNull);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(WhatsNewService.keyLastSeenVersionCode), 10167);

      // Next launch on same version does not queue again.
      final relaunch = WhatsNewService();
      await relaunch.initialize(
        enablePrompt: true,
        currentVersionCodeOverride: 10167,
        noteOverride: nextNote,
        checkPlatformInstallTime: false,
      );
      expect(relaunch.pendingNote, isNull);
    });

    test('detects upgrade from legacy pre-1.6.6 installs via user footprint keys', () async {
      SharedPreferences.setMockInitialValues({
        'jjyy_is_logged_in': true,
      });

      final service = WhatsNewService();
      await service.initialize(
        enablePrompt: true,
        currentVersionCodeOverride: 10167,
        noteOverride: nextNote,
        checkPlatformInstallTime: false,
      );

      expect(service.pendingNote?.versionCode, 10167);
    });
  });

  group('WhatsNewDialog UI & RootPage/SettingsPage wiring', () {
    testWidgets('shows once on RootPage after upgrade at 360px without overflow', (tester) async {
      SharedPreferences.setMockInitialValues({
        'jjyy_is_logged_in': true,
        WhatsNewService.keyLastSeenVersionCode: 10166,
      });
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final whatsNew = WhatsNewService();
      await whatsNew.initialize(
        enablePrompt: true,
        currentVersionCodeOverride: 10167,
        noteOverride: nextNote,
        checkPlatformInstallTime: false,
      );

      final controller = await AppController.create(
        loadAssets: false,
        enableAutoUpdateCheck: false,
        enableOnboardingGate: false,
        whatsNewService: whatsNew,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(NjustScheduleApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('whats_new_dialog')), findsOneWidget);
      expect(find.text('已更新至 v1.6.7'), findsOneWidget);
      expect(find.text(nextNote.title), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey('whats_new_confirm_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('whats_new_dialog')), findsNothing);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(WhatsNewService.keyLastSeenVersionCode), 10167);
    });

    testWidgets('skips showing or consuming WhatsNewDialog in demo mode', (tester) async {
      SharedPreferences.setMockInitialValues({
        WhatsNewService.keyLastSeenVersionCode: 10166,
      });
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final whatsNew = WhatsNewService();
      await whatsNew.initialize(
        enablePrompt: true,
        currentVersionCodeOverride: 10167,
        noteOverride: nextNote,
        checkPlatformInstallTime: false,
      );

      final controller = await AppController.create(
        loadAssets: false,
        enableAutoUpdateCheck: false,
        enableOnboardingGate: false,
        whatsNewService: whatsNew,
      );
      addTearDown(controller.dispose);

      await controller.loginViewModel.enterDemoMode();
      await tester.pumpWidget(NjustScheduleApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('whats_new_dialog')), findsNothing);
      expect(whatsNew.pendingNote?.versionCode, 10167);
    });

    testWidgets('SettingsPage changelog tile opens WhatsNewDialog cleanly', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final controller = await AppController.create(
        loadAssets: false,
        enableAutoUpdateCheck: false,
        enableOnboardingGate: false,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(home: SettingsPage()),
        ),
      );
      await tester.pumpAndSettle();

      final tile = find.byKey(const ValueKey('settings_whats_new_tile'));
      await tester.scrollUntilVisible(
        tile,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('whats_new_dialog')), findsOneWidget);
      expect(
        find.text('已更新至 v${ReleaseNotes.current.versionName}'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
