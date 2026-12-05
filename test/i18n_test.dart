import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/data/course_color_sets.dart';
import 'package:njust_schedule/data/schedule_time_format.dart';
import 'package:njust_schedule/l10n/l10n.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/models/reminder_settings.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/models/sync_diff_models.dart';
import 'package:njust_schedule/services/system_integration_service.dart';
import 'package:njust_schedule/services/widget_schedule_evaluator.dart';
import 'package:njust_schedule/viewmodels/schedule_view_model.dart';
import 'package:njust_schedule/viewmodels/scores_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppController> _authedController() async {
  SharedPreferences.setMockInitialValues({});
  final controller = await AppController.create(loadAssets: false);
  controller.loginViewModel.setAuthenticatedForTest(true);
  return controller;
}

void main() {
  group('AppSettings.language', () {
    test('defaults to system and round-trips through JSON', () {
      expect(const AppSettings().language, AppLanguage.system);
      final en = const AppSettings().copyWith(language: AppLanguage.en);
      final restored = AppSettings.fromJson(en.toJson());
      expect(restored.language, AppLanguage.en);
    });

    test('missing or unknown persisted value falls back to system', () {
      expect(AppSettings.fromJson({}).language, AppLanguage.system);
      expect(
        AppSettings.fromJson({'language': 'fr'}).language,
        AppLanguage.system,
      );
    });
  });

  test('resolveSystemLocale picks English only for English systems', () {
    expect(resolveSystemLocale(const Locale('en', 'GB')).languageCode, 'en');
    expect(resolveSystemLocale(const Locale('zh', 'TW')).languageCode, 'zh');
    expect(resolveSystemLocale(const Locale('ja')).languageCode, 'zh');
    expect(resolveSystemLocale(null).languageCode, 'zh');
  });

  testWidgets('switching language in settings relabels the app live', (
    tester,
  ) async {
    final controller = await _authedController();
    addTearDown(controller.dispose);
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    final selector = find.byKey(const ValueKey('language_selector'));
    await tester.scrollUntilVisible(
      selector,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.descendant(of: selector, matching: find.text('English')));
    await tester.pumpAndSettle();

    expect(controller.settingsViewModel.settings.language, AppLanguage.en);
    expect(find.text('Schedule'), findsWidgets);
    expect(find.text('Grades'), findsWidgets);
    expect(find.text('Theme & colors'), findsOneWidget);
    expect(find.text('设置'), findsNothing);

    await tester.tap(find.descendant(of: selector, matching: find.text('简体中文')));
    await tester.pumpAndSettle();

    expect(controller.settingsViewModel.settings.language, AppLanguage.zh);
    expect(find.text('主题与配色'), findsOneWidget);
    expect(find.text('Schedule'), findsNothing);
  });

  testWidgets('system language English shows English when following system', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final controller = await _authedController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    await tester.pumpAndSettle();

    expect(controller.settingsViewModel.settings.language, AppLanguage.system);
    expect(find.text('Exams'), findsWidgets);
    expect(find.text('考试'), findsNothing);
  });

  test('non-widget labels follow the global appL10n language', () {
    expect(ScheduleTimeFormat.formatSectionSummary(1, 3), '第一大节 第1-3节');
    expect(ScheduleViewMode.week.label, '周课表');

    appL10n = lookupAppLocalizations(const Locale('en'));

    expect(ScheduleTimeFormat.formatSectionSummary(1, 3), 'Block 1 Sec 1-3');
    expect(ScheduleViewMode.week.label, 'Week');
    expect(ScoreSortMode.scoreDesc.label, 'Score: high to low');
    expect(CourseColorSets.byId('vivid').name, 'Vivid');
    expect(
      ScheduleChangeItem.formatSlot(1, 3, 2),
      'Mon sec 3-4',
    );
  });

  group('native widget snapshot', () {
    Map<String, dynamic> buildPayload(AppLanguage language) =>
        WidgetScheduleEvaluator.buildSnapshotPayload(
          schedule: const ScheduleResult(semester: '2025-2026-2', courses: []),
          baseCourses: const [],
          adjustments: const [],
          exams: [
            ExamEntry(
              id: 'calc',
              courseName: 'Calculus',
              startDateTime: DateTime(2026, 6, 12, 9, 0),
              endDateTime: DateTime(2026, 6, 12, 11, 0),
            ),
          ],
          settings: AppSettings(language: language),
          reminderSettings: const ReminderSettings(examReminderEnabled: true),
          coursesWithPendingTodos: const {},
          now: DateTime(2026, 6, 10, 8, 0),
        );

    String firstExamReminderTitle(Map<String, dynamic> payload) {
      final reminders = (payload['reminders'] as List).cast<Map>();
      return reminders.firstWhere((r) => r['kind'] == 'exam')['title']
          as String;
    }

    test('carries the in-app language so native widgets can follow it', () {
      expect(buildPayload(AppLanguage.en)['appLanguage'], 'en');
      expect(buildPayload(AppLanguage.system)['appLanguage'], 'system');
    });

    test('reminder titles follow the global appL10n language', () {
      expect(
        firstExamReminderTitle(buildPayload(AppLanguage.zh)),
        '明日考试提醒：Calculus',
      );
      appL10n = lookupAppLocalizations(const Locale('en'));
      expect(
        firstExamReminderTitle(buildPayload(AppLanguage.en)),
        'Exam tomorrow: Calculus',
      );
      expect(HomeWidgetKind.weekOverview.title, 'This week overview (4×3)');
    });
  });
}
