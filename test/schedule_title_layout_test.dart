import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/viewmodels/schedule_view_model.dart';
import 'package:njust_schedule/widgets/perpetual_calendar_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The schedule title shares its bar with several buttons, so on a 360dp-wide
/// phone it must stay short enough to be read in full.
void main() {
  // Real digit widths; Chinese falls back to 1em-wide glyphs, as on a phone.
  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root == null) return;
    final font = File(
      '$root/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
    );
    if (!font.existsSync()) return;
    final loader = FontLoader('Roboto')
      ..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())));
    await loader.load();
  });

  Future<AppController> launch(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = await AppController.create(loadAssets: false);
    addTearDown(controller.dispose);
    await controller.settingsViewModel.setLanguage(AppLanguage.zh);
    await controller.loginViewModel.enterDemoMode();
    await tester.binding.setSurfaceSize(const Size(360, 690));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    await tester.pumpAndSettle();
    return controller;
  }

  List<String> truncatedTitles(WidgetTester tester) {
    final texts = find.descendant(
      of: find.byType(AppBar).first,
      matching: find.byType(RichText),
    );
    return [
      for (final element in texts.evaluate())
        if (element.renderObject case final RenderParagraph paragraph
            when paragraph.getMaxIntrinsicWidth(double.infinity) >
                paragraph.size.width + 0.5)
          paragraph.text.toPlainText(),
    ];
  }

  testWidgets('schedule titles are shown in full on a 360dp-wide phone', (
    tester,
  ) async {
    final vm = (await launch(tester)).scheduleViewModel;

    for (final mode in ScheduleViewMode.values) {
      vm.setViewMode(mode);
      await tester.pumpAndSettle();
      expect(truncatedTitles(tester), isEmpty, reason: '$mode, today');
    }

    // Away from today the bar also holds the back-to-today button.
    vm.selectWeek(12, totalWeeks: 20);
    for (final mode in [ScheduleViewMode.day, ScheduleViewMode.week]) {
      vm.setViewMode(mode);
      await tester.pumpAndSettle();
      expect(find.byTooltip('回到今天'), findsOneWidget);
      expect(truncatedTitles(tester), isEmpty, reason: '$mode, week 12');
    }
  });

  testWidgets('view by date is opened from the more menu', (tester) async {
    await launch(tester);
    expect(find.byTooltip('按日期查看'), findsNothing);

    await tester.tap(find.byTooltip('更多操作'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('按日期查看'));
    await tester.pumpAndSettle();

    expect(find.byType(PerpetualCalendarSheet), findsOneWidget);
  });
}
