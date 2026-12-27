import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../data/course_color_sets.dart';
import '../data/schedule_time_format.dart';
import '../l10n/l10n.dart';
import 'schedule_result.dart';

enum ScheduleRowHeightMode {
  /// All periods on one screen; the grid works out the height itself.
  fit('fit', 46.0),
  compact('compact', 46.0),
  standard('standard', 56.0),
  comfortable('comfortable', 66.0);

  const ScheduleRowHeightMode(this.id, this.slotHeight);

  final String id;
  final double slotHeight;

  String get label => switch (this) {
        ScheduleRowHeightMode.fit => appL10n.rowHeightFit,
        ScheduleRowHeightMode.compact => appL10n.rowHeightCompact,
        ScheduleRowHeightMode.standard => appL10n.rowHeightStandard,
        ScheduleRowHeightMode.comfortable => appL10n.rowHeightComfortable,
      };

  static ScheduleRowHeightMode fromId(String? id) {
    for (final mode in values) {
      if (mode.id == id) return mode;
    }
    return AppSettings.defaultRowHeightMode;
  }
}

/// How the app reaches the academic system.
enum NetworkMode {
  /// Directly, or through WebVPN when that does not work.
  auto,
  direct,
  webVpn;

  String get label => switch (this) {
        NetworkMode.auto => appL10n.networkAuto,
        NetworkMode.direct => appL10n.networkDirect,
        NetworkMode.webVpn => appL10n.networkWebVpn,
      };

  String get description => switch (this) {
        NetworkMode.auto => appL10n.networkAutoHint,
        NetworkMode.direct => appL10n.networkDirectHint,
        NetworkMode.webVpn => appL10n.networkWebVpnHint,
      };

  static NetworkMode fromJson(Map<String, dynamic> json) =>
      values.asNameMap()[json['networkMode']] ??
      // Up to 2.4.4 there was only a switch.
      (json['useWebVpn'] == true ? webVpn : auto);
}

/// In-app display language. [system] follows the OS: English when the OS
/// language is English, Simplified Chinese otherwise.
enum AppLanguage {
  system('system', null),
  zh('zh', Locale('zh', 'CN')),
  en('en', Locale('en', 'US'));

  const AppLanguage(this.id, this.locale);

  final String id;
  final Locale? locale;

  static AppLanguage fromId(String? id) {
    for (final lang in values) {
      if (lang.id == id) return lang;
    }
    return AppLanguage.system;
  }
}

/// Persisted UI, semester, and sync preferences for JJYY课表.
class AppSettings {
  static const ScheduleRowHeightMode defaultRowHeightMode =
      ScheduleRowHeightMode.compact;
  static const bool fixedShowWeekend = true;
  static const bool fixedShowNonCurrentWeek = false;
  static const bool fixedShowSectionEndTime = true;
  static const bool fixedFloatingNavBar = true;

  /// The picture shipped with the app, shown until the user picks or clears one.
  static const String defaultBackgroundImage = 'assets/background/default.jpg';
  static const double defaultBackgroundOpacity = 0.8;

  /// Written with the settings since 2.4.4. Older ones hold the former
  /// defaults (follow the system, no picture, vivid colours) where nothing was chosen.
  static const int _defaultsVersion = 1;

  const AppSettings({
    this.themeMode = ThemeMode.light,
    this.language = AppLanguage.system,
    this.colorSetId = CourseColorSets.defaultId,
    this.rowHeightMode = defaultRowHeightMode,
    this.showWeekend = fixedShowWeekend,
    this.showNonCurrentWeek = fixedShowNonCurrentWeek,
    this.showSectionEndTime = fixedShowSectionEndTime,
    this.floatingNavBar = fixedFloatingNavBar,
    this.liquidGlass = true,
    this.backgroundImagePath = defaultBackgroundImage,
    this.backgroundOpacity = defaultBackgroundOpacity,
    this.semesterStartDate,
    this.totalWeeks = 20,
    this.networkMode = NetworkMode.auto,
    this.rememberPassword = true,
    this.proxyBaseUrl = '',
    this.avatarBase64,
    this.courseColorOverrides = const {},
    this.toolOrder = const [],
    this.pinnedCourses = const {},
    this.showAgendaTray = true,
  });

