import 'package:flutter/foundation.dart';

import '../l10n/l10n.dart';

/// NJUST section schedule times, 5 big-section groups, and Beijing Time (UTC+8) utilities.
class SectionTime {
  const SectionTime({
    required this.section,
    required this.bigSection,
    required this.start,
    required this.end,
    required this.periodGroup,
  });

  final int section;
  final int bigSection;
  final String start;
  final String end;
  final String periodGroup;
}

class BigSectionPeriod {
  const BigSectionPeriod({
    required this.index,
    required this.startSection,
    required this.endSection,
  });

  final int index;
  final int startSection;
  final int endSection;

  String get label => switch (index) {
        1 => appL10n.bigSection1,
        2 => appL10n.bigSection2,
        3 => appL10n.bigSection3,
        4 => appL10n.bigSection4,
        _ => appL10n.bigSection5,
      };
}

class ScheduleBreakBand {
  const ScheduleBreakBand({
    required this.afterSection,
    required this.timeRange,
  });

  final int afterSection;
  final String timeRange;

  String get label =>
      afterSection <= 5 ? appL10n.breakNoon : appL10n.breakEvening;
}

class ScheduleTimeFormat {
  const ScheduleTimeFormat._();

  static const int totalSections = 13;
  static const int noonSection = 14;
  static const int maxSection = 14;
  static const Duration beijingOffset = Duration(hours: 8);

  static bool isNoonSection(int section) => section == noonSection;

  static const SectionTime noonSectionTime = SectionTime(
    section: noonSection,
    bigSection: 0,
    start: '12:15',
    end: '14:00',
    periodGroup: '中午',
  );

  static const List<BigSectionPeriod> bigSections = [
    BigSectionPeriod(index: 1, startSection: 1, endSection: 3),
    BigSectionPeriod(index: 2, startSection: 4, endSection: 5),
    BigSectionPeriod(index: 3, startSection: 6, endSection: 7),
    BigSectionPeriod(index: 4, startSection: 8, endSection: 10),
    BigSectionPeriod(index: 5, startSection: 11, endSection: 13),
  ];

  static const List<SectionTime> sections = [
    SectionTime(section: 1, bigSection: 1, start: '08:00', end: '08:45', periodGroup: '上午'),
    SectionTime(section: 2, bigSection: 1, start: '08:50', end: '09:35', periodGroup: '上午'),
    SectionTime(section: 3, bigSection: 1, start: '09:40', end: '10:25', periodGroup: '上午'),
    SectionTime(section: 4, bigSection: 2, start: '10:40', end: '11:25', periodGroup: '上午'),
    SectionTime(section: 5, bigSection: 2, start: '11:30', end: '12:15', periodGroup: '上午'),
    SectionTime(section: 6, bigSection: 3, start: '14:00', end: '14:45', periodGroup: '下午'),
    SectionTime(section: 7, bigSection: 3, start: '14:50', end: '15:35', periodGroup: '下午'),
    SectionTime(section: 8, bigSection: 4, start: '15:50', end: '16:35', periodGroup: '下午'),
    SectionTime(section: 9, bigSection: 4, start: '16:40', end: '17:25', periodGroup: '下午'),
    SectionTime(section: 10, bigSection: 4, start: '17:30', end: '18:15', periodGroup: '下午'),
    SectionTime(section: 11, bigSection: 5, start: '19:00', end: '19:45', periodGroup: '晚上'),
    SectionTime(section: 12, bigSection: 5, start: '19:50', end: '20:35', periodGroup: '晚上'),
    SectionTime(section: 13, bigSection: 5, start: '20:40', end: '21:25', periodGroup: '晚上'),
  ];

  static const List<ScheduleBreakBand> breakBands = [
    ScheduleBreakBand(afterSection: 5, timeRange: '12:15 - 14:00'),
    ScheduleBreakBand(afterSection: 10, timeRange: '18:15 - 19:00'),
  ];

  static SectionTime sectionAt(int section) {
    if (isNoonSection(section)) return noonSectionTime;
    final idx = (section - 1).clamp(0, sections.length - 1);
    return sections[idx];
  }

