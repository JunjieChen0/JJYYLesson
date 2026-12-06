import 'package:material_ui/material_ui.dart';

import '../data/schedule_time_format.dart';
import '../models/exam_entry.dart';
import '../l10n/l10n.dart';

class ExamEditorDialog {
  const ExamEditorDialog._();

  static Future<ExamEntry?> show(
    BuildContext context, {
    ExamEntry? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.courseName ?? '');
    final roomCtrl = TextEditingController(text: existing?.room ?? '');
    final seatCtrl = TextEditingController(text: existing?.seat ?? '');
    final typeCtrl = TextEditingController(
      text: existing?.examType ?? context.l10n.examDefaultType,
    );
    final noteCtrl = TextEditingController(text: existing?.note ?? '');

    final base = ScheduleTimeFormat.todayBeijing();
    var date = existing?.startDateTime ??
        DateTime(base.year, base.month, base.day + 7);
    var startTime = existing?.startDateTime != null
        ? TimeOfDay.fromDateTime(existing!.startDateTime!)
        : const TimeOfDay(hour: 9, minute: 0);
    var endTime = existing?.endDateTime != null
        ? TimeOfDay.fromDateTime(existing!.endDateTime!)
        : const TimeOfDay(hour: 11, minute: 0);

    final result = await showDialog<ExamEntry>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? context.l10n.examEditor1 : context.l10n.examEditor2),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(labelText: context.l10n.examEditor3),
                ),
                TextField(
                  controller: roomCtrl,
                  decoration: InputDecoration(labelText: context.l10n.examEditor4),
                ),
                TextField(
                  controller: seatCtrl,
                  decoration: InputDecoration(labelText: context.l10n.examEditor5),
                ),
                TextField(
                  controller: typeCtrl,
                  decoration: InputDecoration(labelText: context.l10n.examEditor6),
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.l10n.examEditor7),
                  subtitle: Text('${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}'),
                  trailing: const Icon(Icons.calendar_today_outlined),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) setState(() => date = picked);
                  },
                ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final t = await showTimePicker(
                            context: ctx,
                            initialTime: startTime,
                          );
                          if (t != null) setState(() => startTime = t);
                        },
                        child: Text(context.l10n.examEditor8(startTime.format(ctx))),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final t = await showTimePicker(
                            context: ctx,
                            initialTime: endTime,
                          );
                          if (t != null) setState(() => endTime = t);
                        },
                        child: Text(context.l10n.examEditor9(endTime.format(ctx))),
                      ),
                    ),
                  ],
                ),
                TextField(
                  controller: noteCtrl,
                  decoration: InputDecoration(labelText: context.l10n.examEditor10),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.l10n.examEditor11),
            ),
            FilledButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                final startDt = DateTime(
                  date.year,
                  date.month,
                  date.day,
                  startTime.hour,
                  startTime.minute,
                );
                final endDt = DateTime(
                  date.year,
                  date.month,
                  date.day,
                  endTime.hour,
                  endTime.minute,
                );
                Navigator.pop(
                  ctx,
                  ExamEntry(
                    id: existing?.id ??
                        'custom_exam_${DateTime.now().microsecondsSinceEpoch}',
                    courseName: name,
                    startDateTime: startDt,
                    endDateTime: endDt.isAfter(startDt)
                        ? endDt
                        : startDt.add(const Duration(hours: 2)),
                    room: roomCtrl.text.trim(),
                    seat: seatCtrl.text.trim(),
                    examType: typeCtrl.text.trim().isEmpty
                        ? context.l10n.examDefaultName
                        : typeCtrl.text.trim(),
                    note: noteCtrl.text.trim(),
                    isCustom: true,
                  ),
                );
              },
              child: Text(context.l10n.examEditor13),
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();
    roomCtrl.dispose();
    seatCtrl.dispose();
    typeCtrl.dispose();
    noteCtrl.dispose();
    return result;
  }
}
