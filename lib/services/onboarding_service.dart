import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Determines whether the first-install interactive spotlight tour should run.
///
/// Uses a triple-guard strategy so existing users upgrading from prior versions
/// never see the first-install tour automatically:
/// 1. Explicit completion flag in [SharedPreferences].
/// 2. Legacy footprint keys written by `v1.0.x`–`v1.4.9` in [SharedPreferences].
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

  bool _pendingInteractiveTour = false;
  bool _pendingIsReplay = false;

  bool get pendingInteractiveTour => _pendingInteractiveTour;

  /// A tour is queued because this is a fresh install (not a manual replay).
  bool get pendingFirstRunTour => _pendingInteractiveTour && !_pendingIsReplay;

  Future<void> initialize({
    required bool enableGate,
    bool checkPlatformInstallTime = true,
  }) async {
    if (!enableGate) {
      _pendingInteractiveTour = false;
      _pendingIsReplay = false;
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(keyOnboardingCompleted) == true) {
      _pendingInteractiveTour = false;
      _pendingIsReplay = false;
      return;
    }

    final hasExistingData = existingUserFootprintKeys.any(prefs.containsKey);
    if (hasExistingData) {
      await prefs.setBool(keyOnboardingCompleted, true);
      _pendingInteractiveTour = false;
      _pendingIsReplay = false;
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
            _pendingInteractiveTour = false;
            _pendingIsReplay = false;
            return;
          }
        }
      } on MissingPluginException {
        // Non-Android host or unmocked test harness.
      } catch (_) {}
    }

    _pendingInteractiveTour = true;
    _pendingIsReplay = false;
  }

  /// Marks the interactive tour as completed/seen so force-closing or updating
  /// will not trigger it automatically again.
  Future<void> markTourCompleted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(keyOnboardingCompleted, true);
    } catch (_) {}
  }

  /// Consumes any queued interactive tour request when `RootPage` becomes visible.
  Future<bool> consumeInteractiveTourRequest() async {
    if (!_pendingInteractiveTour) return false;
    final wasReplay = _pendingIsReplay;
    _pendingInteractiveTour = false;
    _pendingIsReplay = false;
    if (!wasReplay) {
      await markTourCompleted();
    }
    notifyListeners();
    return true;
  }

  /// Queues a manual replay of the live interactive spotlight tour on `RootPage`.
  void requestInteractiveTourReplay() {
    _pendingInteractiveTour = true;
    _pendingIsReplay = true;
    notifyListeners();
  }
}
