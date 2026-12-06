import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../data/schedule_time_format.dart';
import '../models/exam_entry.dart';
import '../l10n/l10n.dart';

class ExamDetailSheet {
  const ExamDetailSheet._();

  static Future<void> show(
    BuildContext context, {
    required ExamEntry exam,
    VoidCallback? onEdit,
    VoidCallback? onDelete,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final now = ScheduleTimeFormat.nowBeijing();
    final dateFmt = DateFormat('yyyy-MM-dd HH:mm');
    final timeFmt = DateFormat('HH:mm');

    String timeDisplay = exam.timeText;
    if (exam.startDateTime != null) {
      final startStr = dateFmt.format(exam.startDateTime!);
      timeDisplay = exam.endDateTime != null
          ? '$startStr - ${timeFmt.format(exam.endDateTime!)}'
          : startStr;
    }

    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        final effectiveTime = timeDisplay.isNotEmpty
            ? timeDisplay
            : ctx.l10n.examsTimeTbd;
        final effectiveRoom = exam.room.isNotEmpty
            ? exam.room
            : ctx.l10n.examsRoomTbd;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        exam.examType.isNotEmpty
                            ? exam.examType
                            : ctx.l10n.examsTitle,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: scheme.onErrorContainer,
                        ),
                      ),
                    ),
                    if (exam.isCustom)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          ctx.l10n.examsCustomTag,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSecondaryContainer,
                          ),
                        ),
                      ),
                    Chip(
                      label: Text(exam.countdownLabel(now)),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  exam.courseName,
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                _row(Icons.access_time_rounded, ctx.l10n.examDetail0(effectiveTime)),
                _row(Icons.location_on_outlined, ctx.l10n.examDetail1(effectiveRoom)),
                if (exam.seat.isNotEmpty)
                  _row(Icons.event_seat_outlined, ctx.l10n.examDetail2(exam.seat)),
                if (exam.campus.isNotEmpty)
                  _row(Icons.apartment_outlined, ctx.l10n.examDetail3(exam.campus)),
                if (exam.courseCode.isNotEmpty)
                  _row(Icons.tag_rounded, ctx.l10n.examDetail4(exam.courseCode)),
                if (exam.note.isNotEmpty)
                  _row(Icons.notes_rounded, ctx.l10n.examDetail5(exam.note)),
                if (onEdit != null || onDelete != null) ...[
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (onDelete != null)
                        TextButton.icon(
                          key: const ValueKey('exam_detail_delete_btn'),
                          onPressed: () {
                            Navigator.pop(ctx);
                            onDelete();
                          },
                          icon: Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: scheme.error,
                          ),
                          label: Text(
                            ctx.l10n.commonDelete,
                            style: TextStyle(color: scheme.error),
                          ),
                        ),
                      if (onEdit != null) ...[
                        const SizedBox(width: 8),
                        FilledButton.tonalIcon(
                          key: const ValueKey('exam_detail_edit_btn'),
                          onPressed: () {
                            Navigator.pop(ctx);
                            onEdit();
                          },
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: Text(ctx.l10n.commonEdit),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  static Widget _row(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
