/// Parses and evaluates teaching-week expressions such as:
/// - "1-16(周)"
/// - "1-16周(单)" / "2-16(双周)"
/// - "1-5,7-12(周)"
/// - "1-8单,9-16双"
class WeekSpec {
  const WeekSpec({
    required this.weeks,
    required this.rawText,
  });

  final Set<int> weeks;
  final String rawText;

  bool containsWeek(int week) => weeks.contains(week);

  bool get isEmpty => weeks.isEmpty;

  factory WeekSpec.parse(String input, {int maxWeek = 25}) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return const WeekSpec(weeks: {}, rawText: '');
    }

    // Strip section suffix like "[01-02节]" or "(01-02节)" if attached.
    var cleaned = trimmed
        .replaceAll(RegExp(r'\[[^\]]*节[^\]]*\]'), '')
        .replaceAll(RegExp(r'[（(][^）)]*节[^）)]*[)）]'), '')
        .trim();

    // Detect global odd/even modifier like "1-16(单周)", "1-16[单周]", or "1-16周(双)".
    final globalOdd = RegExp(r'[（(\[]\s*单周?\s*[)）\]]|单周$').hasMatch(cleaned);
    final globalEven = RegExp(r'[（(\[]\s*双周?\s*[)）\]]|双周$').hasMatch(cleaned);

    cleaned = cleaned
        .replaceAll(RegExp(r'[（(\[]\s*(?:单|双|全)?周?\s*[)）\]]'), '')
        .replaceAll(RegExp(r'[\[\]（）()]'), '')
        .replaceAll('周', '')
        .replaceAll('，', ',')
        .replaceAll('、', ',')
        .trim();

    final result = <int>{};
    for (final rawPart in cleaned.split(',')) {
      var part = rawPart.trim();
      if (part.isEmpty) continue;

      final partOdd = globalOdd || part.contains('单');
      final partEven = globalEven || part.contains('双');
      part = part.replaceAll('单', '').replaceAll('双', '').trim();

      final rangeMatch = RegExp(r'^(\d+)\s*[-~到至]\s*(\d+)$').firstMatch(part);
      if (rangeMatch != null) {
        final start = int.parse(rangeMatch.group(1)!).clamp(1, maxWeek);
        final end = int.parse(rangeMatch.group(2)!).clamp(1, maxWeek);
        final lo = start <= end ? start : end;
        final hi = start <= end ? end : start;
        for (var w = lo; w <= hi; w++) {
          if (partOdd && w.isEven) continue;
          if (partEven && w.isOdd) continue;
          result.add(w);
        }
        continue;
      }

      final singleMatch = RegExp(r'^(\d+)$').firstMatch(part);
      if (singleMatch != null) {
        final w = int.parse(singleMatch.group(1)!);
        if (w >= 1 && w <= maxWeek) {
          if (partOdd && w.isEven) continue;
          if (partEven && w.isOdd) continue;
          result.add(w);
        }
      }
    }

    return WeekSpec(
      weeks: Set<int>.unmodifiable(result.toList()..sort()),
      rawText: trimmed,
    );
  }

  factory WeekSpec.fromWeeks(Iterable<int> weekList, {String? rawText}) {
    final sorted = weekList.where((w) => w >= 1).toSet().toList()..sort();
    final spec = WeekSpec(weeks: Set<int>.unmodifiable(sorted), rawText: rawText ?? '');
    return rawText == null
        ? WeekSpec(weeks: spec.weeks, rawText: spec.formatCompact())
        : spec;
  }

  String formatCompact() {
    if (weeks.isEmpty) return rawText;
    final sorted = weeks.toList()..sort();
    final parts = <String>[];
    var start = sorted.first;
    var prev = sorted.first;
    for (var i = 1; i < sorted.length; i++) {
      final cur = sorted[i];
      if (cur == prev + 1) {
        prev = cur;
      } else {
        parts.add(start == prev ? '$start' : '$start-$prev');
        start = cur;
        prev = cur;
      }
    }
    parts.add(start == prev ? '$start' : '$start-$prev');
    return '${parts.join(',')}周';
  }

  Map<String, dynamic> toJson() => {
        'weeks': weeks.toList()..sort(),
        'rawText': rawText,
      };

  factory WeekSpec.fromJson(Map<String, dynamic> json) {
    final raw = (json['rawText'] as String?) ?? '';
    final list = (json['weeks'] as List<dynamic>?)
            ?.map((e) => (e as num).toInt())
            .toList() ??
        const <int>[];
    if (list.isNotEmpty) {
      return WeekSpec.fromWeeks(list, rawText: raw.isEmpty ? null : raw);
    }
    return WeekSpec.parse(raw);
  }

  @override
  bool operator ==(Object other) =>
      other is WeekSpec &&
      other.weeks.length == weeks.length &&
      other.weeks.containsAll(weeks);

  @override
  int get hashCode => Object.hashAll(weeks.toList()..sort());
}
