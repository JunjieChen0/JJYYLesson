import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../app/app_scope.dart';
import '../data/course_color_sets.dart';
import '../data/schedule_time_format.dart';
import '../models/course_adjustment.dart';
import '../models/course_block_data.dart';
import '../models/course_note.dart';
import '../viewmodels/course_notes_view_model.dart';
import '../l10n/l10n.dart';
import '../views/campus_map_page.dart';

class CourseDetailSheet extends StatelessWidget {
  const CourseDetailSheet({
    super.key,
    required this.coursesAtSlot,
    required this.selectedWeek,
    this.onEditCustom,
    this.onClose,
  });

  final List<CourseBlockData> coursesAtSlot;
  final int selectedWeek;
  final ValueChanged<CourseBlockData>? onEditCustom;

  /// How to go away when this is not a sheet of its own.
  final VoidCallback? onClose;

  void _close(BuildContext context) =>
      onClose == null ? Navigator.pop(context) : onClose!();

  static Future<void> show(
    BuildContext context, {
    required List<CourseBlockData> coursesAtSlot,
    required int selectedWeek,
    ValueChanged<CourseBlockData>? onEditCustom,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => CourseDetailSheet(
        coursesAtSlot: coursesAtSlot,
        selectedWeek: selectedWeek,
        onEditCustom: onEditCustom,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final notesVm = controller.courseNotesViewModel;
    final settingsVm = controller.settingsViewModel;
    final weekdays = [
      for (var d = 1; d <= 7; d++) context.l10n.weekdayShort(d),
    ];

    return ListenableBuilder(
      listenable: Listenable.merge([notesVm, settingsVm]),
      builder: (context, _) {
        final settings = settingsVm.settings;
        final palette = CourseColorSets.byId(settings.colorSetId).colors;

        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.82,
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              itemCount: coursesAtSlot.length,
              separatorBuilder: (_, _) => const Divider(height: 28),
              itemBuilder: (context, idx) {
                final course = coursesAtSlot[idx];
                final timeRange = ScheduleTimeFormat.timeRangeFor(
                  course.startSection,
                  course.endSection,
                );
                final currentOverride =
                    settings.courseColorOverrides[course.name];
                final courseNote = notesVm.noteFor(course.name);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            course.name,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                        if (course.category != null &&
                            course.category!.isNotEmpty)
                          Chip(
                            label: Text(course.category!),
                            visualDensity: VisualDensity.compact,
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _detailRow(
                      Icons.access_time_rounded,
                      context.l10n.courseDetailSheet7(weekdays[(course.weekday - 1).clamp(0, 6)], ScheduleTimeFormat.formatSectionSummary(course.startSection, course.endSection), timeRange),
                    ),
                    _detailRow(
                      Icons.date_range_rounded,
                      context.l10n.courseDetailSheet8(course.weekSpec.rawText.isNotEmpty ? course.weekSpec.rawText : course.weekSpec.formatCompact()),
                    ),
                    if (course.classroom.isNotEmpty)
                      _detailRow(
                        Icons.location_on_outlined,
                        context.l10n.courseDetailSheet9(course.classroom),
                      ),
                    if (course.isSports)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          key: const ValueKey('course_sports_venue_btn'),
                          icon: const Icon(Icons.map_outlined, size: 18),
                          label: Text(context.l10n.courseSportsVenue),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  CampusMapPage(sportsVenue: course.classroom),
                            ),
                          ),
                        ),
                      ),
                    if (course.teacher.isNotEmpty)
                      _detailRow(Icons.person_outline, context.l10n.courseDetailSheet10(course.teacher)),
                    if (course.courseCode.isNotEmpty)
                      _detailRow(
                        Icons.tag_rounded,
                        context.l10n.courseDetailSheet11(course.courseCode),
                      ),
                    if (course.credits != null)
                      _detailRow(
                        Icons.school_outlined,
                        context.l10n.courseDetailSheet12(course.credits!),
                      ),
                    if (course.groupName != null &&
                        course.groupName!.isNotEmpty)
                      _detailRow(
                        Icons.group_outlined,
                        context.l10n.courseDetailSheet13(course.groupName!),
                      ),
                    if (course.note != null && course.note!.isNotEmpty)
                      _detailRow(Icons.notes_rounded, context.l10n.courseDetailSheet14(course.note!)),
                    if (coursesAtSlot.length > 1)
                      SwitchListTile(
                        key: ValueKey('course_pin_${course.id}'),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(context.l10n.courseShowOnTop),
                        value: identical(
                          CourseBlockData.pinnedAmong(
                            coursesAtSlot,
                            settings.pinnedCourses,
                          ),
                          course,
                        ),
                        onChanged: (pinned) => settingsVm.pinCourse(
                          pinned ? course : null,
                          slot: coursesAtSlot,
                        ),
                      ),
                    const SizedBox(height: 14),
                    _buildNotesAndTodosCard(
                      context,
                      course: course,
                      noteData: courseNote,
                      notesVm: notesVm,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      context.l10n.courseDetailSheet15,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ActionChip(
                          label: Text(context.l10n.courseDetailSheet16),
                          onPressed: () {
                            controller.settingsViewModel
                                .setCourseColorOverride(course.name, null);
                          },
                        ),
                        for (final c in palette)
                          GestureDetector(
                            onTap: () {
                              controller.settingsViewModel
                                  .setCourseColorOverride(
                                course.name,
                                CourseColorSets.toHex(c),
                              );
                            },
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: c,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: currentOverride ==
                                          CourseColorSets.toHex(c)
                                      ? Theme.of(context).colorScheme.primary
                                      : Colors.black26,
                                  width: currentOverride ==
                                          CourseColorSets.toHex(c)
                                      ? 2.5
                                      : 1,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          icon: const Icon(
                            Icons.event_busy_outlined,
                            size: 18,
                          ),
                          label: Text(context.l10n.courseDetailSheet17(selectedWeek)),
                          onPressed: () async {
                            await controller.scheduleViewModel.addAdjustment(
                              CourseAdjustment(
                                id: 'adj_${DateTime.now().microsecondsSinceEpoch}',
                                courseId: course.id,
                                courseName: course.name,
                                kind: CourseAdjustmentKind.cancel,
                                fromWeek: selectedWeek,
                                reason: context.l10n.courseDetailSheet18,
                              ),
                            );
                            if (context.mounted) _close(context);
                          },
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                          label: Text(context.l10n.courseDetailSheet19),
                          onPressed: () async {
                            await _promptQuickMove(context, course);
                          },
                        ),
                        if (course.isCustom && onEditCustom != null)
                          FilledButton.tonalIcon(
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: Text(context.l10n.courseDetailSheet20),
                            onPressed: () {
                              _close(context);
                              onEditCustom!(course);
                            },
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildNotesAndTodosCard(
    BuildContext context, {
    required CourseBlockData course,
    required CourseNoteData noteData,
    required CourseNotesViewModel notesVm,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final dateFmt = DateFormat('MM-dd');
    final now = ScheduleTimeFormat.nowBeijing();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.edit_note_rounded, size: 18, color: scheme.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  context.l10n.courseDetailSheet21,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: () =>
                    _promptEditMetadata(context, course, noteData, notesVm),
                icon: const Icon(Icons.edit_outlined, size: 15),
                label: Text(
                  noteData.noteText.isEmpty &&
                          noteData.groupNumber.isEmpty &&
                          noteData.teacherContact.isEmpty
                      ? context.l10n.courseDetailSheet22
                      : context.l10n.courseDetailSheet23,
                ),
              ),
            ],
          ),
          if (noteData.groupNumber.isNotEmpty ||
              noteData.teacherContact.isNotEmpty ||
              noteData.noteText.isNotEmpty) ...[
            const SizedBox(height: 6),
            if (noteData.groupNumber.isNotEmpty)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n.courseDetailSheet24(noteData.groupNumber),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      Clipboard.setData(
                        ClipboardData(text: noteData.groupNumber),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(context.l10n.courseDetailSheet25(noteData.groupNumber)),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      child: Text(
                        context.l10n.courseDetailSheet26,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            if (noteData.teacherContact.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  context.l10n.courseDetailSheet27(noteData.teacherContact),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (noteData.noteText.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  noteData.noteText,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ),
          ],
          const SizedBox(height: 6),
          if (noteData.todos.isNotEmpty)
            for (final todo in noteData.todos)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    SizedBox(
                      width: 28,
                      height: 28,
                      child: Checkbox(
                        value: todo.completed,
                        visualDensity: VisualDensity.compact,
                        onChanged: (_) =>
                            notesVm.toggleTodo(course.name, todo.id),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        todo.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              decoration: todo.completed
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: todo.completed
                                  ? scheme.onSurfaceVariant
                                  : scheme.onSurface,
                            ),
                      ),
                    ),
                    if (todo.dueDate != null)
                      Container(
                        margin: const EdgeInsets.only(left: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: todo.isOverdueAt(now)
                              ? scheme.errorContainer
                              : scheme.primaryContainer.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          context.l10n.courseDetailSheet28(dateFmt.format(todo.dueDate!)),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: todo.isOverdueAt(now)
                                ? scheme.onErrorContainer
                                : scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 28,
                        minHeight: 28,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 16),
                      onPressed: () =>
                          notesVm.deleteTodo(course.name, todo.id),
                    ),
                  ],
                ),
              ),
          Align(
            alignment: Alignment.centerLeft,
            child: ActionChip(
              key: const ValueKey('course_add_todo_btn'),
              avatar: const Icon(Icons.add_task_rounded, size: 15),
              label: Text(context.l10n.courseDetailSheet29),
              visualDensity: const VisualDensity(horizontal: -2, vertical: -3),
              labelStyle: const TextStyle(fontSize: 12),
              onPressed: () => _promptAddTodo(context, course.name, notesVm),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _promptEditMetadata(
    BuildContext context,
    CourseBlockData course,
    CourseNoteData current,
    CourseNotesViewModel notesVm,
  ) async {
    final res = await showDialog<({String group, String contact, String note})>(
      context: context,
      builder: (_) => _CourseMetadataDialog(
        courseName: course.name,
        initial: current,
      ),
    );
    if (res != null) {
      await notesVm.saveNoteMetadata(
        course.name,
        noteText: res.note,
        teacherContact: res.contact,
        groupNumber: res.group,
      );
    }
  }

  Future<void> _promptAddTodo(
    BuildContext context,
    String courseName,
    CourseNotesViewModel notesVm,
  ) async {
    final res = await showDialog<({String title, DateTime? dueDate})>(
      context: context,
      builder: (_) => _CourseTodoDialog(courseName: courseName),
    );
    if (res != null && res.title.isNotEmpty) {
      await notesVm.addTodo(
        courseName,
        res.title,
        dueDate: res.dueDate,
      );
    }
  }

  Future<void> _promptQuickMove(
    BuildContext context,
    CourseBlockData course,
  ) async {
    final controller = AppScope.of(context);
    final configuredWeeks = controller.settingsViewModel.settings.totalWeeks;
    final maxWeek = (configuredWeeks > selectedWeek ? configuredWeeks : selectedWeek)
        .clamp(1, 30);
    final reason = context.l10n.courseDetailSheet51;

    final moved = await showDialog<
        ({
          int toWeek,
          int weekday,
          int startSec,
          int endSec,
          String classroom,
        })>(
      context: context,
      builder: (_) => _QuickMoveDialog(
        course: course,
        fromWeek: selectedWeek,
        maxWeek: maxWeek,
      ),
    );

    if (moved != null) {
      await controller.scheduleViewModel.addAdjustment(
        CourseAdjustment(
          id: 'adj_${DateTime.now().microsecondsSinceEpoch}',
          courseId: course.id,
          courseName: course.name,
          kind: CourseAdjustmentKind.move,
          fromWeek: selectedWeek,
          toWeek: moved.toWeek,
          newWeekday: moved.weekday,
          newStartSection: moved.startSec,
          newEndSection: moved.endSec,
          newClassroom: moved.classroom,
          reason: reason,
        ),
      );
      if (context.mounted) _close(context);
    }
  }

  Widget _detailRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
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

class _CourseMetadataDialog extends StatefulWidget {
  const _CourseMetadataDialog({
    required this.courseName,
    required this.initial,
  });

  final String courseName;
  final CourseNoteData initial;

  @override
  State<_CourseMetadataDialog> createState() => _CourseMetadataDialogState();
}

class _CourseMetadataDialogState extends State<_CourseMetadataDialog> {
  late final TextEditingController _groupCtrl;
  late final TextEditingController _contactCtrl;
  late final TextEditingController _noteCtrl;

  @override
  void initState() {
    super.initState();
    _groupCtrl = TextEditingController(text: widget.initial.groupNumber);
    _contactCtrl = TextEditingController(text: widget.initial.teacherContact);
    _noteCtrl = TextEditingController(text: widget.initial.noteText);
  }

  @override
  void dispose() {
    _groupCtrl.dispose();
    _contactCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.courseDetailSheet52(widget.courseName)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _groupCtrl,
              decoration: InputDecoration(
                labelText: context.l10n.courseDetailSheet53,
                hintText: context.l10n.courseDetailSheet54,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _contactCtrl,
              decoration: InputDecoration(
                labelText: context.l10n.courseDetailSheet55,
                hintText: context.l10n.courseDetailSheet56,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteCtrl,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: context.l10n.courseDetailSheet57,
                hintText: context.l10n.courseDetailSheet58,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.courseDetailSheet59),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            (
              group: _groupCtrl.text,
              contact: _contactCtrl.text,
              note: _noteCtrl.text,
            ),
          ),
          child: Text(context.l10n.courseDetailSheet60),
        ),
      ],
    );
  }
}

class _CourseTodoDialog extends StatefulWidget {
  const _CourseTodoDialog({required this.courseName});

  final String courseName;

  @override
  State<_CourseTodoDialog> createState() => _CourseTodoDialogState();
}

class _CourseTodoDialogState extends State<_CourseTodoDialog> {
  final TextEditingController _titleCtrl = TextEditingController();
  DateTime? _dueDate;

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.courseDetailSheet61(widget.courseName)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const ValueKey('todo_title_input'),
              controller: _titleCtrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: context.l10n.courseDetailSheet62,
                hintText: context.l10n.courseDetailSheet63,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _dueDate != null
                        ? context.l10n.courseDetailSheet64(DateFormat('yyyy-MM-dd').format(_dueDate!))
                        : context.l10n.courseDetailSheet65,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    final now = ScheduleTimeFormat.nowBeijing();
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _dueDate ?? now,
                      firstDate: now.subtract(const Duration(days: 7)),
                      lastDate: now.add(const Duration(days: 365)),
                    );
                    if (picked != null && mounted) {
                      setState(() => _dueDate = picked);
                    }
                  },
                  child: Text(_dueDate != null ? context.l10n.courseDetailSheet66 : context.l10n.courseDetailSheet67),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.courseDetailSheet68),
        ),
        FilledButton(
          onPressed: () {
            final title = _titleCtrl.text.trim();
            if (title.isEmpty) return;
            Navigator.pop(context, (title: title, dueDate: _dueDate));
          },
          child: Text(context.l10n.courseDetailSheet69),
        ),
      ],
    );
  }
}

