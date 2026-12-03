import '../models/course_block_data.dart';
import '../models/exam_entry.dart';
import '../models/schedule_result.dart';
import '../models/score_entry.dart';
import '../models/sync_diff_models.dart';

/// Compares consecutive academic sync snapshots cleanly without touching custom items.
class ScheduleDiffService {
  ScheduleDiffService._();

  static String _norm(String raw) => raw.trim().replaceAll(RegExp(r'\s+'), '');

  static String _weeksKey(CourseBlockData c) {
    final weeks = c.weekSpec.weeks;
    if (weeks.isNotEmpty) {
      final sorted = weeks.toList()..sort();
      return sorted.join(',');
    }
    return _norm(c.weekSpec.rawText);
  }

  static String _weeksDisplay(CourseBlockData c) {
    if (c.weekSpec.rawText.trim().isNotEmpty) return c.weekSpec.rawText.trim();
    if (c.weekSpec.weeks.isEmpty) return '';
    return c.weekSpec.formatCompact();
  }

  static String _exactSignature(CourseBlockData c) => [
        _norm(c.name),
        c.weekday,
        c.startSection,
        c.span,
        _norm(c.classroom),
        _weeksKey(c),
        _norm(c.teacher),
      ].join('|');

  static String _slotIdentity(CourseBlockData c) =>
      '${_norm(c.name)}|${c.weekday}|${c.startSection}|${c.span}';

  static bool _isTrustedSource(String source) =>
      source.trim().toLowerCase().startsWith('bkjw');

  /// Computes timetable changes between [previous] and [next] for the same semester.
  ///
  /// Custom courses are ignored, untrusted local/demo imports or empty schedules
  /// produce no diff, and switching semesters produces no cross-semester noise.
  static List<ScheduleChangeItem> diffSchedules({
    required ScheduleResult previous,
    required ScheduleResult next,
  }) {
    if (!_isTrustedSource(previous.source) || !_isTrustedSource(next.source)) {
      return const [];
    }
    final oldList = previous.courses.where((c) => !c.isCustom).toList();
    final newList = next.courses.where((c) => !c.isCustom).toList();
    if (oldList.isEmpty || newList.isEmpty) return const [];
    if (previous.semester.trim().isNotEmpty &&
        next.semester.trim().isNotEmpty &&
        previous.semester.trim() != next.semester.trim()) {
      return const [];
    }

    final unmatchedOld = List<CourseBlockData>.from(oldList);
    final unmatchedNew = List<CourseBlockData>.from(newList);
    final changes = <ScheduleChangeItem>[];

    _stripExactMatches(unmatchedOld, unmatchedNew);
    _matchSameSlotChanges(unmatchedOld, unmatchedNew, changes);
    _matchMovedSlotChanges(unmatchedOld, unmatchedNew, changes);
    _appendRemovalsAndAdditions(unmatchedOld, unmatchedNew, changes);

    changes.sort((a, b) {
      final kindCmp = a.kind.index.compareTo(b.kind.index);
      if (kindCmp != 0) return kindCmp;
      final dayCmp = a.weekday.compareTo(b.weekday);
      if (dayCmp != 0) return dayCmp;
      return a.startSection.compareTo(b.startSection);
    });
    return changes;
  }

  static void _stripExactMatches(
    List<CourseBlockData> unmatchedOld,
    List<CourseBlockData> unmatchedNew,
  ) {
    for (var i = unmatchedOld.length - 1; i >= 0; i--) {
      final sig = _exactSignature(unmatchedOld[i]);
      final matchIdx = unmatchedNew.indexWhere((c) => _exactSignature(c) == sig);
      if (matchIdx != -1) {
        unmatchedOld.removeAt(i);
        unmatchedNew.removeAt(matchIdx);
      }
    }
  }

  static void _matchSameSlotChanges(
    List<CourseBlockData> unmatchedOld,
    List<CourseBlockData> unmatchedNew,
    List<ScheduleChangeItem> changes,
  ) {
    for (var i = unmatchedOld.length - 1; i >= 0; i--) {
      final oldC = unmatchedOld[i];
      final slotId = _slotIdentity(oldC);
      final matchIdx = unmatchedNew.indexWhere((c) => _slotIdentity(c) == slotId);
      if (matchIdx == -1) continue;

      final newC = unmatchedNew.removeAt(matchIdx);
      unmatchedOld.removeAt(i);
      _appendInSlotDiffs(oldC, newC, changes);
    }
  }

  static void _matchMovedSlotChanges(
    List<CourseBlockData> unmatchedOld,
    List<CourseBlockData> unmatchedNew,
    List<ScheduleChangeItem> changes,
  ) {
    for (var i = unmatchedOld.length - 1; i >= 0; i--) {
      final oldC = unmatchedOld[i];
      final normName = _norm(oldC.name);
      var matchIdx = -1;
      if (oldC.courseCode.trim().isNotEmpty) {
        matchIdx = unmatchedNew.indexWhere(
          (c) =>
              _norm(c.name) == normName &&
              _norm(c.courseCode) == _norm(oldC.courseCode),
        );
      }
      if (matchIdx == -1) {
        matchIdx = unmatchedNew.indexWhere((c) => _norm(c.name) == normName);
      }
      if (matchIdx == -1) continue;

      final newC = unmatchedNew.removeAt(matchIdx);
      unmatchedOld.removeAt(i);
      changes.add(
        ScheduleChangeItem(
          kind: ScheduleChangeKind.slotOrTeacherChanged,
          courseName: newC.name,
          courseCode: newC.courseCode,
          weekday: newC.weekday,
          startSection: newC.startSection,
          span: newC.span,
          teacher: newC.teacher,
          room: newC.classroom,
          weeksText: _weeksDisplay(newC),
          oldRoom: oldC.classroom,
          oldWeeksText: _weeksDisplay(oldC),
          oldWeekday: oldC.weekday,
          oldStartSection: oldC.startSection,
          oldSpan: oldC.span,
          oldTeacher: oldC.teacher,
        ),
      );
      if (_weeksKey(oldC) != _weeksKey(newC)) {
        changes.add(
          ScheduleChangeItem(
            kind: ScheduleChangeKind.weeksChanged,
            courseName: newC.name,
            courseCode: newC.courseCode,
            weekday: newC.weekday,
            startSection: newC.startSection,
            span: newC.span,
            teacher: newC.teacher,
            room: newC.classroom,
            weeksText: _weeksDisplay(newC),
            oldWeeksText: _weeksDisplay(oldC),
          ),
        );
      }
    }
  }

