/// NJUST section schedule times and break bands (13 periods/day).
class SectionTime {
  const SectionTime({
    required this.section,
    required this.start,
    required this.end,
    required this.periodGroup,
  });

  final int section;
  final String start;
  final String end;
  final String periodGroup;
}

class ScheduleBreakBand {
  const ScheduleBreakBand({
    required this.afterSection,
    required this.label,
    required this.timeRange,
  });

  final int afterSection;
  final String label;
  final String timeRange;
}

class ScheduleTimeFormat {
  const ScheduleTimeFormat._();

  static const int totalSections = 13;

  static const List<SectionTime> sections = [
    SectionTime(section: 1, start: '08:00', end: '08:45', periodGroup: '上午'),
    SectionTime(section: 2, start: '08:50', end: '09:35', periodGroup: '上午'),
    SectionTime(section: 3, start: '09:40', end: '10:25', periodGroup: '上午'),
    SectionTime(section: 4, start: '10:40', end: '11:25', periodGroup: '上午'),
    SectionTime(section: 5, start: '11:30', end: '12:15', periodGroup: '上午'),
    SectionTime(section: 6, start: '14:00', end: '14:45', periodGroup: '下午'),
    SectionTime(section: 7, start: '14:50', end: '15:35', periodGroup: '下午'),
    SectionTime(section: 8, start: '15:50', end: '16:35', periodGroup: '下午'),
    SectionTime(section: 9, start: '16:40', end: '17:25', periodGroup: '下午'),
    SectionTime(section: 10, start: '17:30', end: '18:15', periodGroup: '下午'),
    SectionTime(section: 11, start: '19:00', end: '19:45', periodGroup: '晚上'),
    SectionTime(section: 12, start: '19:50', end: '20:35', periodGroup: '晚上'),
    SectionTime(section: 13, start: '20:40', end: '21:25', periodGroup: '晚上'),
  ];

  static const List<ScheduleBreakBand> breakBands = [
    ScheduleBreakBand(afterSection: 5, label: '午休', timeRange: '12:15 - 14:00'),
    ScheduleBreakBand(afterSection: 10, label: '晚休', timeRange: '18:15 - 19:00'),
  ];

  static SectionTime sectionAt(int section) {
    final idx = (section - 1).clamp(0, sections.length - 1);
    return sections[idx];
  }

  static String timeRangeFor(int startSection, int endSection) {
    final s = sectionAt(startSection);
    final e = sectionAt(endSection);
    return '${s.start}-${e.end}';
  }

  static (int hour, int minute) parseHm(String hm) {
    final parts = hm.split(':');
    return (int.parse(parts[0]), int.parse(parts[1]));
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
