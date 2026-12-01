import 'package:flutter/material.dart';

import '../data/schedule_time_format.dart';
import '../models/exam_entry.dart';

class ExamEditorDialog {
  const ExamEditorDialog._();

  static Future<ExamEntry?> show(
    BuildContext context, {
    ExamEntry? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.courseName ?? '');
    final roomCtrl = TextEditingController(text: existing?.room ?? '');
    final seatCtrl = TextEditingController(text: existing?.seat ?? '');
    final typeCtrl =
        TextEditingController(text: existing?.examType ?? '期末考试');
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
          title: Text(existing == null ? '新增自定义考试' : '编辑考试'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: '科目名称 *'),
                ),
                TextField(
                  controller: roomCtrl,
                  decoration: const InputDecoration(labelText: '考场/地点'),
                ),
                TextField(
                  controller: seatCtrl,
                  decoration: const InputDecoration(labelText: '座位号'),
                ),
                TextField(
                  controller: typeCtrl,
                  decoration: const InputDecoration(labelText: '考试类型'),
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('考试日期'),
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
                        child: Text('开始 ${startTime.format(ctx)}'),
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
                        child: Text('结束 ${endTime.format(ctx)}'),
                      ),
                    ),
                  ],
                ),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(labelText: '备注'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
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
                        ? '自定义考试'
                        : typeCtrl.text.trim(),
                    note: noteCtrl.text.trim(),
                    isCustom: true,
                  ),
                );
              },
              child: const Text('保存'),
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
