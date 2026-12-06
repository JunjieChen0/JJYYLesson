import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/exam_entry.dart';
import '../models/score_entry.dart';
import '../models/sync_diff_models.dart';
import '../l10n/l10n.dart';

enum AcademicUpdatesAction { viewScores, viewExams, dismiss }

/// 自动刷新发现新成绩或新考试时弹出的提醒。
class AcademicUpdatesDialog extends StatelessWidget {
  const AcademicUpdatesDialog({super.key, required this.diff});

  final SyncDiffSnapshot diff;

  /// 每类最多列出的条数，其余显示为“还有 N 门/场”。
  static const int maxRows = 5;

  static Future<AcademicUpdatesAction> show(
    BuildContext context,
    SyncDiffSnapshot diff,
  ) async {
    final action = await showDialog<AcademicUpdatesAction>(
      context: context,
      builder: (_) => AcademicUpdatesDialog(diff: diff),
    );
    return action ?? AcademicUpdatesAction.dismiss;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final scores = diff.newScores;
    final exams = diff.newExams;

    return AlertDialog(
      icon: Icon(Icons.campaign_rounded, color: scheme.primary),
      title: Text(context.l10n.academicUpdates0),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (scores.isNotEmpty) ...[
                _SectionTitle(
                  icon: Icons.analytics_outlined,
                  text: context.l10n.academicUpdates1(scores.length),
                ),
                for (final s in scores.take(maxRows)) _scoreRow(s, textTheme),
                if (scores.length > maxRows)
                  _MoreText(text: context.l10n.academicUpdates2(scores.length - maxRows)),
              ],
              if (scores.isNotEmpty && exams.isNotEmpty)
                const SizedBox(height: 12),
              if (exams.isNotEmpty) ...[
                _SectionTitle(
                  icon: Icons.event_note_outlined,
                  text: context.l10n.academicUpdates3(exams.length),
                ),
                for (final e in exams.take(maxRows)) _examRow(e, scheme),
                if (exams.length > maxRows)
                  _MoreText(text: context.l10n.academicUpdates4(exams.length - maxRows)),
              ],
              if (diff.hasScheduleChanges) ...[
                const SizedBox(height: 12),
                Text(
                  context.l10n.academicUpdates5(diff.scheduleChanges.length),
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.pop(context, AcademicUpdatesAction.dismiss),
          child: Text(context.l10n.academicUpdates6),
        ),
        if (exams.isNotEmpty && scores.isNotEmpty)
          TextButton(
            onPressed: () =>
                Navigator.pop(context, AcademicUpdatesAction.viewExams),
            child: Text(context.l10n.academicUpdates7),
          ),
        if (exams.isNotEmpty && scores.isEmpty)
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, AcademicUpdatesAction.viewExams),
            child: Text(context.l10n.academicUpdates8),
          ),
        if (scores.isNotEmpty)
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, AcademicUpdatesAction.viewScores),
            child: Text(context.l10n.academicUpdates9),
          ),
      ],
    );
  }

  Widget _scoreRow(ScoreEntry s, TextTheme textTheme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              s.courseName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            s.scoreText,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _examRow(ExamEntry e, ColorScheme scheme) {
    final start = e.startDateTime;
    final time = start != null
        ? DateFormat(appL10n.academicUpdates10).format(start)
        : e.timeText;
    final detail = [time, e.room].where((t) => t.trim().isNotEmpty).join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(e.courseName, maxLines: 1, overflow: TextOverflow.ellipsis),
          if (detail.isNotEmpty)
            Text(
              detail,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: scheme.primary),
          const SizedBox(width: 6),
          Text(
            text,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(fontWeight: FontWeight.w700, color: scheme.primary),
          ),
        ],
      ),
    );
  }
}

class _MoreText extends StatelessWidget {
  const _MoreText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
