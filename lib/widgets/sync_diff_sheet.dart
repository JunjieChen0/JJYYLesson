import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/sync_diff_models.dart';
import '../l10n/l10n.dart';

/// Bottom sheet presenting newly detected timetable/score/exam diffs and history.
class SyncDiffSheet extends StatelessWidget {
  const SyncDiffSheet({
    super.key,
    required this.history,
    this.initialSnapshot,
    this.onClearHistory,
  });

  final List<SyncDiffSnapshot> history;
  final SyncDiffSnapshot? initialSnapshot;
  final Future<void> Function()? onClearHistory;

  static Future<void> show(
    BuildContext context, {
    required List<SyncDiffSnapshot> history,
    SyncDiffSnapshot? initialSnapshot,
    Future<void> Function()? onClearHistory,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => SyncDiffSheet(
        history: history,
        initialSnapshot: initialSnapshot,
        onClearHistory: onClearHistory,
      ),
    );
  }

  static Color _colorForKind(ScheduleChangeKind kind, ColorScheme scheme) {
    return switch (kind) {
      ScheduleChangeKind.added => Colors.teal,
      ScheduleChangeKind.removed => scheme.error,
      ScheduleChangeKind.roomChanged => Colors.deepOrange,
      ScheduleChangeKind.weeksChanged => Colors.indigo,
      ScheduleChangeKind.slotOrTeacherChanged => scheme.primary,
    };
  }

  static IconData _iconForKind(ScheduleChangeKind kind) {
    return switch (kind) {
      ScheduleChangeKind.added => Icons.add_circle_outline_rounded,
      ScheduleChangeKind.removed => Icons.remove_circle_outline_rounded,
      ScheduleChangeKind.roomChanged => Icons.meeting_room_outlined,
      ScheduleChangeKind.weeksChanged => Icons.date_range_outlined,
      ScheduleChangeKind.slotOrTeacherChanged => Icons.swap_horiz_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final items = initialSnapshot != null
        ? [initialSnapshot!, ...history.where((e) => e.id != initialSnapshot!.id)]
        : history;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 16, 12),
              child: Row(
                children: [
                  Icon(Icons.notifications_active_outlined, color: scheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          initialSnapshot != null ? context.l10n.syncDiff0 : context.l10n.syncDiff1,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          items.isEmpty
                              ? context.l10n.syncDiff2
                              : context.l10n.syncDiff3(items.length),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (items.isNotEmpty && onClearHistory != null)
                    TextButton(
                      onPressed: () async {
                        await onClearHistory!();
                        if (context.mounted) Navigator.pop(context);
                      },
                      child: Text(context.l10n.syncDiff4),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle_outline_rounded,
                              size: 48,
                              color: scheme.primary.withValues(alpha: 0.65),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              context.l10n.syncDiff5,
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              context.l10n.syncDiff6,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, idx) =>
                          _SnapshotCard(snapshot: items[idx], highlight: idx == 0 && initialSnapshot != null),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _SnapshotCard extends StatelessWidget {
  const _SnapshotCard({
    required this.snapshot,
    this.highlight = false,
  });

  final SyncDiffSnapshot snapshot;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final timeStr = DateFormat('MM-dd HH:mm').format(snapshot.detectedAt);
    final sourceLabel = snapshot.source == 'background' ? context.l10n.syncDiff7 : context.l10n.syncDiff8;

    return Card(
      elevation: 0,
      color: highlight
          ? scheme.primaryContainer.withValues(alpha: 0.35)
          : scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: highlight
              ? scheme.primary.withValues(alpha: 0.35)
              : scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    snapshot.summaryHeadline,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '$sourceLabel · $timeStr',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (snapshot.semester.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                context.l10n.syncDiff9(snapshot.semester),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.primary,
                ),
              ),
            ],
            if (snapshot.scheduleChanges.isNotEmpty) ...[
              const SizedBox(height: 10),
              for (final item in snapshot.scheduleChanges)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        SyncDiffSheet._iconForKind(item.kind),
                        size: 18,
                        color: SyncDiffSheet._colorForKind(item.kind, scheme),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  item.courseName,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: SyncDiffSheet._colorForKind(
                                      item.kind,
                                      scheme,
                                    ).withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    item.kind.shortTag,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: SyncDiffSheet._colorForKind(
                                        item.kind,
                                        scheme,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.detailText,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            if (snapshot.newScores.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                context.l10n.syncDiff10,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 4),
              for (final s in snapshot.newScores)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.courseName,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        context.l10n.syncDiff11(s.scoreText, s.credit.toStringAsFixed(1)),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: s.isPassed ? scheme.primary : scheme.error,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            if (snapshot.newExams.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                context.l10n.syncDiff12,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: Colors.deepOrange,
                ),
              ),
              const SizedBox(height: 4),
              for (final ex in snapshot.newExams)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '${ex.courseName} · ${ex.timeText.isNotEmpty ? ex.timeText : ex.clockRangeText} · ${ex.roomAndSeatText}',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
