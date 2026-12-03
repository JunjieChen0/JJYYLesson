import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/release_notes.dart';
import 'app_update_service.dart';
import 'onboarding_service.dart';

/// Tracks seen app versions and queues a one-time post-update "What's New" dialog.
///
/// Uses canonical [AppUpdateService.fallbackVersionCode] (which tracks `pubspec.yaml`)
/// rather than raw `PackageInfo.longVersionCode`, because `--split-per-abi` APKs add
/// ABI offsets (+1000/+2000/+4000) to the Android versionCode.
class WhatsNewService extends ChangeNotifier {
  static const String keyLastSeenVersionCode = 'jjyy_last_seen_version_code_v1';
  static const MethodChannel _updaterChannel = MethodChannel(
    'com.junjie.jjyylesson/updater',
  );

  ReleaseNoteEntry? _pendingNote;
  int _currentVersionCode = AppUpdateService.fallbackVersionCode;

  ReleaseNoteEntry? get pendingNote => _pendingNote;

  Future<void> initialize({
    required bool enablePrompt,
    int? currentVersionCodeOverride,
    ReleaseNoteEntry? noteOverride,
    bool checkPlatformInstallTime = true,
    bool isFreshInstallHint = false,
  }) async {
    _currentVersionCode =
        currentVersionCodeOverride ?? AppUpdateService.fallbackVersionCode;

    if (!enablePrompt) {
      _pendingNote = null;
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final lastSeen = prefs.getInt(keyLastSeenVersionCode);

    // Baseline seeding before first enabled release: do not show yet ("from next update").
    if (_currentVersionCode < ReleaseNotes.firstWhatsNewPromptVersionCode) {
      if (lastSeen == null || _currentVersionCode > lastSeen) {
        await prefs.setInt(keyLastSeenVersionCode, _currentVersionCode);
      }
      _pendingNote = null;
      return;
    }

    if (lastSeen != null) {
      if (_currentVersionCode > lastSeen) {
        _pendingNote =
            noteOverride ?? ReleaseNotes.forVersionCode(_currentVersionCode);
      } else {
        _pendingNote = null;
      }
      return;
    }

    final isUpgradeFromLegacy = await _detectLegacyUpgrade(
      prefs: prefs,
      isFreshInstallHint: isFreshInstallHint,
      checkPlatformInstallTime: checkPlatformInstallTime,
    );

    if (isUpgradeFromLegacy) {
      _pendingNote =
          noteOverride ?? ReleaseNotes.forVersionCode(_currentVersionCode);
    } else {
      await prefs.setInt(keyLastSeenVersionCode, _currentVersionCode);
      _pendingNote = null;
    }
  }

  Future<bool> _detectLegacyUpgrade({
    required SharedPreferences prefs,
    required bool isFreshInstallHint,
    required bool checkPlatformInstallTime,
  }) async {
    if (isFreshInstallHint) return false;

    if (prefs.getBool(OnboardingService.keyOnboardingCompleted) == true ||
        OnboardingService.existingUserFootprintKeys.any(prefs.containsKey)) {
      return true;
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
            return true;
          }
        }
      } on MissingPluginException {
        // Non-Android host or unmocked test harness.
      } catch (_) {}
    }

    return false;
  }

  /// Marks the pending release note as seen and returns it for immediate display.
  Future<ReleaseNoteEntry?> consumePendingNote() async {
    final note = _pendingNote;
    if (note == null) return null;
    _pendingNote = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(keyLastSeenVersionCode, _currentVersionCode);
    } catch (_) {}
    notifyListeners();
    return note;
  }
}
