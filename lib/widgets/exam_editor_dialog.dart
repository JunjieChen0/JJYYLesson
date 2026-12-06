import 'package:material_ui/material_ui.dart';

import '../data/schedule_time_format.dart';
import '../models/exam_entry.dart';
import '../l10n/l10n.dart';

class ExamEditorDialog {
  const ExamEditorDialog._();

  static Future<ExamEntry?> show(
    BuildContext context, {
    ExamEntry? existing,
  }) {
    final defaultType = existing?.examType ?? context.l10n.examDefaultType;
    return showDialog<ExamEntry>(
      context: context,
      builder: (_) => _ExamEditorDialog(
        existing: existing,
        initialType: defaultType,
      ),
    );
  }
}

class _ExamEditorDialog extends StatefulWidget {
  const _ExamEditorDialog({
    required this.existing,
    required this.initialType,
  });

  final ExamEntry? existing;
  final String initialType;

  @override
  State<_ExamEditorDialog> createState() => _ExamEditorDialogState();
}

class _ExamEditorDialogState extends State<_ExamEditorDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _roomCtrl;
  late final TextEditingController _seatCtrl;
  late final TextEditingController _typeCtrl;
  late final TextEditingController _noteCtrl;
  late DateTime _date;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameCtrl = TextEditingController(text: existing?.courseName ?? '');
    _roomCtrl = TextEditingController(text: existing?.room ?? '');
    _seatCtrl = TextEditingController(text: existing?.seat ?? '');
    _typeCtrl = TextEditingController(text: widget.initialType);
    _noteCtrl = TextEditingController(text: existing?.note ?? '');

    final base = ScheduleTimeFormat.todayBeijing();
    _date = existing?.startDateTime ??
        DateTime(base.year, base.month, base.day + 7);
    _startTime = existing?.startDateTime != null
        ? TimeOfDay.fromDateTime(existing!.startDateTime!)
        : const TimeOfDay(hour: 9, minute: 0);
    _endTime = existing?.endDateTime != null
        ? TimeOfDay.fromDateTime(existing!.endDateTime!)
        : const TimeOfDay(hour: 11, minute: 0);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _roomCtrl.dispose();
    _seatCtrl.dispose();
    _typeCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    return AlertDialog(
      title: Text(existing == null ? context.l10n.examEditor1 : context.l10n.examEditor2),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(labelText: context.l10n.examEditor3),
            ),
            TextField(
              controller: _roomCtrl,
              decoration: InputDecoration(labelText: context.l10n.examEditor4),
            ),
            TextField(
              controller: _seatCtrl,
              decoration: InputDecoration(labelText: context.l10n.examEditor5),
            ),
            TextField(
              controller: _typeCtrl,
              decoration: InputDecoration(labelText: context.l10n.examEditor6),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.l10n.examEditor7),
              subtitle: Text('${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}'),
              trailing: const Icon(Icons.calendar_today_outlined),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2035),
                );
                if (picked != null && mounted) setState(() => _date = picked);
              },
            ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final t = await showTimePicker(
                        context: context,
                        initialTime: _startTime,
                      );
                      if (t != null && mounted) setState(() => _startTime = t);
                    },
                    child: Text(context.l10n.examEditor8(_startTime.format(context))),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final t = await showTimePicker(
                        context: context,
                        initialTime: _endTime,
                      );
                      if (t != null && mounted) setState(() => _endTime = t);
                    },
                    child: Text(context.l10n.examEditor9(_endTime.format(context))),
                  ),
                ),
              ],
            ),
            TextField(
              controller: _noteCtrl,
              decoration: InputDecoration(labelText: context.l10n.examEditor10),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.examEditor11),
        ),
        FilledButton(
          onPressed: () {
            final name = _nameCtrl.text.trim();
            if (name.isEmpty) return;
            final startDt = DateTime(
              _date.year,
              _date.month,
              _date.day,
              _startTime.hour,
              _startTime.minute,
            );
            final endDt = DateTime(
              _date.year,
              _date.month,
              _date.day,
              _endTime.hour,
              _endTime.minute,
            );
            Navigator.pop(
              context,
              ExamEntry(
                id: existing?.id ??
                    'custom_exam_${DateTime.now().microsecondsSinceEpoch}',
                courseName: name,
                startDateTime: startDt,
                endDateTime: endDt.isAfter(startDt)
                    ? endDt
                    : startDt.add(const Duration(hours: 2)),
                room: _roomCtrl.text.trim(),
                seat: _seatCtrl.text.trim(),
                examType: _typeCtrl.text.trim().isEmpty
                    ? context.l10n.examDefaultName
                    : _typeCtrl.text.trim(),
                note: _noteCtrl.text.trim(),
                isCustom: true,
              ),
            );
          },
          child: Text(context.l10n.examEditor13),
        ),
      ],
    );
  }
}