  static (int startSection, int endSection) bigSectionRange(int bigSection) {
    if (bigSection >= 1 && bigSection <= bigSections.length) {
      final period = bigSections[bigSection - 1];
      return (period.startSection, period.endSection);
    }
    final s = ((bigSection - 1) * 2 + 1).clamp(1, totalSections);
    return (s, (s + 1).clamp(1, totalSections));
  }

  static String? bigSectionLabelForRange(int startSection, int endSection) {
    if (isNoonSection(startSection) && isNoonSection(endSection)) {
      return appL10n.breakNoon;
    }
    final startGroup = sectionAt(startSection).bigSection;
    final endGroup = sectionAt(endSection).bigSection;
    if (startGroup == 0 || startGroup != endGroup) return null;
    return bigSections[startGroup - 1].label;
  }

  static String formatSectionSummary(int startSection, int endSection) {
    if (isNoonSection(startSection) && isNoonSection(endSection)) {
      return appL10n.sectionNoon(noonSection);
    }
    final secPart = startSection == endSection
        ? appL10n.sectionSingle(startSection)
        : appL10n.sectionRange(startSection, endSection);
    final bigLabel = bigSectionLabelForRange(startSection, endSection);
    return bigLabel != null ? '$bigLabel $secPart' : secPart;
  }

  static bool isBigSectionEnd(int section) =>
      section == 3 || section == 5 || section == 7 || section == 10 || section == 13;

  static String timeRangeFor(int startSection, int endSection) {
    final s = sectionAt(startSection);
    final e = sectionAt(endSection);
    return '${s.start}-${e.end}';
  }

  static (int hour, int minute) parseHm(String hm) {
    final parts = hm.split(':');
    return (int.parse(parts[0]), int.parse(parts[1]));
  }

  static DateTime beijingWallClock(
    int year,
    int month,
    int day, [
    int hour = 0,
    int minute = 0,
    int second = 0,
    int millisecond = 0,
  ]) =>
      DateTime(year, month, day, hour, minute, second, millisecond);

  /// Formats [dt] as an explicit `+08:00` Beijing wall-clock ISO-8601 timestamp.
  static String formatBeijingIso(DateTime dt) {
    final w = dt.isUtc ? nowBeijing(dt) : dt;
    final y = w.year.toString().padLeft(4, '0');
    final mo = w.month.toString().padLeft(2, '0');
    final d = w.day.toString().padLeft(2, '0');
    final h = w.hour.toString().padLeft(2, '0');
    final mi = w.minute.toString().padLeft(2, '0');
    final s = w.second.toString().padLeft(2, '0');
    return '$y-$mo-${d}T$h:$mi:$s+08:00';
  }

  /// Formats [dt] as a calendar date `YYYY-MM-DD` in Beijing wall clock.
  static String formatBeijingDateIso(DateTime dt) {
    final w = dt.isUtc ? nowBeijing(dt) : dt;
    final y = w.year.toString().padLeft(4, '0');
    final mo = w.month.toString().padLeft(2, '0');
    final d = w.day.toString().padLeft(2, '0');
    return '$y-$mo-$d';
  }

  /// Parses an ISO timestamp into a Beijing wall-clock [DateTime].
  ///
  /// Strings with an explicit offset (`Z`, `+08:00`, `-05:00`, etc.) are
  /// converted to UTC+8; offsetless legacy strings are treated as Beijing clock.
  static DateTime? parseBeijingWallClock(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (RegExp(r'(?:[zZ]|[+-]\d{2}:?\d{2})$').hasMatch(trimmed)) {
      final parsed = DateTime.tryParse(trimmed);
      return parsed == null ? null : nowBeijing(parsed);
    }
    final m = RegExp(
      r'^(\d{4})-(\d{1,2})-(\d{1,2})(?:[T\s](\d{1,2}):(\d{1,2})(?::(\d{1,2})(?:\.(\d+))?)?)?$',
    ).firstMatch(trimmed);
    if (m != null) {
      final y = int.parse(m.group(1)!);
      final mo = int.parse(m.group(2)!);
      final d = int.parse(m.group(3)!);
      final h = int.tryParse(m.group(4) ?? '') ?? 0;
      final mi = int.tryParse(m.group(5) ?? '') ?? 0;
      final s = int.tryParse(m.group(6) ?? '') ?? 0;
      final msRaw = m.group(7) ?? '';
      final ms = msRaw.isEmpty
          ? 0
          : int.parse(msRaw.padRight(3, '0').substring(0, 3));
      return beijingWallClock(y, mo, d, h, mi, s, ms);
    }
    final fallback = DateTime.tryParse(trimmed);
    if (fallback == null) return null;
    return beijingWallClock(
      fallback.year,
      fallback.month,
      fallback.day,
      fallback.hour,
      fallback.minute,
      fallback.second,
      fallback.millisecond,
    );
  }