  final ThemeMode themeMode;
  final AppLanguage language;
  final String colorSetId;
  final ScheduleRowHeightMode rowHeightMode;
  final bool showWeekend;
  final bool showNonCurrentWeek;
  final bool showSectionEndTime;
  final bool floatingNavBar;
  final bool liquidGlass;
  final String? backgroundImagePath;
  final double backgroundOpacity;
  final DateTime? semesterStartDate;
  final int totalWeeks;
  final NetworkMode networkMode;
  final bool rememberPassword;
  final String proxyBaseUrl;
  final String? avatarBase64;

  bool get useWebVpn => networkMode == NetworkMode.webVpn;

  /// Map of course name -> hex color override (e.g. "#D1FAE5").
  final Map<String, String> courseColorOverrides;

  /// Cards of the tools page as the user arranged them; empty until then.
  final List<String> toolOrder;

  /// [CourseBlockData.slotKey] of the courses shown on top where several
  /// share a slot of the timetable.
  final Set<String> pinnedCourses;

  /// Whether the timetable shows what is left to do today.
  final bool showAgendaTray;

  static DateTime get defaultSemesterStart =>
      ScheduleResult.fallbackStartForDate(ScheduleTimeFormat.todayBeijing());

  DateTime get effectiveSemesterStart =>
      semesterStartDate ?? defaultSemesterStart;

