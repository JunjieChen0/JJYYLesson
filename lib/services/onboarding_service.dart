import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Determines whether the first-install full-feature onboarding should run.
///
/// Uses a triple-guard strategy so existing users upgrading from prior versions
/// never see the first-install guide again:
/// 1. Explicit completion flag in [SharedPreferences].
/// 2. Legacy footprint keys written by `v1.0.x`–`v1.4.8` in [SharedPreferences].
/// 3. Android `PackageInfo.lastUpdateTime - firstInstallTime > 5000ms`.
class OnboardingService extends ChangeNotifier {
  static const String keyOnboardingCompleted = 'jjyy_onboarding_completed_v1';
  static const MethodChannel _updaterChannel = MethodChannel(
    'com.junjie.jjyylesson/updater',
  );

  static const List<String> existingUserFootprintKeys = [
    'jjyy_is_logged_in',
    'njust_student_id',
    'njust_session_cookies',
    'njust_settings_v1',
    'njust_schedule_result_v1',
    'custom_courses',
    'course_adjustments',
    'njust_scores_v1',
    'njust_scores_sim_v1',
    'njust_cet_scores_v1',
    'njust_scores_level_standard_v1',
    'exam_entries',
    'custom_exams',
    'njust_course_notes_v1',
    'njust_reminder_settings_v1',
    'last_update_check_ms_v1',
    'ignored_update_tag_v1',
    'empty_classroom_last_campus',
  ];

  bool _shouldShowOnboarding = false;

  bool get shouldShowOnboarding => _shouldShowOnboarding;

  Future<void> initialize({
    required bool enableGate,
    bool checkPlatformInstallTime = true,
  }) async {
    if (!enableGate) {
      _shouldShowOnboarding = false;
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(keyOnboardingCompleted) == true) {
      _shouldShowOnboarding = false;
      return;
    }

    final hasExistingData = existingUserFootprintKeys.any(prefs.containsKey);
    if (hasExistingData) {
      await prefs.setBool(keyOnboardingCompleted, true);
      _shouldShowOnboarding = false;
      return;
    }

    if (checkPlatformInstallTime &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android) {
      try {
        final info = await _updaterChannel
            .invokeMapMethod<String, dynamic>('getAppInfo')
            .timeout(const Duration(milliseconds: 800));
        if (info != null) {
          final firstInstall = (info['firstInstallTime'] as num?)?.toInt();
          final lastUpdate = (info['lastUpdateTime'] as num?)?.toInt();
          if (firstInstall != null &&
              lastUpdate != null &&
              (lastUpdate - firstInstall) > 5000) {
            await prefs.setBool(keyOnboardingCompleted, true);
            _shouldShowOnboarding = false;
            return;
          }
        }
      } on MissingPluginException {
        // Non-Android host or unmocked test harness.
      } catch (_) {}
    }

    _shouldShowOnboarding = true;
  }

  /// Marks onboarding as seen as soon as it is displayed so force-closing
  /// the app on first launch won't re-trigger it on future launches or updates.
  Future<void> markPresented() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(keyOnboardingCompleted, true);
    } catch (_) {}
  }

  Future<void> dismissOnboarding() async {
    await markPresented();
    if (_shouldShowOnboarding) {
      _shouldShowOnboarding = false;
      notifyListeners();
    }
  }
}