  /// Parses a date or timestamp into a midnight Beijing calendar [DateTime].
  static DateTime? parseBeijingDate(String? raw) {
    final dt = parseBeijingWallClock(raw);
    return dt == null ? null : DateTime(dt.year, dt.month, dt.day);
  }

  /// Source of the current time, replaced only by tests.
  @visibleForTesting
  static DateTime Function() systemClock = DateTime.now;

  /// Current (or converted) wall-clock DateTime in Beijing Time (UTC+8).
  static DateTime nowBeijing([DateTime? clock]) {
    final shifted = (clock ?? systemClock()).toUtc().add(beijingOffset);
    return DateTime(
      shifted.year,
      shifted.month,
      shifted.day,
      shifted.hour,
      shifted.minute,
      shifted.second,
      shifted.millisecond,
    );
  }

  static DateTime todayBeijing([DateTime? clock]) {
    final b = nowBeijing(clock);
    return DateTime(b.year, b.month, b.day);
  }

  static DateTime beijingToUtc(DateTime beijingWall) => DateTime.utc(
        beijingWall.year,
        beijingWall.month,
        beijingWall.day,
        beijingWall.hour,
        beijingWall.minute,
        beijingWall.second,
        beijingWall.millisecond,
      ).subtract(beijingOffset);

  static Duration beijingDifference(DateTime toBeijing, DateTime fromBeijing) =>
      beijingToUtc(toBeijing).difference(beijingToUtc(fromBeijing));

  static DateTime sectionClock(
    DateTime dayDate,
    int section, {
    required bool isEnd,
  }) {
    final sec = sectionAt(section);
    final hm = parseHm(isEnd ? sec.end : sec.start);
    return DateTime(dayDate.year, dayDate.month, dayDate.day, hm.$1, hm.$2);
  }

  /// Maps an exam or event clock interval to overlapping 1-based NJUST section indices.
  static (int startSection, int endSection) sectionRangeForClock(
    DateTime start,
    DateTime? end,
  ) {
    final startMin = start.hour * 60 + start.minute;
    final rawEndMin =
        end != null ? (end.hour * 60 + end.minute) : (startMin + 120);
    final endMin = rawEndMin >= startMin + 30 ? rawEndMin : startMin + 30;

    final matched = <int>[];
    for (final sec in sections) {
      final sHm = parseHm(sec.start);
      final eHm = parseHm(sec.end);
      final secStart = sHm.$1 * 60 + sHm.$2;
      final secEnd = eHm.$1 * 60 + eHm.$2;
      if (secStart < endMin && secEnd > startMin) {
        matched.add(sec.section);
      }
    }

    if (matched.isNotEmpty) {
      return (matched.first, matched.last);
    }

    var closestSection = 1;
    var bestDist = 1 << 30;
    for (final sec in sections) {
      final sHm = parseHm(sec.start);
      final eHm = parseHm(sec.end);
      final mid = ((sHm.$1 * 60 + sHm.$2) + (eHm.$1 * 60 + eHm.$2)) ~/ 2;
      final dist = (mid - startMin).abs();
      if (dist < bestDist) {
        bestDist = dist;
        closestSection = sec.section;
      }
    }
    return (closestSection, (closestSection + 1).clamp(1, totalSections));
  }
}
