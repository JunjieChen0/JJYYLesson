import 'package:material_ui/material_ui.dart';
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
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/models/sync_diff_models.dart';
import 'package:njust_schedule/services/feedback_service.dart';
import 'package:njust_schedule/services/system_integration_service.dart';
import 'package:njust_schedule/services/widget_schedule_evaluator.dart';
import 'package:njust_schedule/viewmodels/schedule_view_model.dart';
import 'package:njust_schedule/viewmodels/scores_view_model.dart';
import 'package:njust_schedule/views/scores_page.dart';
import 'package:njust_schedule/widgets/campus_balance_card.dart';
import 'package:njust_schedule/widgets/exam_editor_dialog.dart';
import 'package:njust_schedule/widgets/feedback_dialog.dart';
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

  group('English UI regression fixes', () {
    Widget wrapEnglish(AppController controller, Widget child) {
      return AppScope(
        controller: controller,
        child: MaterialApp(
          locale: const Locale('en', 'US'),
          supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            // material_ui's plural list also registers the matching widgets and
            // Cupertino delegates (mixing in flutter_localizations' leaves zh_CN
            // without a CupertinoLocalizations).
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (context, inner) {
            appL10n = context.l10n;
            return inner ?? const SizedBox.shrink();
          },
          home: Scaffold(body: child),
        ),
      );
    }

    testWidgets('English ScoresPage renders All and Simulated chips', (
      tester,
    ) async {
      final controller = await _authedController();
      addTearDown(controller.dispose);
      addTearDown(() => appL10n = lookupAppLocalizations(const Locale('zh')));

      await controller.scoresViewModel.setScores([
        const ScoreEntry(
          id: 's1',
          semester: '2025-2026-2',
          courseName: 'Algorithms',
          scoreText: '92',
          credit: 3.0,
        ),
      ]);
      controller.scoresViewModel.toggleSimulationMode(true);
      await controller.scoresViewModel.addSimulatedScore(
        const ScoreEntry(
          id: 'sim1',
          semester: '模拟学期',
          courseName: 'Compiler',
          scoreText: '95',
          credit: 2.0,
          isSimulated: true,
        ),
      );

      await tester.pumpWidget(wrapEnglish(controller, const ScoresPage()));
      await tester.pumpAndSettle();

      expect(find.text('All'), findsAtLeastNWidgets(1));
      expect(find.text('全部'), findsNothing);
      expect(find.text('Simulated'), findsAtLeastNWidgets(1));
      expect(find.text('模拟学期'), findsNothing);
    });

    testWidgets('English FeedbackDialog & FeedbackService return English text', (
      tester,
    ) async {
      final controller = await _authedController();
      addTearDown(controller.dispose);
      addTearDown(() => appL10n = lookupAppLocalizations(const Locale('zh')));

      final service = FeedbackService(appToken: '', uid: '');
      await tester.pumpWidget(
        wrapEnglish(
          controller,
          FeedbackDialog(
            service: service,
            appVersion: 'v1.9.0+10190',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bug report'), findsOneWidget);
      expect(find.text('Schedule parsing'), findsOneWidget);
      expect(find.text('Feature idea'), findsOneWidget);
      expect(find.text('Other'), findsOneWidget);

      final tooShort = await service.submit(
        category: FeedbackCategory.bug,
        content: 'hi',
        appVersion: 'v1.9.0',
        platformLabel: 'android',
      );
      expect(tooShort.success, isFalse);
      expect(tooShort.message, contains('at least 4 characters'));
    });

    testWidgets('English CampusBalanceCard demo mode displays Demo data', (
      tester,
    ) async {
      final controller = await _authedController();
      addTearDown(controller.dispose);
      addTearDown(() => appL10n = lookupAppLocalizations(const Locale('zh')));

      await tester.pumpWidget(
        wrapEnglish(
          controller,
          CampusBalanceCard(
            fetch: () async => throw UnimplementedError(),
            isAuthenticated: true,
            isDemoMode: true,
            liquidGlass: false,
            sessionEpoch: 0,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Demo data'), findsAtLeastNWidgets(1));
      expect(find.text('演示数据'), findsNothing);
    });

    testWidgets('English ExamEditorDialog defaults exam type to Final Exam', (
      tester,
    ) async {
      final controller = await _authedController();
      addTearDown(controller.dispose);
      addTearDown(() => appL10n = lookupAppLocalizations(const Locale('zh')));

      await tester.pumpWidget(
        wrapEnglish(
          controller,
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => ExamEditorDialog.show(context),
              child: const Text('Open Exam Dialog'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Exam Dialog'));
      await tester.pumpAndSettle();

      expect(find.text('Final Exam'), findsOneWidget);
      expect(find.text('期末考试'), findsNothing);
    });

    test('BackupPage expired keyword check matches English exceptions case-insensitively', () {
      final enL10n = lookupAppLocalizations(const Locale('en'));
      final msg = enL10n.svcJwc75.toLowerCase();
      expect(
        msg.contains(enL10n.backup11.toLowerCase()) &&
            msg.contains(enL10n.backup12.toLowerCase()),
        isTrue,
      );
    });
  });
}