  static void _appendRemovalsAndAdditions(
    List<CourseBlockData> unmatchedOld,
    List<CourseBlockData> unmatchedNew,
    List<ScheduleChangeItem> changes,
  ) {
    for (final oldC in unmatchedOld) {
      changes.add(
        ScheduleChangeItem(
          kind: ScheduleChangeKind.removed,
          courseName: oldC.name,
          courseCode: oldC.courseCode,
          weekday: oldC.weekday,
          startSection: oldC.startSection,
          span: oldC.span,
          teacher: oldC.teacher,
          room: oldC.classroom,
          weeksText: _weeksDisplay(oldC),
        ),
      );
    }
    for (final newC in unmatchedNew) {
      changes.add(
        ScheduleChangeItem(
          kind: ScheduleChangeKind.added,
          courseName: newC.name,
          courseCode: newC.courseCode,
          weekday: newC.weekday,
          startSection: newC.startSection,
          span: newC.span,
          teacher: newC.teacher,
          room: newC.classroom,
          weeksText: _weeksDisplay(newC),
        ),
      );
    }
  }

  static void _appendInSlotDiffs(
    CourseBlockData oldC,
    CourseBlockData newC,
    List<ScheduleChangeItem> out,
  ) {
    if (_norm(oldC.classroom) != _norm(newC.classroom)) {
      out.add(
        ScheduleChangeItem(
          kind: ScheduleChangeKind.roomChanged,
          courseName: newC.name,
          courseCode: newC.courseCode,
          weekday: newC.weekday,
          startSection: newC.startSection,
          span: newC.span,
          teacher: newC.teacher,
          room: newC.classroom,
          weeksText: _weeksDisplay(newC),
          oldRoom: oldC.classroom,
        ),
      );
    }
    if (_weeksKey(oldC) != _weeksKey(newC)) {
      out.add(
        ScheduleChangeItem(
          kind: ScheduleChangeKind.weeksChanged,
          courseName: newC.name,
          courseCode: newC.courseCode,
          weekday: newC.weekday,
          startSection: newC.startSection,
          span: newC.span,
          teacher: newC.teacher,
          room: newC.classroom,
          weeksText: _weeksDisplay(newC),
          oldWeeksText: _weeksDisplay(oldC),
        ),
      );
    }
    if (_norm(oldC.teacher) != _norm(newC.teacher)) {
      out.add(
        ScheduleChangeItem(
          kind: ScheduleChangeKind.slotOrTeacherChanged,
          courseName: newC.name,
          courseCode: newC.courseCode,
          weekday: newC.weekday,
          startSection: newC.startSection,
          span: newC.span,
          teacher: newC.teacher,
          room: newC.classroom,
          oldRoom: oldC.classroom,
          weeksText: _weeksDisplay(newC),
          oldTeacher: oldC.teacher,
        ),
      );
    }
  }

  /// Returns newly published or updated grades in [next] compared to [previous].
  static List<ScoreEntry> diffNewScores({
    required List<ScoreEntry> previous,
    required List<ScoreEntry> next,
    bool treatEmptyAsBaseline = false,
  }) {
    if (next.isEmpty) return const [];
    if (previous.isEmpty && !treatEmptyAsBaseline) return const [];

    String keyOf(ScoreEntry s) =>
        '${_norm(s.semester)}|${_norm(s.courseCode.isNotEmpty ? s.courseCode : s.courseName)}|${_norm(s.examType)}|${_norm(s.scoreText)}';

    final seen = previous.map(keyOf).toSet();
    return next.where((s) => !seen.contains(keyOf(s))).toList();
  }

  /// Returns newly scheduled or updated official exam entries in [next] compared to [previous].
  static List<ExamEntry> diffNewExams({
    required List<ExamEntry> previous,
    required List<ExamEntry> next,
    bool treatEmptyAsBaseline = false,
  }) {
    final prevSynced = previous.where((e) => !e.isCustom).toList();
    final nextSynced = next.where((e) => !e.isCustom).toList();
    if (nextSynced.isEmpty) return const [];
    if (prevSynced.isEmpty && !treatEmptyAsBaseline) return const [];

    String keyOf(ExamEntry e) => [
          _norm(e.courseName),
          _norm(e.examType),
          e.startDateTime?.toIso8601String() ?? _norm(e.timeText),
          _norm(e.room),
          _norm(e.seat),
        ].join('|');

    final seen = prevSynced.map(keyOf).toSet();
    return nextSynced.where((e) => !seen.contains(keyOf(e))).toList();
  }
}
