import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/course_color_sets.dart';

enum ScheduleRowHeightMode {
  compact('compact', '紧凑', 46.0),
  standard('standard', '标准', 56.0),
  comfortable('comfortable', '宽松', 66.0);

  const ScheduleRowHeightMode(this.id, this.label, this.slotHeight);

  final String id;
  final String label;
  final double slotHeight;

  static ScheduleRowHeightMode fromId(String? id) {
    for (final mode in values) {
      if (mode.id == id) return mode;
    }
    return ScheduleRowHeightMode.standard;
  }
}

/// Persisted UI, semester, and sync preferences for JJYY课表.
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.colorSetId = CourseColorSets.defaultId,
    this.rowHeightMode = ScheduleRowHeightMode.standard,
    this.showWeekend = true,
    this.showNonCurrentWeek = false,
    this.showSectionEndTime = false,
    this.floatingNavBar = true,
    this.backgroundImagePath,
    this.backgroundOpacity = 0.22,
    this.semesterStartDate,
    this.totalWeeks = 20,
    this.useWebVpn = false,
    this.proxyBaseUrl = '',
    this.avatarBase64,
    this.courseColorOverrides = const {},
  });

  final ThemeMode themeMode;
  final String colorSetId;
  final ScheduleRowHeightMode rowHeightMode;
  final bool showWeekend;
  final bool showNonCurrentWeek;
  final bool showSectionEndTime;
  final bool floatingNavBar;
  final String? backgroundImagePath;
  final double backgroundOpacity;
  final DateTime? semesterStartDate;
  final int totalWeeks;
  final bool useWebVpn;
  final String proxyBaseUrl;
  final String? avatarBase64;

  /// Map of course name -> hex color override (e.g. "#D1FAE5").
  final Map<String, String> courseColorOverrides;

  static final DateTime defaultSemesterStart = DateTime(2026, 2, 23);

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
    String? colorSetId,
    ScheduleRowHeightMode? rowHeightMode,
    bool? showWeekend,
    bool? showNonCurrentWeek,
    bool? showSectionEndTime,
    bool? floatingNavBar,
    String? backgroundImagePath,
    bool clearBackgroundImage = false,
    double? backgroundOpacity,
    DateTime? semesterStartDate,
    bool clearSemesterStartDate = false,
    int? totalWeeks,
    bool? useWebVpn,
    String? proxyBaseUrl,
    String? avatarBase64,
    bool clearAvatar = false,
    Map<String, String>? courseColorOverrides,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      colorSetId: colorSetId ?? this.colorSetId,
      rowHeightMode: rowHeightMode ?? this.rowHeightMode,
      showWeekend: showWeekend ?? this.showWeekend,
      showNonCurrentWeek: showNonCurrentWeek ?? this.showNonCurrentWeek,
      showSectionEndTime: showSectionEndTime ?? this.showSectionEndTime,
      floatingNavBar: floatingNavBar ?? this.floatingNavBar,
      backgroundImagePath: clearBackgroundImage
          ? null
          : (backgroundImagePath ?? this.backgroundImagePath),
      backgroundOpacity: backgroundOpacity ?? this.backgroundOpacity,
      semesterStartDate: clearSemesterStartDate
          ? null
          : (semesterStartDate ?? this.semesterStartDate),
      totalWeeks: totalWeeks ?? this.totalWeeks,
      useWebVpn: useWebVpn ?? this.useWebVpn,
      proxyBaseUrl: proxyBaseUrl ?? this.proxyBaseUrl,
      avatarBase64: clearAvatar ? null : (avatarBase64 ?? this.avatarBase64),
      courseColorOverrides: courseColorOverrides ?? this.courseColorOverrides,
    );
  }

  Map<String, dynamic> toJson() => {
        'themeMode': themeMode.name,
        'colorSetId': colorSetId,
        'rowHeightMode': rowHeightMode.id,
        'showWeekend': showWeekend,
        'showNonCurrentWeek': showNonCurrentWeek,
        'showSectionEndTime': showSectionEndTime,
        'floatingNavBar': floatingNavBar,
        'backgroundImagePath': backgroundImagePath,
        'backgroundOpacity': backgroundOpacity,
        'semesterStartDate': semesterStartDate?.toIso8601String(),
        'totalWeeks': totalWeeks,
        'useWebVpn': useWebVpn,
        'proxyBaseUrl': proxyBaseUrl,
        'avatarBase64': avatarBase64,
        'courseColorOverrides': courseColorOverrides,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final themeName = (json['themeMode'] as String?) ?? 'system';
    final theme = ThemeMode.values.firstWhere(
      (e) => e.name == themeName,
      orElse: () => ThemeMode.system,
    );
    final rawOverrides = json['courseColorOverrides'];
    final overrides = <String, String>{};
    if (rawOverrides is Map<String, dynamic>) {
      for (final entry in rawOverrides.entries) {
        overrides[entry.key] = entry.value.toString();
      }
    }
    return AppSettings(
      themeMode: theme,
      colorSetId:
          (json['colorSetId'] as String?) ?? CourseColorSets.defaultId,
      rowHeightMode:
          ScheduleRowHeightMode.fromId(json['rowHeightMode'] as String?),
      showWeekend: (json['showWeekend'] as bool?) ?? true,
      showNonCurrentWeek: (json['showNonCurrentWeek'] as bool?) ?? false,
      showSectionEndTime: (json['showSectionEndTime'] as bool?) ?? false,
      floatingNavBar: (json['floatingNavBar'] as bool?) ?? true,
      backgroundImagePath: json['backgroundImagePath'] as String?,
      backgroundOpacity:
          ((json['backgroundOpacity'] as num?) ?? 0.22).toDouble().clamp(0.05, 0.8),
      semesterStartDate: json['semesterStartDate'] != null
          ? DateTime.tryParse(json['semesterStartDate'].toString())
          : null,
      totalWeeks: ((json['totalWeeks'] as num?) ?? 20).toInt().clamp(1, 30),
      useWebVpn: (json['useWebVpn'] as bool?) ?? false,
      proxyBaseUrl: (json['proxyBaseUrl'] as String?) ?? '',
      avatarBase64: json['avatarBase64'] as String?,
      courseColorOverrides: overrides,
    );
  }
}
