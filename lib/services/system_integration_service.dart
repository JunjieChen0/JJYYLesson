import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'diagnostic_log.dart';
import '../models/agenda.dart';
import '../models/app_settings.dart';
import '../models/course_adjustment.dart';
import '../models/course_block_data.dart';
import '../models/exam_entry.dart';
import '../models/library_models.dart';
import '../models/reminder_settings.dart';
import '../models/schedule_result.dart';
import '../utils/native_platform.dart';
import '../utils/web_share.dart';
import 'library_opac_service.dart';
import 'widget_schedule_evaluator.dart';

import '../l10n/l10n.dart';

enum HomeWidgetKind {
  todayList('today_list'),
  nextCourse('next_course'),
  weekOverview('week_overview');

  const HomeWidgetKind(this.id);

  final String id;

  String get title => switch (this) {
        HomeWidgetKind.todayList => appL10n.widgetKindTodayTitle,
        HomeWidgetKind.nextCourse => appL10n.widgetKindNextTitle,
        HomeWidgetKind.weekOverview => appL10n.widgetKindWeekTitle,
      };

  String get subtitle => switch (this) {
        HomeWidgetKind.todayList => appL10n.widgetKindTodaySubtitle,
        HomeWidgetKind.nextCourse => appL10n.widgetKindNextSubtitle,
        HomeWidgetKind.weekOverview => appL10n.widgetKindWeekSubtitle,
      };
}

class ReminderPermissionStatus {
  const ReminderPermissionStatus({
    required this.notificationsGranted,
    required this.exactAlarmGranted,
  });

  final bool notificationsGranted;
  final bool exactAlarmGranted;

  static const ReminderPermissionStatus unknown = ReminderPermissionStatus(
    notificationsGranted: true,
    exactAlarmGranted: true,
  );
}

class HomeWidgetStatus {
  const HomeWidgetStatus({
    required this.pinSupported,
    required this.manufacturer,
    required this.brand,
    required this.installedCounts,
  });

  final bool pinSupported;
  final String manufacturer;
  final String brand;
  final Map<HomeWidgetKind, int> installedCounts;

  int countOf(HomeWidgetKind kind) => installedCounts[kind] ?? 0;

  int get totalInstalled =>
      installedCounts.values.fold(0, (sum, count) => sum + count);

  static const HomeWidgetStatus empty = HomeWidgetStatus(
    pinSupported: true,
    manufacturer: '',
    brand: '',
    installedCounts: {
      HomeWidgetKind.todayList: 0,
      HomeWidgetKind.nextCourse: 0,
      HomeWidgetKind.weekOverview: 0,
    },
  );
}

/// Manages reminder settings persistence and Android native widget/alarm channel calls.
class SystemIntegrationService extends ChangeNotifier {
  static const String reminderSettingsKey = 'njust_reminder_settings_v1';
  static const MethodChannel _channel = MethodChannel(
    'com.junjie.jjyylesson/system_integration',
  );

  ReminderSettings _reminderSettings = const ReminderSettings();
  final Map<String, String> _fallbackVault = <String, String>{};

  ReminderSettings get reminderSettings => _reminderSettings;

