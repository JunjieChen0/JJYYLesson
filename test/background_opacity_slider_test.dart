import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/l10n/l10n.dart';
import 'package:njust_schedule/repositories/settings_repository.dart';
import 'package:njust_schedule/viewmodels/settings_view_model.dart';
import 'package:njust_schedule/widgets/background_opacity_slider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('dragging only previews the number until confirmed', (
    tester,
  ) async {
    var value = 0.2;
    final applied = <double>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('zh'),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => BackgroundOpacitySlider(
              value: value,
              onConfirm: (v) => setState(() {
                applied.add(v);
                value = v;
              }),
            ),
          ),
        ),
      ),
    );
    FilledButton button() => tester.widget(find.byType(FilledButton));
    expect(button().onPressed, isNull);

    await tester.drag(find.byType(Slider), const Offset(500, 0));
    await tester.pump();
    expect(find.text('背景不透明度 (80%)'), findsOneWidget);
    expect(applied, isEmpty);

    await tester.tap(find.text('确定'));
    await tester.pump();
    expect(applied, [0.8]);
    expect(button().onPressed, isNull);
  });

  test('a settings change is shown before it is written to storage', () async {
    SharedPreferences.setMockInitialValues({});
    final vm = SettingsViewModel(repository: SettingsRepository());
    addTearDown(vm.dispose);
    var notified = false;
    vm.addListener(() => notified = true);
    final saving = vm.update(vm.settings.copyWith(backgroundOpacity: 0.5));
    expect(notified, isTrue);
    await saving;
    final saved = await SettingsRepository().loadSettings();
    expect(saved.backgroundOpacity, 0.5);
  });
}
