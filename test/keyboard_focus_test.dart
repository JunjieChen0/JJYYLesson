import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/services/onboarding_service.dart';
import 'package:njust_schedule/views/donate_page.dart';
import 'package:njust_schedule/views/library_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      OnboardingService.keyOnboardingCompleted: true,
    });
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = await AppController.create(
      loadAssets: false,
      enableOnboardingGate: false,
      enableAutoUpdateCheck: false,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    controller.loginViewModel.setAuthenticatedForTest(true);
    await tester.pumpAndSettle();
  }

  Future<void> openAndCloseAbout(WidgetTester tester, String page) async {
    await tester.tap(find.byKey(ValueKey('about_action_$page')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('about_close_icon')));
    await tester.pumpAndSettle();
  }

  testWidgets('no keyboard anywhere before a field is tapped', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('功能'));
    await tester.pumpAndSettle();
    await openAndCloseAbout(tester, 'features');
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('feature search does not bring the keyboard back later', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('功能'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('feature_search_field')));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);

    await openAndCloseAbout(tester, 'features');
    expect(tester.testTextInput.isVisible, isFalse, reason: 'same page');

    await tester.tap(find.byKey(const ValueKey('feature_search_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('课表'));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse, reason: 'tab switch');
    await openAndCloseAbout(tester, 'schedule');
    expect(tester.testTextInput.isVisible, isFalse, reason: 'other tab');

    await tester.tap(find.text('功能'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('feature_search_field')),
      '打赏',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, '支持作者'));
    await tester.pumpAndSettle();
    expect(find.byType(DonatePage), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse, reason: 'after a result');
  });

  testWidgets('other pages close the keyboard on an outside tap', (
    tester,
  ) async {
    await pumpApp(tester);
    tester.state<NavigatorState>(find.byType(Navigator).first).push(
          MaterialPageRoute<void>(builder: (_) => const LibraryPage()),
        );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextField).first);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.tapAt(const Offset(180, 30));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
  });
}