class _QuickMoveDialog extends StatefulWidget {
  const _QuickMoveDialog({
    required this.course,
    required this.fromWeek,
    required this.maxWeek,
  });

  final CourseBlockData course;
  final int fromWeek;
  final int maxWeek;

  @override
  State<_QuickMoveDialog> createState() => _QuickMoveDialogState();
}

class _QuickMoveDialogState extends State<_QuickMoveDialog> {
  late int _toWeek;
  late int _weekday;
  late int _startSec;
  late int _endSec;
  late final TextEditingController _roomCtrl;

  @override
  void initState() {
    super.initState();
    _toWeek = widget.fromWeek.clamp(1, widget.maxWeek);
    _weekday = widget.course.weekday.clamp(1, 7);
    _startSec = widget.course.startSection.clamp(1, ScheduleTimeFormat.maxSection);
    _endSec = _startSec == ScheduleTimeFormat.noonSection
        ? ScheduleTimeFormat.noonSection
        : widget.course.endSection
            .clamp(_startSec, ScheduleTimeFormat.totalSections);
    _roomCtrl = TextEditingController(text: widget.course.classroom);
  }

  @override
  void dispose() {
    _roomCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.courseDetailSheet30(widget.course.name)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(context.l10n.courseDetailSheet31(widget.fromWeek)),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              initialValue: _toWeek,
              decoration: InputDecoration(labelText: context.l10n.courseDetailSheet32),
              items: [
                for (var w = 1; w <= widget.maxWeek; w++)
                  DropdownMenuItem(
                    value: w,
                    child: Text(context.l10n.courseDetailSheet33(w)),
                  ),
              ],
              onChanged: (v) => setState(() => _toWeek = v ?? _toWeek),
            ),
            DropdownButtonFormField<int>(
              initialValue: _weekday,
              decoration: InputDecoration(labelText: context.l10n.courseDetailSheet34),
              items: [
                for (var d = 1; d <= 7; d++)
                  DropdownMenuItem(
                    value: d,
                    child: Text(context.l10n.weekdayShort(d)),
                  ),
              ],
              onChanged: (v) => setState(() => _weekday = v ?? _weekday),
            ),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _startSec,
                    decoration: InputDecoration(labelText: context.l10n.courseDetailSheet42),
                    items: [
                      for (var s = 1;
                          s <= ScheduleTimeFormat.totalSections;
                          s++)
                        DropdownMenuItem(
                          value: s,
                          child: Text(context.l10n.courseDetailSheet43(s)),
                        ),
                      DropdownMenuItem(
                        value: ScheduleTimeFormat.noonSection,
                        child: Text(context.l10n.courseDetailSheet44),
                      ),
                    ],
                    onChanged: (v) => setState(() {
                      _startSec = v ?? _startSec;
                      if (ScheduleTimeFormat.isNoonSection(_startSec)) {
                        _endSec = ScheduleTimeFormat.noonSection;
                      } else if (ScheduleTimeFormat.isNoonSection(_endSec) ||
                          _endSec < _startSec) {
                        _endSec = _startSec;
                      }
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _endSec,
                    decoration: InputDecoration(labelText: context.l10n.courseDetailSheet45),
                    items: ScheduleTimeFormat.isNoonSection(_startSec)
                        ? [
                            DropdownMenuItem(
                              value: ScheduleTimeFormat.noonSection,
                              child: Text(context.l10n.courseDetailSheet46),
                            ),
                          ]
                        : [
                            for (var s = _startSec;
                                s <= ScheduleTimeFormat.totalSections;
                                s++)
                              DropdownMenuItem(
                                value: s,
                                child: Text(context.l10n.courseDetailSheet47(s)),
                              ),
                          ],
                    onChanged: (v) => setState(() => _endSec = v ?? _endSec),
                  ),
                ),
              ],
            ),
            TextField(
              controller: _roomCtrl,
              decoration: InputDecoration(labelText: context.l10n.courseDetailSheet48),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.courseDetailSheet49),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            (
              toWeek: _toWeek,
              weekday: _weekday,
              startSec: _startSec,
              endSec: _endSec,
              classroom: _roomCtrl.text.trim(),
            ),
          ),
          child: Text(context.l10n.courseDetailSheet50),
        ),
      ],
    );
  }
}
