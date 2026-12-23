enum SelectionRoundStatus { upcoming, open, ended, unknown }

/// One entry of the round list on JWC's course selection page.
class SelectionRound {
  const SelectionRound({
    required this.semester,
    required this.category,
    required this.stage,
    required this.stageType,
    required this.startText,
    required this.endText,
  });

  final String semester;
  final String category;
  final String stage;
  final String stageType;

  /// Times exactly as JWC shows them, in Beijing time.
  final String startText;
  final String endText;

  /// [now] is any instant; unreadable times give [SelectionRoundStatus.unknown].
  SelectionRoundStatus statusAt(DateTime now) {
    final start = _parse(startText, isEnd: false);
    final end = _parse(endText, isEnd: true);
    if (start == null || end == null) return SelectionRoundStatus.unknown;
    if (now.isBefore(start)) return SelectionRoundStatus.upcoming;
    return now.isBefore(end)
        ? SelectionRoundStatus.open
        : SelectionRoundStatus.ended;
  }

  static final RegExp _time = RegExp(
    r'^(\d{4})-(\d{1,2})-(\d{1,2})(?:[ T]+(\d{1,2}):(\d{1,2})(?::(\d{1,2}))?.*)?$',
  );

  /// An end given as a bare date lasts until midnight.
  static DateTime? _parse(String text, {required bool isEnd}) {
    final match = _time.firstMatch(text.trim());
    if (match == null) return null;
    int part(int group) => int.parse(match.group(group) ?? '0');
    final isWholeDay = isEnd && match.group(4) == null;
    return DateTime.utc(
      part(1),
      part(2),
      part(3) + (isWholeDay ? 1 : 0),
      part(4),
      part(5),
      part(6),
    ).subtract(const Duration(hours: 8));
  }
}

class SelectionOverview {
  const SelectionOverview({required this.rounds, this.notice = ''});

  final List<SelectionRound> rounds;

  /// Message JWC pops up on the page, if any.
  final String notice;
}
