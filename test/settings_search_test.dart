import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/services/onboarding_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final search = find.byKey(const ValueKey('settings_search'));

  Future<AppController> openSettings(WidgetTester tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(360, 800);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      OnboardingService.keyOnboardingCompleted: true,
    });
    final controller = await AppController.create(
      loadAssets: false,
      enableOnboardingGate: false,
      enableAutoUpdateCheck: false,
    );
    addTearDown(controller.dispose);
    controller.loginViewModel.setAuthenticatedForTest(true);
    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('设置').last);
    await tester.pumpAndSettle();
    return controller;
  }

  Future<void> searchFor(WidgetTester tester, String text) async {
    await tester.enterText(search, text);
    await tester.pumpAndSettle();
  }

  testWidgets('a search leaves only the groups it matches', (tester) async {
    await openSettings(tester);
    expect(find.text('支持作者'), findsOneWidget);

    for (final (query, shown) in [
      ('深色', '课程配色方案'),
      ('坚果云', '教务同步与本地备份'),
      ('壁纸', '选择背景图片'),
      ('DARK', '课程配色方案'),
      ('检查更新', '检查更新'),
    ]) {
      await searchFor(tester, query);
      expect(find.text(shown), findsWidgets, reason: query);
      expect(find.text('支持作者'), findsNothing, reason: query);
      expect(find.text('开学第一周周一'), findsNothing, reason: query);
    }

    await searchFor(tester, '没有这个');
    expect(find.text('没有找到相关设置'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('支持作者'), findsOneWidget);
    expect(find.text('没有找到相关设置'), findsNothing);
  });

  testWidgets('the row height can be found and changed', (tester) async {
    final controller = await openSettings(tester);
    await searchFor(tester, '行高');
    final chip = find.byKey(const ValueKey('row_height_fit'));
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(
      controller.settingsViewModel.settings.rowHeightMode,
      ScheduleRowHeightMode.fit,
    );
    await tester.tap(find.text('课表').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
