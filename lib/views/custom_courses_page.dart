import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../data/schedule_time_format.dart';
import '../models/course_block_data.dart';
import '../models/week_spec.dart';
import '../l10n/l10n.dart';
import '../widgets/donate_action_button.dart';

class CustomCoursesPage extends StatefulWidget {
  const CustomCoursesPage({super.key, this.initialEditCourse});

  final CourseBlockData? initialEditCourse;

  @override
  State<CustomCoursesPage> createState() => _CustomCoursesPageState();
}

class _CustomCoursesPageState extends State<CustomCoursesPage> {
  @override
  void initState() {
    super.initState();
    if (widget.initialEditCourse != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openCourseEditor(existing: widget.initialEditCourse);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = AppScope.of(context).scheduleViewModel;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.l10n.custom0),
          bottom: TabBar(
            tabs: [
              Tab(text: context.l10n.custom1),
              Tab(text: context.l10n.custom2),
            ],
          ),
          actions: const [DonateActionButton()],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openCourseEditor(),
          icon: const Icon(Icons.add),
          label: Text(context.l10n.custom3),
        ),
        body: ListenableBuilder(
          listenable: vm,
          builder: (context, _) {
            return TabBarView(
              children: [
                _buildCustomCoursesTab(vm),
                _buildAdjustmentsTab(vm),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildCustomCoursesTab(dynamic vm) {
    final list = vm.customCourses as List<CourseBlockData>;
    if (list.isEmpty) {
      return Center(
        child: Text(context.l10n.custom4),
      );
    }
    final weekdays = [for (var d = 1; d <= 7; d++) context.l10n.weekdayShort(d)];
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final c = list[index];
        return Card(
          child: ListTile(
            title: Text(c.name),
            subtitle: Text(
              '${weekdays[c.weekday - 1]} '
              '${ScheduleTimeFormat.formatSectionSummary(c.startSection, c.endSection)} '
              '(${ScheduleTimeFormat.timeRangeFor(c.startSection, c.endSection)}) · '
              '${c.weekSpec.formatCompact()}'
              '${c.classroom.isNotEmpty ? ' · ${c.classroom}' : ''}',
            ),
            onTap: () => _openCourseEditor(existing: c),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => vm.deleteCustomCourse(c.id),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAdjustmentsTab(dynamic vm) {
    final adjustments = vm.adjustments;
    if (adjustments.isEmpty) {
      return Center(
        child: Text(context.l10n.custom12),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
      itemCount: adjustments.length,
      itemBuilder: (context, index) {
        final adj = adjustments[index];
        return Card(
          child: ListTile(
            leading: Chip(label: Text(adj.kind.label)),
            title: Text(adj.courseName),
            subtitle: Text(
              adj.toWeek != null
                  ? context.l10n.custom13(adj.fromWeek, adj.toWeek, adj.reason)
                  : context.l10n.custom14(adj.fromWeek, adj.reason),
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => vm.removeAdjustment(adj.id),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openCourseEditor({CourseBlockData? existing}) async {
    final vm = AppScope.of(context).scheduleViewModel;
    final saved = await showDialog<CourseBlockData>(
      context: context,
      builder: (_) => _CustomCourseEditorDialog(existing: existing),
    );

    if (saved != null) {
      if (existing == null) {
        await vm.addCustomCourse(saved);
      } else {
        await vm.updateCustomCourse(saved);
      }
    }
  }
}

class _CustomCourseEditorDialog extends StatefulWidget {
  const _CustomCourseEditorDialog({this.existing});

  final CourseBlockData? existing;

  @override
  State<_CustomCourseEditorDialog> createState() =>
      _CustomCourseEditorDialogState();
}

class _CustomCourseEditorDialogState extends State<_CustomCourseEditorDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _teacherCtrl;
  late final TextEditingController _roomCtrl;
  late final TextEditingController _weeksCtrl;
  late final TextEditingController _codeCtrl;
  late int _weekday;
  late int _startSec;
  late int _endSec;
  String? _nameError;
  String? _weeksError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameCtrl = TextEditingController(text: existing?.name ?? '');
    _teacherCtrl = TextEditingController(text: existing?.teacher ?? '');
    _roomCtrl = TextEditingController(text: existing?.classroom ?? '');
    _weeksCtrl = TextEditingController(
      text: existing?.weekSpec.rawText.isNotEmpty == true
          ? existing!.weekSpec.rawText
          : '1-16(周)',
    );
    _codeCtrl = TextEditingController(text: existing?.courseCode ?? '');
    _weekday = (existing?.weekday ?? 1).clamp(1, 7);
    _startSec =
        (existing?.startSection ?? 1).clamp(1, ScheduleTimeFormat.maxSection);
    _endSec = ScheduleTimeFormat.isNoonSection(_startSec)
        ? ScheduleTimeFormat.noonSection
        : (existing?.endSection ?? 2)
            .clamp(_startSec, ScheduleTimeFormat.totalSections);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _teacherCtrl.dispose();
    _roomCtrl.dispose();
    _weeksCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    return AlertDialog(
      title: Text(existing == null ? context.l10n.custom16 : context.l10n.custom17),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: context.l10n.custom18,
                errorText: _nameError,
              ),
            ),
            TextField(
              controller: _roomCtrl,
              decoration: InputDecoration(labelText: context.l10n.custom19),
            ),
            TextField(
              controller: _teacherCtrl,
              decoration: InputDecoration(labelText: context.l10n.custom20),
            ),
            TextField(
              controller: _weeksCtrl,
              decoration: InputDecoration(
                labelText: context.l10n.custom21,
                hintText: context.l10n.custom22,
                errorText: _weeksError,
              ),
            ),
            TextField(
              controller: _codeCtrl,
              decoration: InputDecoration(labelText: context.l10n.custom23),
            ),
            DropdownButtonFormField<int>(
              initialValue: _weekday,
              decoration: InputDecoration(labelText: context.l10n.custom24),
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
                    decoration: InputDecoration(labelText: context.l10n.custom32),
                    items: [
                      for (var s = 1;
                          s <= ScheduleTimeFormat.totalSections;
                          s++)
                        DropdownMenuItem(
                          value: s,
                          child: Text(
                            context.l10n.custom33(s, ScheduleTimeFormat.sectionAt(s).start, ScheduleTimeFormat.sectionAt(s).end),
                          ),
                        ),
                      DropdownMenuItem(
                        value: ScheduleTimeFormat.noonSection,
                        child: Text(
                          context.l10n.custom34(ScheduleTimeFormat.noonSectionTime.start, ScheduleTimeFormat.noonSectionTime.end),
                        ),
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
                    decoration: InputDecoration(labelText: context.l10n.custom35),
                    items: ScheduleTimeFormat.isNoonSection(_startSec)
                        ? [
                            DropdownMenuItem(
                              value: ScheduleTimeFormat.noonSection,
                              child: Text(
                                context.l10n.custom36(ScheduleTimeFormat.noonSectionTime.start, ScheduleTimeFormat.noonSectionTime.end),
                              ),
                            ),
                          ]
                        : [
                            for (var s = _startSec;
                                s <= ScheduleTimeFormat.totalSections;
                                s++)
                              DropdownMenuItem(
                                value: s,
                                child: Text(
                                  context.l10n.custom37(s, ScheduleTimeFormat.sectionAt(s).start, ScheduleTimeFormat.sectionAt(s).end),
                                ),
                              ),
                          ],
                    onChanged: (v) => setState(() => _endSec = v ?? _endSec),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.custom38),
        ),
        FilledButton(
          onPressed: () {
            final name = _nameCtrl.text.trim();
            final spec = WeekSpec.parse(_weeksCtrl.text.trim());
            setState(() {
              _nameError = name.isEmpty ? context.l10n.customNameMissing : null;
              _weeksError =
                  spec.isEmpty ? context.l10n.customWeeksInvalid : null;
            });
            if (name.isEmpty || spec.isEmpty) return;
            final course = CourseBlockData(
              id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
              name: name,
              courseCode: _codeCtrl.text.trim(),
              teacher: _teacherCtrl.text.trim(),
              classroom: _roomCtrl.text.trim(),
              weekday: _weekday,
              startSection: _startSec,
              endSection: _endSec,
              weekSpec: spec,
              // Not editable here, so they must not get lost.
              credits: existing?.credits,
              category: existing?.category,
              groupName: existing?.groupName,
              note: existing?.note,
              isCustom: true,
            );
            Navigator.pop(context, course.copyWith(id: existing?.id));
          },
          child: Text(context.l10n.custom39),
        ),
      ],
    );
  }
}
