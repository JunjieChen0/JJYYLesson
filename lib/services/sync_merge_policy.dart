import '../models/cet_score_entry.dart';
import '../models/exam_entry.dart';
import '../models/schedule_result.dart';
import '../models/score_entry.dart';

/// Persistence decision computed identically for foreground and background syncs.
enum SyncWriteAction {
  keepPrevious,
  pruneExpiredPrevious,
  replaceWithFetched,
}

class SyncMergeDecision<T> {
  const SyncMergeDecision({
    required this.action,
    required this.effectiveValue,
  });

  final SyncWriteAction action;
  final T effectiveValue;

  bool get shouldWrite => action != SyncWriteAction.keepPrevious;
}

/// Shared merge & overwrite policy between foreground [LoginViewModel] and
/// background [BackgroundSyncService] so empty/incomplete responses never
/// diverge across execution paths.
class SyncMergePolicy {
  const SyncMergePolicy._();

  /// Resolves the synced semester start date, keeping the previously saved date
  /// for the same semester when `jxzl_query` returns null or fails, unless
  /// switching to another account.
  static ScheduleResult applySemesterStartDate({
    required ScheduleResult previous,
    required ScheduleResult fetched,
    required DateTime? jxzlStart,
    required bool accountChanged,
  }) {
    if (jxzlStart != null) {
      return fetched.copyWith(semesterStartDate: jxzlStart);
    }
    if (!accountChanged &&
        fetched.semesterStartDate == null &&
        fetched.semester.isNotEmpty &&
        fetched.semester == previous.semester &&
        previous.semesterStartDate != null) {
      return fetched.copyWith(semesterStartDate: previous.semesterStartDate);
    }
    return fetched;
  }

  static SyncMergeDecision<ScheduleResult> decideSchedule({
    required ScheduleResult previous,
    required ScheduleResult? fetched,
    required bool fetchSucceeded,
    required bool accountChanged,
    DateTime? jxzlStart,
  }) {
    if (!fetchSucceeded || fetched == null || !fetched.isComplete) {
      return SyncMergeDecision(
        action: SyncWriteAction.keepPrevious,
        effectiveValue: previous,
      );
    }
    if (fetched.courses.isNotEmpty || accountChanged) {
      final resolved = applySemesterStartDate(
        previous: previous,
        fetched: fetched,
        jxzlStart: jxzlStart,
        accountChanged: accountChanged,
      );
      return SyncMergeDecision(
        action: SyncWriteAction.replaceWithFetched,
        effectiveValue: resolved,
      );
    }
    return SyncMergeDecision(
      action: SyncWriteAction.keepPrevious,
      effectiveValue: previous,
    );
  }

  static SyncMergeDecision<List<ScoreEntry>> decideScores({
    required List<ScoreEntry> previous,
    required List<ScoreEntry>? fetched,
    required bool fetchSucceeded,
    required bool accountChanged,
  }) {
    if (!fetchSucceeded || fetched == null) {
      return SyncMergeDecision(
        action: SyncWriteAction.keepPrevious,
        effectiveValue: previous,
      );
    }
    if (fetched.isNotEmpty || accountChanged) {
      return SyncMergeDecision(
        action: SyncWriteAction.replaceWithFetched,
        effectiveValue: ScoreEntry.carryOverInclusion(previous, fetched),
      );
    }
    return SyncMergeDecision(
      action: SyncWriteAction.keepPrevious,
      effectiveValue: previous,
    );
  }

  static SyncMergeDecision<List<CetScoreEntry>> decideCetScores({
    required List<CetScoreEntry> previous,
    required List<CetScoreEntry>? fetched,
    required bool fetchSucceeded,
    required bool accountChanged,
  }) {
    if (!fetchSucceeded || fetched == null) {
      return SyncMergeDecision(
        action: SyncWriteAction.keepPrevious,
        effectiveValue: previous,
      );
    }
    if (fetched.isNotEmpty || accountChanged) {
      return SyncMergeDecision(
        action: SyncWriteAction.replaceWithFetched,
        effectiveValue: fetched,
      );
    }
    return SyncMergeDecision(
      action: SyncWriteAction.keepPrevious,
      effectiveValue: previous,
    );
  }

  static SyncMergeDecision<List<ExamEntry>> decideExams({
    required List<ExamEntry> previous,
    required List<ExamEntry>? fetched,
    required bool fetchSucceeded,
    required bool accountChanged,
    required bool clearOnConfirmedEmpty,
    DateTime? now,
  }) {
    if (!fetchSucceeded || fetched == null) {
      return SyncMergeDecision(
        action: SyncWriteAction.keepPrevious,
        effectiveValue: previous,
      );
    }
    if (fetched.isNotEmpty) {
      return SyncMergeDecision(
        action: SyncWriteAction.replaceWithFetched,
        effectiveValue: ExamEntry.removeFinished(fetched, now: now),
      );
    }
    if (accountChanged || clearOnConfirmedEmpty) {
      return const SyncMergeDecision(
        action: SyncWriteAction.replaceWithFetched,
        effectiveValue: <ExamEntry>[],
      );
    }
    final activePrev = ExamEntry.removeFinished(previous, now: now);
    if (activePrev.length != previous.length) {
      return SyncMergeDecision(
        action: SyncWriteAction.pruneExpiredPrevious,
        effectiveValue: activePrev,
      );
    }
    return SyncMergeDecision(
      action: SyncWriteAction.keepPrevious,
      effectiveValue: previous,
    );
  }
}
