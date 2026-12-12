import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Regression: opening the soft keyboard used to remount every tab page
/// (FloatingNavBodyInsets changed tree shape), so the grades search box lost
/// its text and focus right after the first keystroke.
void main() {
  testWidgets('grades search keeps text and focus when the keyboard opens', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final controller = await AppController.create(loadAssets: false);
    addTearDown(controller.dispose);
    await controller.loginViewModel.enterDemoMode();
    tester.view.physicalSize = const Size(1080, 2070);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('成绩').last);
    await tester.pumpAndSettle();

    final vm = controller.scoresViewModel;
    final total = vm.filteredScores.length;
    final field = find.byKey(const ValueKey('scores_search_field'));
    EditableText editable() => tester.widget<EditableText>(
          find.descendant(of: field, matching: find.byType(EditableText)),
        );

    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.enterText(field, '高等');
    await tester.pumpAndSettle();
    expect(vm.searchQuery, '高等');
    expect(vm.filteredScores.length, lessThan(total));

    // Simulate the soft keyboard appearing and then closing.
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await tester.pumpAndSettle();
    expect(editable().controller.text, '高等');
    expect(editable().focusNode.hasFocus, isTrue);

    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(editable().controller.text, '高等');
    expect(vm.searchQuery, '高等');
  });
}
