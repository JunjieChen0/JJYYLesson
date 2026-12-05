import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/schedule_time_format.dart';
import '../models/exam_entry.dart';
import '../l10n/l10n.dart';

class ExamDetailSheet {
  const ExamDetailSheet._();

  static Future<void> show(
    BuildContext context, {
    required ExamEntry exam,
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
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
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
                      exam.examType,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: scheme.onErrorContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Chip(
                    label: Text(exam.countdownLabel(now)),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                exam.courseName,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              if (timeDisplay.isNotEmpty)
                _row(Icons.access_time_rounded, context.l10n.examDetail0(timeDisplay)),
              if (exam.room.isNotEmpty)
                _row(Icons.location_on_outlined, context.l10n.examDetail1(exam.room)),
              if (exam.seat.isNotEmpty)
                _row(Icons.event_seat_outlined, context.l10n.examDetail2(exam.seat)),
              if (exam.campus.isNotEmpty)
                _row(Icons.apartment_outlined, context.l10n.examDetail3(exam.campus)),
              if (exam.courseCode.isNotEmpty)
                _row(Icons.tag_rounded, context.l10n.examDetail4(exam.courseCode)),
              if (exam.note.isNotEmpty)
                _row(Icons.notes_rounded, context.l10n.examDetail5(exam.note)),
            ],
          ),
        ),
      ),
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