  /// Decodes persisted base64 avatar bytes, returning null when absent or invalid.
  Uint8List? decodeAvatarBytes() {
    final raw = avatarBase64;
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = base64Decode(raw);
      return decoded.isEmpty ? null : decoded;
    } catch (_) {
      return null;
    }
  }

  AppSettings copyWith({
    ThemeMode? themeMode,
    AppLanguage? language,
    String? colorSetId,
    ScheduleRowHeightMode? rowHeightMode,
    bool? showWeekend,
    bool? showNonCurrentWeek,
    bool? showSectionEndTime,
    bool? floatingNavBar,
    bool? liquidGlass,
    String? backgroundImagePath,
    bool clearBackgroundImage = false,
    double? backgroundOpacity,
    DateTime? semesterStartDate,
    bool clearSemesterStartDate = false,
    int? totalWeeks,
    NetworkMode? networkMode,
    bool? rememberPassword,
    String? proxyBaseUrl,
    String? avatarBase64,
    bool clearAvatar = false,
    Map<String, String>? courseColorOverrides,
    List<String>? toolOrder,
    Set<String>? pinnedCourses,
    bool? showAgendaTray,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
      colorSetId: colorSetId ?? this.colorSetId,
      rowHeightMode: rowHeightMode ?? this.rowHeightMode,
      showWeekend: fixedShowWeekend,
      showNonCurrentWeek: fixedShowNonCurrentWeek,
      showSectionEndTime: fixedShowSectionEndTime,
      floatingNavBar: fixedFloatingNavBar,
      liquidGlass: liquidGlass ?? this.liquidGlass,
      backgroundImagePath: clearBackgroundImage
          ? null
          : (backgroundImagePath ?? this.backgroundImagePath),
      backgroundOpacity: backgroundOpacity ?? this.backgroundOpacity,
      semesterStartDate: clearSemesterStartDate
          ? null
          : (semesterStartDate ?? this.semesterStartDate),
      totalWeeks: totalWeeks ?? this.totalWeeks,
      networkMode: networkMode ?? this.networkMode,
      rememberPassword: rememberPassword ?? this.rememberPassword,
      proxyBaseUrl: proxyBaseUrl ?? this.proxyBaseUrl,
      avatarBase64: clearAvatar ? null : (avatarBase64 ?? this.avatarBase64),
      courseColorOverrides: courseColorOverrides ?? this.courseColorOverrides,
      toolOrder: toolOrder ?? this.toolOrder,
      pinnedCourses: pinnedCourses ?? this.pinnedCourses,
      showAgendaTray: showAgendaTray ?? this.showAgendaTray,
    );
  }

  Map<String, dynamic> toJson() => {
        'defaultsVersion': _defaultsVersion,
        'themeMode': themeMode.name,
        'language': language.id,
        'colorSetId': colorSetId,
        'rowHeightMode': rowHeightMode.id,
        'showWeekend': fixedShowWeekend,
        'showNonCurrentWeek': fixedShowNonCurrentWeek,
        'showSectionEndTime': fixedShowSectionEndTime,
        'floatingNavBar': fixedFloatingNavBar,
        'liquidGlass': liquidGlass,
        'backgroundImagePath': backgroundImagePath,
        'backgroundOpacity': backgroundOpacity,
        'semesterStartDate': semesterStartDate == null
            ? null
            : ScheduleTimeFormat.formatBeijingDateIso(semesterStartDate!),
        'totalWeeks': totalWeeks,
        'networkMode': networkMode.name,
        // For versions up to 2.4.4, which may read a backup of this one.
        'useWebVpn': useWebVpn,
        'rememberPassword': rememberPassword,
        'proxyBaseUrl': proxyBaseUrl,
        'avatarBase64': avatarBase64,
        'courseColorOverrides': courseColorOverrides,
        'toolOrder': toolOrder,
        'pinnedCourses': pinnedCourses.toList(),
        'showAgendaTray': showAgendaTray,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final hasOldDefaults = json['defaultsVersion'] == null;
    final savedTheme = ThemeMode.values.firstWhere(
      (e) => e.name == json['themeMode'],
      orElse: () => ThemeMode.light,
    );
    final theme = hasOldDefaults && savedTheme == ThemeMode.system
        ? ThemeMode.light
        : savedTheme;
    final savedColorSet = json['colorSetId'] as String?;
    final savedBackground = json['backgroundImagePath'] as String?;
    final usesNewBackground = hasOldDefaults && savedBackground == null;
    final rawOverrides = json['courseColorOverrides'];
    final overrides = <String, String>{};
    if (rawOverrides is Map<String, dynamic>) {
      for (final entry in rawOverrides.entries) {
        overrides[entry.key] = entry.value.toString();
      }
    }
    return AppSettings(
      themeMode: theme,
      language: AppLanguage.fromId(json['language'] as String?),
      colorSetId: savedColorSet == null ||
              hasOldDefaults && savedColorSet == 'vivid'
          ? CourseColorSets.defaultId
          : savedColorSet,
      // Versions that saved another value back then did not apply it.
      rowHeightMode: hasOldDefaults
          ? defaultRowHeightMode
          : ScheduleRowHeightMode.fromId(json['rowHeightMode'] as String?),
      showWeekend: fixedShowWeekend,
      showNonCurrentWeek: fixedShowNonCurrentWeek,
      showSectionEndTime: fixedShowSectionEndTime,
      floatingNavBar: fixedFloatingNavBar,
      liquidGlass: (json['liquidGlass'] as bool?) ?? true,
      backgroundImagePath:
          usesNewBackground ? defaultBackgroundImage : savedBackground,
      backgroundOpacity: usesNewBackground
          ? defaultBackgroundOpacity
          : ((json['backgroundOpacity'] as num?) ?? defaultBackgroundOpacity)
              .toDouble()
              .clamp(0.05, 0.8),
      semesterStartDate: json['semesterStartDate'] != null
          ? ScheduleTimeFormat.parseBeijingDate(
              json['semesterStartDate'].toString(),
            )
          : null,
      totalWeeks: ((json['totalWeeks'] as num?) ?? 20).toInt().clamp(1, 30),
      networkMode: NetworkMode.fromJson(json),
      rememberPassword: (json['rememberPassword'] as bool?) ?? true,
      proxyBaseUrl: (json['proxyBaseUrl'] as String?) ?? '',
      avatarBase64: json['avatarBase64'] as String?,
      courseColorOverrides: overrides,
      toolOrder: [
        if (json['toolOrder'] case final List<dynamic> order)
          ...order.whereType<String>(),
      ],
      pinnedCourses: {
        if (json['pinnedCourses'] case final List<dynamic> pinned)
          ...pinned.whereType<String>(),
      },
      showAgendaTray: json['showAgendaTray'] as bool? ?? true,
    );
  }
}
