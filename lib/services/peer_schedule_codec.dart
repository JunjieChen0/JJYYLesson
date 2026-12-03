import 'dart:convert';

import 'package:archive/archive.dart';

import '../data/schedule_time_format.dart';
import '../models/course_adjustment.dart';
import '../models/course_block_data.dart';
import '../models/week_spec.dart';

/// Represents one recurring busy or course slot shared by a classmate.
class PeerBusySlot {
  PeerBusySlot({
    required this.weekday,
    required this.startSection,
    required this.endSection,
    required this.weekExpr,
    this.courseName = '',
    this.classroom = '',
  }) : _parsedWeekSpec = WeekSpec.parse(weekExpr, maxWeek: 30);

  final int weekday;
  final int startSection;
  final int endSection;
  final String weekExpr;
  final String courseName;
  final String classroom;
  final WeekSpec _parsedWeekSpec;

  bool activeInWeek(int week) => _parsedWeekSpec.containsWeek(week);

  bool occupies({
    required int week,
    required int weekday,
    required int section,
  }) {
    if (this.weekday != weekday) return false;
    if (!activeInWeek(week)) return false;
    return section >= startSection && section <= endSection;
  }

  Map<String, dynamic> toCompactJson() => {
        'w': weekday,
        's': startSection,
        'e': endSection,
        'wk': weekExpr,
        if (courseName.isNotEmpty) 'n': courseName,
        if (classroom.isNotEmpty) 'r': classroom,
      };

  factory PeerBusySlot.fromCompactJson(Map<String, dynamic> json) {
    final w = (json['w'] as num?)?.toInt() ?? 1;
    final s = (json['s'] as num?)?.toInt() ?? 1;
    final e = (json['e'] as num?)?.toInt() ?? s;
    final lo = s <= e ? s : e;
    final hi = s <= e ? e : s;
    return PeerBusySlot(
      weekday: w.clamp(1, 7),
      startSection: lo.clamp(1, ScheduleTimeFormat.maxSection),
      endSection: hi.clamp(1, ScheduleTimeFormat.maxSection),
      weekExpr: (json['wk'] ?? '').toString().trim(),
      courseName: (json['n'] ?? '').toString().trim(),
      classroom: (json['r'] ?? '').toString().trim(),
    );
  }
}

/// Decoded and persisted friend timetable profile for joint free-time matching.
class PeerScheduleProfile {
  const PeerScheduleProfile({
    required this.id,
    required this.nickname,
    this.semester = '',
    this.privacyOnly = false,
    required this.slots,
    this.enabled = true,
    required this.importedAt,
  });

  final String id;
  final String nickname;
  final String semester;
  final bool privacyOnly;
  final List<PeerBusySlot> slots;
  final bool enabled;
  final DateTime importedAt;

  PeerScheduleProfile copyWith({
    String? nickname,
    bool? enabled,
  }) {
    return PeerScheduleProfile(
      id: id,
      nickname: nickname ?? this.nickname,
      semester: semester,
      privacyOnly: privacyOnly,
      slots: slots,
      enabled: enabled ?? this.enabled,
      importedAt: importedAt,
    );
  }

  List<PeerBusySlot> busyAt({
    required int week,
    required int weekday,
    required int section,
  }) {
    final matched = <PeerBusySlot>[];
    for (final slot in slots) {
      if (slot.occupies(week: week, weekday: weekday, section: section)) {
        matched.add(slot);
      }
    }
    return matched;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nickname': nickname,
        'semester': semester,
        'privacyOnly': privacyOnly,
        'slots': slots.map((s) => s.toCompactJson()).toList(),
        'enabled': enabled,
        'importedAt': importedAt.toIso8601String(),
      };

