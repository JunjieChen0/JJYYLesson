import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/views/backup_page.dart';
import 'package:njust_schedule/views/campus_map_page.dart';
import 'package:njust_schedule/views/campus_pan_page.dart';
import 'package:njust_schedule/views/campus_portal_page.dart';
import 'package:njust_schedule/views/course_selection_page.dart';
import 'package:njust_schedule/views/custom_courses_page.dart';
import 'package:njust_schedule/views/diagnostic_page.dart';
import 'package:njust_schedule/views/empty_classroom_page.dart';
import 'package:njust_schedule/views/exams_page.dart';
import 'package:njust_schedule/views/feature_onboarding_page.dart';
import 'package:njust_schedule/views/library_page.dart';
import 'package:njust_schedule/views/login_page.dart';
import 'package:njust_schedule/views/lost_found_page.dart';
import 'package:njust_schedule/views/peer_schedule_page.dart';
import 'package:njust_schedule/views/reminder_widget_settings_page.dart';
import 'package:njust_schedule/views/school_calendar_page.dart';
import 'package:njust_schedule/views/semester_report_page.dart';
import 'package:njust_schedule/views/teacher_course_query_page.dart';
import 'package:njust_schedule/views/teaching_evaluation_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// English copy is often 1.5–2.5x longer than Chinese, so these tests render
/// the app in English with demo data on a 360dp-wide phone and fail on any
/// RenderFlex overflow, naming the source line that overflowed.
void main() {
  // The default test font draws every glyph 1em wide, which roughly doubles
  // the width of English text; load the SDK's Roboto for real metrics.
  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root == null) return;
    final loader = FontLoader('Roboto');
    for (final name in ['Regular', 'Medium', 'Bold']) {
      final file = File('$root/bin/cache/artifacts/material_fonts/Roboto-$name.ttf');
      if (file.existsSync()) {
        loader.addFont(
          Future.value(ByteData.sublistView(file.readAsBytesSync())),
        );
      }
    }
    await loader.load();
  });

  Future<({AppController controller, Set<String> overflows})> launch(
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final controller = await AppController.create(loadAssets: false);
    addTearDown(controller.dispose);
    await controller.settingsViewModel.setLanguage(AppLanguage.en);
    await controller.loginViewModel.enterDemoMode();

    await tester.binding.setSurfaceSize(const Size(360, 690));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final overflows = <String>{};
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      final text = details.toString();
      final where =
          RegExp(r'lib/[\w/]+\.dart:\d+').firstMatch(text)?.group(0) ?? '?';
      final what = RegExp(r'overflowed by [\d.]+ pixels on the \w+')
              .firstMatch(text)
              ?.group(0) ??
          details.exceptionAsString().split('\n').first;
      overflows.add('$where $what');
    };
    addTearDown(() => FlutterError.onError = previous);

    await tester.pumpWidget(NjustScheduleApp(controller: controller));
    await tester.pumpAndSettle();
    return (controller: controller, overflows: overflows);
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> scrollThrough(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.dragFrom(const Offset(180, 520), const Offset(0, -380));
      await settle(tester);
    }
  }

  testWidgets('English main tabs have no overflow on a 360dp-wide screen', (
    tester,
  ) async {
    final previousOnError = FlutterError.onError;
    final app = await launch(tester);

    for (final tab in ['Schedule', 'Grades', 'Tools', 'Settings']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      await scrollThrough(tester);
    }

    for (final mode in ['Week', 'Semester']) {
      await tester.tap(find.text('Schedule').last);
      await tester.pumpAndSettle();
      final chip = find.text(mode);
      if (chip.evaluate().isNotEmpty) {
        await tester.tap(chip.first);
        await tester.pumpAndSettle();
        await scrollThrough(tester);
      }
    }

    FlutterError.onError = previousOnError;
    expect(app.overflows, isEmpty, reason: app.overflows.join('\n'));
  });

  testWidgets('English secondary pages have no overflow on a 360dp screen', (
    tester,
  ) async {
    final previousOnError = FlutterError.onError;
    final app = await launch(tester);

    final pages = <String, Widget>{
      'exams': const ExamsPage(),
      'map': const CampusMapPage(),
      'calendar': const SchoolCalendarPage(),
      'classroom': const EmptyClassroomPage(),
      'lostFound': const LostFoundPage(),
      'peer': const PeerSchedulePage(),
      'teacher': const TeacherCourseQueryPage(),
      'selection': const CourseSelectionPage(),
      'evaluation': const TeachingEvaluationPage(),
      'library': const LibraryPage(),
      'portal': const CampusPortalPage(),
      'pan': const CampusPanPage(),
      'backup': const BackupPage(),
      'reminders': const ReminderWidgetSettingsPage(),
      'onboarding': const FeatureOnboardingPage(isReplay: true),
      'customCourses': const CustomCoursesPage(),
      'diagnostic': const DiagnosticPage(),
      'report': const SemesterReportPage(),
      'login': const LoginPage(isGate: false),
    };

    for (final entry in pages.entries) {
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      navigator.push(MaterialPageRoute<void>(builder: (_) => entry.value));
      await settle(tester);
      await scrollThrough(tester);
      navigator.pop();
      await settle(tester);
    }

    // Let pending network timeouts from the tool pages run out.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 35));

    FlutterError.onError = previousOnError;
    expect(app.overflows, isEmpty, reason: app.overflows.join('\n'));
  });
}
