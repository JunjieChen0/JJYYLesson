import 'week_spec.dart';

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
    this.entry,
  });

  final String semester;
  final String category;
  final String stage;
  final String stageType;

  /// Times exactly as JWC shows them, in Beijing time.
  final String startText;
  final String endText;

  /// Leads to the courses of this round.
  final SelectionEntry? entry;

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

/// The ids JWC needs to open a round and to act in it.
class SelectionEntry {
  const SelectionEntry({
    required this.roundId,
    required this.selectionId,
    required this.category,
  });

  /// `jx0502zbid`, `jx0502id` and `xklb`.
  final String roundId;
  final String selectionId;
  final String category;
}

/// One class of a course, offered in a round or already selected.
class SelectionClass {
  SelectionClass({
    required this.id,
    required this.name,
    required this.code,
    required this.teacher,
    required this.department,
    required this.credits,
    required this.nature,
    required this.weeks,
    required this.times,
    required this.place,
    required this.canAct,
    this.remaining = '',
    this.group = '',
    this.remark = '',
    this.stage = '',
    this.submitFields = const {},
  });

  final String id;
  final String name;
  final String code;
  final String teacher;
  final String department;
  final String credits;
  final String nature;

  /// Lines that belong together by position.
  final List<String> weeks;
  final List<String> times;
  final String place;

  /// Whether JWC offers the button to select, or to drop, this class.
  final bool canAct;

  /// As JWC shows it; empty for selected classes.
  final String remaining;
  final String group;
  final String remark;

  /// The round in which it was selected; empty for offered classes.
  final String stage;

  /// What JWC's own page sends along when selecting this class.
  final Map<String, String> submitFields;

  /// Weeks and times, one line for each meeting.
  List<String> get meetings => weeks.length == times.length
      ? [for (final (i, time) in times.indexed) '${weeks[i]}周 $time']
      : [...times, if (weeks.isNotEmpty) '${weeks.join(' / ')}周'];

  bool get hasUnreadableTime => times.isNotEmpty && _slots == null;

  /// Whether both surely meet at the same time in some week.
  bool conflictsWith(SelectionClass other) =>
      _slots?.any(other._slots?.contains ?? (_) => false) ?? false;

  static final RegExp _time =
      RegExp(r'^星期([一二三四五六日天])\s*[(（](\d+)(?:-(\d+))?小?节[)）]$');

  /// Week, day and period of every lesson, or null if not understood.
  late final Set<(int, int, int)>? _slots = _readSlots();

  Set<(int, int, int)>? _readSlots() {
    if (times.isEmpty || weeks.length != times.length) return null;
    final slots = <(int, int, int)>{};
    for (final (i, time) in times.indexed) {
      final match = _time.firstMatch(time);
      final weekSet = WeekSpec.parse(weeks[i]).weeks;
      if (match == null || weekSet.isEmpty) return null;
      final day = '一二三四五六日'.indexOf(match.group(1)!.replaceAll('天', '日'));
      final first = int.parse(match.group(2)!);
      final last = int.parse(match.group(3) ?? match.group(2)!);
      for (final week in weekSet) {
        for (var period = first; period <= last; period++) {
          slots.add((week, day, period));
        }
      }
    }
    return slots;
  }
}

/// The classes of one round.
class SelectionCourses {
  const SelectionCourses({required this.offered, required this.selected});

  /// Without those already selected.
  final List<SelectionClass> offered;
  final List<SelectionClass> selected;

  double get selectedCredits => selected.fold(
        0,
        (sum, item) => sum + (double.tryParse(item.credits) ?? 0),
      );
}

/// JWC's answer to selecting or dropping a class.
class SelectionReply {
  const SelectionReply({required this.isDone, required this.message});

  final bool isDone;
  final String message;
}

class SelectionOverview {
  const SelectionOverview({required this.rounds, this.notice = ''});

  final List<SelectionRound> rounds;

  /// Message JWC pops up on the page, if any.
  final String notice;
}