  factory PeerScheduleProfile.fromJson(Map<String, dynamic> json) {
    final rawSlots = (json['slots'] as List<dynamic>?)
            ?.whereType<Map>()
            .map((e) => PeerBusySlot.fromCompactJson(Map<String, dynamic>.from(e)))
            .toList() ??
        const <PeerBusySlot>[];
    return PeerScheduleProfile(
      id: (json['id'] ?? '').toString(),
      nickname: (json['nickname'] ?? '好友').toString(),
      semester: (json['semester'] ?? '').toString(),
      privacyOnly: json['privacyOnly'] == true,
      slots: rawSlots,
      enabled: json['enabled'] != false,
      importedAt: DateTime.tryParse((json['importedAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

/// Encodes and decodes compact `JJYY-PEER-v1:` friend schedule sharing tokens.
class PeerScheduleCodec {
  const PeerScheduleCodec._();

  static const String tokenPrefix = 'JJYY-PEER-v1:';
  static const String tokenPrefixV2 = 'JJYY-PEER-v2:';
  static const int maxTokenInputLength = 32768;
  static const int maxCompressedBytes = 8192;
  static const int maxDecompressedBytes = 65536;
  static const int maxDecodedSlots = 250;
  static const String prefsStorageKey = 'jjyy_peer_schedules_v1';

  /// Builds a local [PeerScheduleProfile] snapshot from the user's current schedule.
  static PeerScheduleProfile buildSelfProfile({
    String nickname = '我',
    required String semester,
    required List<CourseBlockData> baseCourses,
    List<CourseAdjustment> adjustments = const [],
    int totalWeeks = 20,
    bool privacyOnly = false,
  }) {
    final slots = _compileMergedSlots(
      baseCourses: baseCourses,
      adjustments: adjustments,
      totalWeeks: totalWeeks,
      privacyOnly: privacyOnly,
    );
    return PeerScheduleProfile(
      id: 'self',
      nickname: nickname,
      semester: semester,
      privacyOnly: privacyOnly,
      slots: slots,
      enabled: true,
      importedAt: DateTime.now(),
    );
  }

  /// Compresses resolved weekly slots into a shareable `JJYY-PEER-v1:` token.
  static String encodeFromSchedule({
    required String nickname,
    required String semester,
    required List<CourseBlockData> baseCourses,
    List<CourseAdjustment> adjustments = const [],
    int totalWeeks = 20,
    bool privacyOnly = false,
  }) {
    final cleanNickname = nickname.trim().isEmpty ? '同学' : nickname.trim();
    final slots = _compileMergedSlots(
      baseCourses: baseCourses,
      adjustments: adjustments,
      totalWeeks: totalWeeks,
      privacyOnly: privacyOnly,
    );
    final payload = <String, dynamic>{
      'v': 1,
      'nn': cleanNickname,
      'sem': semester.trim(),
      'priv': privacyOnly ? 1 : 0,
      'slots': slots.map((s) => s.toCompactJson()).toList(),
    };
    final jsonBytes = utf8.encode(jsonEncode(payload));
    final compressed = GZipEncoder().encode(jsonBytes);
    final b64 = base64Url.encode(compressed).replaceAll('=', '');
    return '$tokenPrefix$b64';
  }

  /// Generates an ultra-compact `JJYY-PEER-v2:` QR-friendly token using week bitmasks + zlib.
  static String encodeCompactV2({
    required String nickname,
    required String semester,
    required List<CourseBlockData> baseCourses,
    List<CourseAdjustment> adjustments = const [],
    int totalWeeks = 20,
    bool privacyOnly = true,
  }) {
    final cleanNickname = nickname.trim().isEmpty ? '同学' : nickname.trim();
    final slots = _compileMergedSlots(
      baseCourses: baseCourses,
      adjustments: adjustments,
      totalWeeks: totalWeeks,
      privacyOnly: privacyOnly,
    );

    final compactList = <List<dynamic>>[];
    for (final slot in slots) {
      final parsedWeeks = WeekSpec.parse(slot.weekExpr).weeks;
      var mask = 0;
      for (final w in parsedWeeks) {
        if (w >= 1 && w <= 30) {
          mask |= 1 << (w - 1);
        }
      }
      if (privacyOnly) {
        compactList.add([slot.weekday, slot.startSection, slot.endSection, mask]);
      } else {
        compactList.add([
          slot.weekday,
          slot.startSection,
          slot.endSection,
          mask,
          slot.courseName,
          slot.classroom,
        ]);
      }
    }

    final payload = <String, dynamic>{
      'v': 2,
      'n': cleanNickname,
      's': semester.trim(),
      'p': privacyOnly ? 1 : 0,
      'a': compactList,
    };
    final jsonBytes = utf8.encode(jsonEncode(payload));
    final compressed = ZLibEncoder().encode(jsonBytes);
    final b64 = base64Url.encode(compressed).replaceAll('=', '');
    return '$tokenPrefixV2$b64';
  }

  static String formatShareMessage({
    required String nickname,
    required String token,
    required bool privacyOnly,
  }) {
    final cleanName = nickname.trim().isEmpty ? '好友' : nickname.trim();
    final kindLabel = privacyOnly ? '忙闲时段（已隐藏课名）' : '课表';
    return '【JJYY课表】$cleanName 的$kindLabel对比口令，复制整段打开「功能 → 好友空闲对比」即可导入：\n$token';
  }

  /// Extracts and decodes either `JJYY-PEER-v2:` (QR compact) or `JJYY-PEER-v1:` token.
  static PeerScheduleProfile decode(String rawInput) {
    if (rawInput.length > maxTokenInputLength) {
      throw const FormatException('口令文本过长，已拒绝解析');
    }
    final v2Match =
        RegExp(r'JJYY-PEER-v2:([A-Za-z0-9_\-=]+)').firstMatch(rawInput);
    if (v2Match != null) {
      return _decodeV2(v2Match.group(1)!);
    }

    final match =
        RegExp(r'JJYY-PEER-v1:([A-Za-z0-9_\-=]+)').firstMatch(rawInput);
    if (match == null) {
      throw const FormatException('未识别到有效的 JJYY-PEER-v1 / v2 课表口令');
    }
    var b64 = match.group(1)!;
    final rem = b64.length % 4;
    if (rem > 0) {
      b64 = b64.padRight(b64.length + (4 - rem), '=');
    }

    final List<int> rawBytes;
    try {
      rawBytes = base64Url.decode(b64);
    } catch (_) {
      throw const FormatException('口令编码损坏，请重新完整复制');
    }
    if (rawBytes.length > maxCompressedBytes) {
      throw const FormatException('口令数据体积异常，已拒绝解压');
    }

    final List<int> decodedBytes;
    try {
      decodedBytes = GZipDecoder().decodeBytes(rawBytes);
    } catch (_) {
      throw const FormatException('口令解压失败，请确认粘贴完整');
    }
    if (decodedBytes.length > maxDecompressedBytes) {
      throw const FormatException('口令解压后体积超限，已拒绝解析');
    }

    final dynamic parsed;
    try {
      parsed = jsonDecode(utf8.decode(decodedBytes));
    } catch (_) {
      throw const FormatException('口令内容格式异常');
    }
    if (parsed is! Map) {
      throw const FormatException('口令结构无效');
    }

    final map = Map<String, dynamic>.from(parsed);
    final version = (map['v'] as num?)?.toInt() ?? 0;
    if (version != 1) {
      throw FormatException('不支持的口令版本 v$version');
    }

    final nickname = (map['nn'] ?? '').toString().trim();
    final semester = (map['sem'] ?? '').toString().trim();
    final privacyOnly = map['priv'] == 1 || map['priv'] == true;
    final rawSlots = map['slots'];
    if (rawSlots is! List) {
      throw const FormatException('口令缺少时段列表');
    }

    final slots = <PeerBusySlot>[];
    for (final item in rawSlots.take(maxDecodedSlots)) {
      if (item is! Map) continue;
      final slotMap = Map<String, dynamic>.from(item);
      slots.add(
        PeerBusySlot.fromCompactJson(
          privacyOnly
              ? {
                  ...slotMap,
                  'n': '',
                  'r': '',
                }
              : slotMap,
        ),
      );
    }

    final now = DateTime.now();
    return PeerScheduleProfile(
      id: 'peer_${now.microsecondsSinceEpoch}',
      nickname: nickname.isEmpty ? '好友' : nickname,
      semester: semester,
      privacyOnly: privacyOnly,
      slots: slots,
      enabled: true,
      importedAt: now,
    );
  }

  static PeerScheduleProfile _decodeV2(String rawB64) {
    var b64 = rawB64;
    final rem = b64.length % 4;
    if (rem > 0) {
      b64 = b64.padRight(b64.length + (4 - rem), '=');
    }
    final List<int> rawBytes;
    try {
      rawBytes = base64Url.decode(b64);
    } catch (_) {
      throw const FormatException('v2 二维码编码损坏，请重新扫码');
    }
    if (rawBytes.length > maxCompressedBytes) {
      throw const FormatException('v2 二维码体积异常，已拒绝解压');
    }
    final List<int> decodedBytes;
    try {
      decodedBytes = ZLibDecoder().decodeBytes(rawBytes);
    } catch (_) {
      throw const FormatException('v2 口令解压失败');
    }
    if (decodedBytes.length > maxDecompressedBytes) {
      throw const FormatException('v2 口令解压后体积超限，已拒绝解析');
    }
    final dynamic parsed;
    try {
      parsed = jsonDecode(utf8.decode(decodedBytes));
    } catch (_) {
      throw const FormatException('v2 口令格式异常');
    }
    if (parsed is! Map) {
      throw const FormatException('v2 口令结构无效');
    }
    final map = Map<String, dynamic>.from(parsed);
    final nickname = (map['n'] ?? '').toString().trim();
    final semester = (map['s'] ?? '').toString().trim();
    final privacyOnly = map['p'] == 1 || map['p'] == true;
    final rawSlots = map['a'];
    if (rawSlots is! List) {
      throw const FormatException('v2 口令缺少时段数组');
    }

    final slots = <PeerBusySlot>[];
    for (final item in rawSlots.take(maxDecodedSlots)) {
      if (item is! List || item.length < 4) continue;
      final wd = ((item[0] as num?)?.toInt() ?? 1).clamp(1, 7);
      final st = ((item[1] as num?)?.toInt() ?? 1)
          .clamp(1, ScheduleTimeFormat.maxSection);
      final en = ((item[2] as num?)?.toInt() ?? st)
          .clamp(st, ScheduleTimeFormat.maxSection);
      final mask = (item[3] as num?)?.toInt() ?? 0;
      final weeks = <int>[
        for (var w = 1; w <= 30; w++)
          if ((mask & (1 << (w - 1))) != 0) w,
      ];
      final weekExpr = WeekSpec.fromWeeks(weeks).formatCompact();
      final name =
          (!privacyOnly && item.length > 4) ? item[4].toString().trim() : '';
      final room =
          (!privacyOnly && item.length > 5) ? item[5].toString().trim() : '';
      slots.add(
        PeerBusySlot(
          weekday: wd,
          startSection: st,
          endSection: en,
          weekExpr: weekExpr,
          courseName: name,
          classroom: room,
        ),
      );
    }

    final now = DateTime.now();
    return PeerScheduleProfile(
      id: 'peer_${now.microsecondsSinceEpoch}',
      nickname: nickname.isEmpty ? '好友' : nickname,
      semester: semester,
      privacyOnly: privacyOnly,
      slots: slots,
      enabled: true,
      importedAt: now,
    );
  }

  /// Finds all 5 big-section periods where every active participant is free.
  static List<({int weekday, BigSectionPeriod period})>
      findAllFreeBigSections({
    required int week,
    required List<PeerScheduleProfile> activeProfiles,
    List<int> weekdays = const [1, 2, 3, 4, 5, 6, 7],
  }) {
    final results = <({int weekday, BigSectionPeriod period})>[];
    if (activeProfiles.isEmpty) return results;

    for (final weekday in weekdays) {
      for (final period in ScheduleTimeFormat.bigSections) {
        var allFree = true;
        for (var sec = period.startSection; sec <= period.endSection; sec++) {
          for (final profile in activeProfiles) {
            if (profile.busyAt(week: week, weekday: weekday, section: sec).isNotEmpty) {
              allFree = false;
              break;
            }
          }
          if (!allFree) break;
        }
        if (allFree) {
          results.add((weekday: weekday, period: period));
        }
      }
    }
    return results;
  }

  static List<PeerBusySlot> _compileMergedSlots({
    required List<CourseBlockData> baseCourses,
    required List<CourseAdjustment> adjustments,
    required int totalWeeks,
    required bool privacyOnly,
  }) {
    final clampedWeeks = totalWeeks.clamp(1, 30);
    final groupedWeeks = <String, Set<int>>{};
    final templates = <String, _SlotTemplate>{};

    for (var w = 1; w <= clampedWeeks; w++) {
      final resolved = CourseAdjustmentResolver.resolveForWeek(
        baseCourses: baseCourses,
        adjustments: adjustments,
        week: w,
      );
      for (final c in resolved) {
        final name = privacyOnly ? '' : c.name.trim();
        final room = privacyOnly ? '' : c.classroom.trim();
        final key = '${c.weekday}|${c.startSection}|${c.endSection}|$name|$room';
        groupedWeeks.putIfAbsent(key, () => <int>{}).add(w);
        templates.putIfAbsent(
          key,
          () => _SlotTemplate(
            weekday: c.weekday,
            startSection: c.startSection,
            endSection: c.endSection,
            courseName: name,
            classroom: room,
          ),
        );
      }
    }

    final result = <PeerBusySlot>[];
    for (final entry in templates.entries) {
      final t = entry.value;
      final weeks = groupedWeeks[entry.key]!;
      final spec = WeekSpec.fromWeeks(weeks);
      result.add(
        PeerBusySlot(
          weekday: t.weekday,
          startSection: t.startSection,
          endSection: t.endSection,
          weekExpr: spec.formatCompact(),
          courseName: t.courseName,
          classroom: t.classroom,
        ),
      );
    }

    result.sort((a, b) {
      final wd = a.weekday.compareTo(b.weekday);
      if (wd != 0) return wd;
      return a.startSection.compareTo(b.startSection);
    });
    return result;
  }
}

class _SlotTemplate {
  const _SlotTemplate({
    required this.weekday,
    required this.startSection,
    required this.endSection,
    required this.courseName,
    required this.classroom,
  });

  final int weekday;
  final int startSection;
  final int endSection;
  final String courseName;
  final String classroom;
}
