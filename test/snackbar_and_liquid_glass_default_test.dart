import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/views/reminder_widget_settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void _mockSystemIntegrationChannel(WidgetTester tester) {
  const channel = MethodChannel('com.junjie.jjyylesson/system_integration');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (call) async {
    switch (call.method) {
      case 'getPermissionStatus':
        return {
          'notificationsGranted': true,
          'exactAlarmGranted': true,
        };
      case 'getWidgetStatus':
        return {
          'pinSupported': true,
          'manufacturer': 'xiaomi',
          'brand': 'xiaomi',
          'counts': {
            'today_list': 0,
            'next_course': 0,
            'week_overview': 0,
          },
        };
      case 'getBackgroundSyncStatus':
        return <String, dynamic>{};
      case 'requestPinWidget':
      case 'refreshWidgets':
      case 'updateWidgetData':
      case 'syncReminders':
      case 'syncSnapshot':
        return true;
      default:
        return null;
    }
  });
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );
}

Future<void> _triggerWidgetNotDetectedSnackBar(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('pin_widget_next_course')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  await tester.pump(const Duration(milliseconds: 800));
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpAndSettle();
}

void main() {
  test('AppSettings enables liquidGlass by default and preserves explicit off',
      () {
    expect(const AppSettings().liquidGlass, isTrue);
    expect(AppSettings.fromJson(const {}).liquidGlass, isTrue);
    expect(
      AppSettings.fromJson(const {'liquidGlass': false}).liquidGlass,
      isFalse,
    );
  });

  testWidgets(
      'widget not-detected SnackBar auto-dismisses despite having an action',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    _mockSystemIntegrationChannel(tester);

    final controller = await AppController.create(loadAssets: false);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: const MaterialApp(
          home: ReminderWidgetSettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await _triggerWidgetNotDetectedSnackBar(tester);

    expect(
      find.text('暂未检测到小组件添加到桌面，可查看权限与手动添加指引'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(
      find.text('暂未检测到小组件添加到桌面，可查看权限与手动添加指引'),
      findsNothing,
    );
  });

  testWidgets(
      'popping ReminderWidgetSettingsPage dismisses active pin SnackBar cleanly',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    _mockSystemIntegrationChannel(tester);

    final controller = await AppController.create(loadAssets: false);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const ReminderWidgetSettingsPage(),
                    ),
                  ),
                  child: const Text('打开小组件设置'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('打开小组件设置'));
    await tester.pumpAndSettle();

    await _triggerWidgetNotDetectedSnackBar(tester);
    expect(
      find.text('暂未检测到小组件添加到桌面，可查看权限与手动添加指引'),
      findsOneWidget,
    );

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      find.text('暂未检测到小组件添加到桌面，可查看权限与手动添加指引'),
      findsNothing,
    );
  });
}