  bool get _isAndroidNative =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Whether the phone can be asked to remind.
  bool get supportsReminders => _isAndroidNative;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(reminderSettingsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _reminderSettings = ReminderSettings.fromJson(decoded);
        }
      } catch (e) {
        logIgnoredError('SystemIntegration.loadReminderSettings', e);
      }
    }
    notifyListeners();
    await _migrateLegacySyncInterval(prefs);
  }

  /// Set once the 6h → 1h background-sync default change has been applied.
  static const String bgSyncIntervalMigratedKey =
      'njust_bg_sync_1h_migrated_v1';
  static const int _legacyDefaultSyncHours = 6;

  /// One-time move of users still on the old 6-hour default to the new
  /// 1-hour default. Users who picked another period, or have background
  /// sync off, are left alone; later choices (even 6h) are never overridden.
  Future<void> _migrateLegacySyncInterval(SharedPreferences prefs) async {
    if (prefs.getBool(bgSyncIntervalMigratedKey) == true) return;
    await prefs.setBool(bgSyncIntervalMigratedKey, true);
    final current = _reminderSettings;
    if (!current.backgroundSyncEnabled ||
        current.backgroundSyncIntervalHours != _legacyDefaultSyncHours) {
      return;
    }
    await updateReminderSettings(
      current.copyWith(
        backgroundSyncIntervalHours:
            ReminderSettings.defaultBackgroundSyncIntervalHours,
      ),
    );
  }

  Future<void> updateReminderSettings(ReminderSettings next) async {
    _reminderSettings = next;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(reminderSettingsKey, jsonEncode(next.toJson()));
    await configureBackgroundSync(
      enabled: next.backgroundSyncEnabled,
      intervalHours: next.backgroundSyncIntervalHours,
    );
  }

  Future<void> toggleCourseMuted(String courseName) async {
    final clean = courseName.trim();
    if (clean.isEmpty) return;
    final nextMuted = Set<String>.from(_reminderSettings.mutedCourseNames);
    if (!nextMuted.add(clean)) {
      nextMuted.remove(clean);
    }
    await updateReminderSettings(
      _reminderSettings.copyWith(mutedCourseNames: nextMuted),
    );
  }

  Future<void> syncToNative({
    required ScheduleResult schedule,
    required List<CourseBlockData> baseCourses,
    required List<CourseAdjustment> adjustments,
    required List<ExamEntry> exams,
    required AppSettings settings,
    required Set<String> coursesWithPendingTodos,
    Agenda agenda = const Agenda(),
  }) async {
    if (!_isAndroidNative) return;
    try {
      final List<LibraryLoanRecord> loans =
          await LibraryOpacService.loadSavedLoans();
      final payload = Map<String, dynamic>.from(
        WidgetScheduleEvaluator.buildSnapshotPayload(
          schedule: schedule,
          baseCourses: baseCourses,
          adjustments: adjustments,
          exams: exams,
          settings: settings,
          reminderSettings: _reminderSettings,
          coursesWithPendingTodos: coursesWithPendingTodos,
          libraryLoans: loans,
          agenda: agenda,
        ),
      );
      payload['liveCourseNotificationEnabled'] =
          _reminderSettings.liveCourseNotificationEnabled;
      await _channel.invokeMethod<void>(
        'syncSnapshot',
        <String, dynamic>{'payloadJson': jsonEncode(payload)},
      );
    } on MissingPluginException {
      // Ignored in unit/widget tests or non-Android runtimes.
    } catch (e) {
      logIgnoredError('SystemIntegration.syncSnapshot', e);
    }
  }

  Future<void> syncAppLanguage(AppLanguage language) async {
    if (!_isAndroidNative) return;
    try {
      await _channel.invokeMethod<void>(
        'setAppLanguage',
        <String, dynamic>{'language': language.id},
      );
    } on MissingPluginException {
      // Ignored in unit/widget tests or non-Android runtimes.
    } catch (e) {
      logIgnoredError('SystemIntegration.setAppLanguage', e);
    }
  }

  Future<bool> refreshWidgets() async {
    if (!_isAndroidNative) return false;
    try {
      final res = await _channel.invokeMethod<bool>('refreshWidgets');
      return res ?? true;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestPinWidget(HomeWidgetKind kind) async {
    if (!_isAndroidNative) return false;
    try {
      final res = await _channel.invokeMethod<bool>(
        'requestPinWidget',
        <String, dynamic>{'kind': kind.id},
      );
      return res ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<HomeWidgetStatus> getWidgetStatus() async {
    if (!_isAndroidNative) return HomeWidgetStatus.empty;
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>(
        'getWidgetStatus',
      );
      if (map == null) return HomeWidgetStatus.empty;
      final rawCounts = map['counts'];
      final parsedCounts = <HomeWidgetKind, int>{
        for (final kind in HomeWidgetKind.values) kind: 0,
      };
      if (rawCounts is Map) {
        for (final kind in HomeWidgetKind.values) {
          final v = rawCounts[kind.id];
          if (v is int) {
            parsedCounts[kind] = v;
          } else if (v is num) {
            parsedCounts[kind] = v.toInt();
          }
        }
      }
      return HomeWidgetStatus(
        pinSupported: map['pinSupported'] != false,
        manufacturer: (map['manufacturer'] ?? '').toString().toLowerCase(),
        brand: (map['brand'] ?? '').toString().toLowerCase(),
        installedCounts: parsedCounts,
      );
    } on MissingPluginException {
      return HomeWidgetStatus.empty;
    } catch (_) {
      return HomeWidgetStatus.empty;
    }
  }

  Future<void> openAppPermissionSettings() async {
    if (!_isAndroidNative) return;
    try {
      await _channel.invokeMethod<void>('openAppPermissionSettings');
    } on MissingPluginException {
      // Ignored on non-Android.
    } catch (e) {
      logIgnoredError('SystemIntegration.openAppPermissionSettings', e);
    }
  }

  Future<ReminderPermissionStatus> getPermissionStatus() async {
    if (!_isAndroidNative) return ReminderPermissionStatus.unknown;
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>(
        'getPermissionStatus',
      );
      if (map == null) return ReminderPermissionStatus.unknown;
      return ReminderPermissionStatus(
        notificationsGranted: map['notificationsGranted'] == true,
        exactAlarmGranted: map['exactAlarmGranted'] == true,
      );
    } on MissingPluginException {
      return ReminderPermissionStatus.unknown;
    } catch (_) {
      return ReminderPermissionStatus.unknown;
    }
  }

  static const String exactAlarmPromptedKey = 'njust_exact_alarm_prompted_v1';

  /// True once, when reminders are on but may arrive late because the exact
  /// alarm permission is missing.
  Future<bool> consumeExactAlarmPrompt() async {
    if (!_reminderSettings.courseReminderEnabled &&
        !_reminderSettings.examReminderEnabled &&
        !_reminderSettings.deadlineReminderEnabled) {
      return false;
    }
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(exactAlarmPromptedKey) == true) return false;
    if ((await getPermissionStatus()).exactAlarmGranted) return false;
    await prefs.setBool(exactAlarmPromptedKey, true);
    return true;
  }

  Future<bool> requestNotificationPermission() async {
    if (!_isAndroidNative) return false;
    try {
      final res =
          await _channel.invokeMethod<bool>('requestNotificationPermission');
      return res ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openExactAlarmSettings() async {
    if (!_isAndroidNative) return;
    try {
      await _channel.invokeMethod<void>('openExactAlarmSettings');
    } on MissingPluginException {
      // Ignored on non-Android.
    } catch (e) {
      logIgnoredError('SystemIntegration.openExactAlarmSettings', e);
    }
  }

  Future<bool> sendTestNotification() async {
    if (!_isAndroidNative) return false;
    try {
      final res = await _channel.invokeMethod<bool>('sendTestNotification');
      return res ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<String?> consumeLaunchRoute() async {
    if (!_isAndroidNative) return null;
    try {
      final route = await _channel.invokeMethod<String>('consumeLaunchRoute');
      if (route == null || route.trim().isEmpty) return null;
      return route.trim();
    } on MissingPluginException {
      return null;
    } catch (_) {
      return null;
    }
  }

  /// The backup file opened from another app, once; null when it was unreadable.
  Future<Uint8List?> takeIncomingBackup() async {
    if (!_isAndroidNative) return null;
    try {
      return await _channel.invokeMethod<Uint8List>('takeIncomingBackup');
    } catch (e) {
      logIgnoredError('SystemIntegration.takeIncomingBackup', e);
      return null;
    }
  }

  /// Calls [onScreenshot] after each screenshot (Android 14 and later); null
  /// stops it.
  Future<void> watchScreenshots(VoidCallback? onScreenshot) async {
    if (!_isAndroidNative) return;
    _channel.setMethodCallHandler(
      onScreenshot == null
          ? null
          : (call) async {
              if (call.method == 'onScreenshot') onScreenshot();
            },
    );
    try {
      await _channel.invokeMethod<void>('watchScreenshots', {
        'enabled': onScreenshot != null,
      });
    } on MissingPluginException {
      // Ignored in tests.
    } catch (e) {
      logIgnoredError('SystemIntegration.watchScreenshots', e);
    }
  }

  Future<bool> saveVaultSecret(String key, String value) async {
    if (!_isAndroidNative) {
      _fallbackVault[key] = value;
      return true;
    }
    try {
      final res = await _channel.invokeMethod<bool>(
        'vaultSave',
        <String, dynamic>{'key': key, 'value': value},
      );
      return res ?? false;
    } on MissingPluginException {
      _fallbackVault[key] = value;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String?> readVaultSecret(String key) async {
    if (!_isAndroidNative) return _fallbackVault[key];
    try {
      return await _channel.invokeMethod<String>(
        'vaultRead',
        <String, dynamic>{'key': key},
      );
    } on MissingPluginException {
      return _fallbackVault[key];
    } catch (_) {
      return null;
    }
  }

  Future<void> deleteVaultSecret(String key) async {
    _fallbackVault.remove(key);
    if (!_isAndroidNative) return;
    try {
      await _channel.invokeMethod<void>(
        'vaultDelete',
        <String, dynamic>{'key': key},
      );
    } on MissingPluginException {
      // Ignored on non-Android.
    } catch (e) {
      logIgnoredError('SystemIntegration.vaultDelete', e);
    }
  }

  Future<bool> hasVaultSecret(String key) async {
    if (!_isAndroidNative) return (_fallbackVault[key] ?? '').isNotEmpty;
    try {
      final res = await _channel.invokeMethod<bool>(
        'vaultHas',
        <String, dynamic>{'key': key},
      );
      return res ?? false;
    } on MissingPluginException {
      return (_fallbackVault[key] ?? '').isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Atomically writes multiple Flutter `SharedPreferences` string keys in one
  /// native `Editor.commit()` transaction on Android. Returns false when not
  /// supported on the current platform (tests / non-Android).
  Future<bool> commitFlutterPrefsBatch(Map<String, String> entries) async {
    if (entries.isEmpty || kIsWeb || !isRunningOnAndroidHost) return false;
    try {
      final res = await _channel.invokeMethod<bool>(
        'commitFlutterPrefsBatch',
        <String, dynamic>{'entries': entries},
      );
      return res ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> configureBackgroundSync({
    required bool enabled,
    required int intervalHours,
  }) async {
    if (!_isAndroidNative) return;
    try {
      await _channel.invokeMethod<void>(
        'configureBackgroundSync',
        <String, dynamic>{
          'enabled': enabled,
          'intervalHours': intervalHours,
        },
      );
    } on MissingPluginException {
      // Ignored on non-Android.
    } catch (e) {
      logIgnoredError('SystemIntegration.configureBackgroundSync', e);
    }
  }

  Future<bool> triggerBackgroundSyncNow() async {
    if (!_isAndroidNative) return false;
    try {
      final res = await _channel.invokeMethod<bool>('triggerBackgroundSyncNow');
      return res ?? true;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> getBackgroundSyncStatus() async {
    if (!_isAndroidNative) {
      return const {
        'enabled': false,
        'intervalHours': 6,
        'lastTime': '',
        'lastStatus': 'idle',
        'lastSummary': '',
        'hasCredentials': false,
      };
    }
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'getBackgroundSyncStatus',
      );
      return res ?? const {};
    } on MissingPluginException {
      return const {};
    } catch (_) {
      return const {};
    }
  }

  Future<void> openBatteryOptimizationSettings() async {
    if (!_isAndroidNative) return;
    try {
      await _channel.invokeMethod<void>('openBatteryOptimizationSettings');
    } on MissingPluginException {
      // Ignored on non-Android.
    } catch (e) {
      logIgnoredError('SystemIntegration.openBatteryOptimizationSettings', e);
    }
  }

  /// Opens WeChat's chat picker (in browsers: the share sheet) with [link];
  /// false when it is unavailable.
  Future<bool> shareLinkToWechat(String link) async {
    if (kIsWeb) return shareLinkInBrowser(link);
    if (!_isAndroidNative) return false;
    try {
      return await _channel
              .invokeMethod<bool>('shareTextToWechat', {'text': link}) ??
          false;
    } catch (e) {
      logIgnoredError('SystemIntegration.shareLinkToWechat', e);
      return false;
    }
  }

  Future<String?> scanQrCode() async {
    if (!_isAndroidNative) return null;
    try {
      final raw = await _channel.invokeMethod<String>('scanQrCode');
      if (raw == null || raw.trim().isEmpty) return null;
      return raw.trim();
    } on MissingPluginException {
      return null;
    } on PlatformException {
      rethrow;
    } catch (e) {
      logIgnoredError('SystemIntegration.scanQrCode', e);
      return null;
    }
  }

  Future<bool> previewLiveCourseNotification() async {
    if (!_isAndroidNative) return false;
    try {
      final res =
          await _channel.invokeMethod<bool>('previewLiveCourseNotification');
      return res ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }
}
