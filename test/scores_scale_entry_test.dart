import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/services/onboarding_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('the conversion table is the only entry to grade rules', (
    tester,
  ) async {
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
    await controller.loginViewModel.enterDemoMode();
    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('成绩').last);
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.rule_rounded), findsNothing);
    expect(find.text('切换'), findsNothing);

    // The standard in use stays visible but no longer opens anything.
    await tester.tap(find.textContaining('等级折算'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);

    await tester.tap(find.text('换算表'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
