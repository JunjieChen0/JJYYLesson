import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../data/schedule_time_format.dart';
import '../models/course_block_data.dart';
import '../models/week_spec.dart';
import '../l10n/l10n.dart';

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
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final teacherCtrl = TextEditingController(text: existing?.teacher ?? '');
    final roomCtrl = TextEditingController(text: existing?.classroom ?? '');
    final weeksCtrl = TextEditingController(
      text: existing?.weekSpec.rawText.isNotEmpty == true
          ? existing!.weekSpec.rawText
          : '1-16(周)',
    );
    final codeCtrl = TextEditingController(text: existing?.courseCode ?? '');
    var weekday = (existing?.weekday ?? 1).clamp(1, 7);
    var startSec =
        (existing?.startSection ?? 1).clamp(1, ScheduleTimeFormat.maxSection);
    var endSec = ScheduleTimeFormat.isNoonSection(startSec)
        ? ScheduleTimeFormat.noonSection
        : (existing?.endSection ?? 2)
            .clamp(startSec, ScheduleTimeFormat.totalSections);

    final saved = await showDialog<CourseBlockData>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? context.l10n.custom16 : context.l10n.custom17),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(labelText: context.l10n.custom18),
                ),
                TextField(
                  controller: roomCtrl,
                  decoration: InputDecoration(labelText: context.l10n.custom19),
                ),
                TextField(
                  controller: teacherCtrl,
                  decoration: InputDecoration(labelText: context.l10n.custom20),
                ),
                TextField(
                  controller: weeksCtrl,
                  decoration: InputDecoration(
                    labelText: context.l10n.custom21,
                    hintText: context.l10n.custom22,
                  ),
                ),
                TextField(
                  controller: codeCtrl,
                  decoration: InputDecoration(labelText: context.l10n.custom23),
                ),
                DropdownButtonFormField<int>(
                  initialValue: weekday,
                  decoration: InputDecoration(labelText: context.l10n.custom24),
                  items: [
                    for (var d = 1; d <= 7; d++)
                      DropdownMenuItem(
                        value: d,
                        child: Text(context.l10n.weekdayShort(d)),
                      ),
                  ],
                  onChanged: (v) => setState(() => weekday = v ?? weekday),
                ),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: startSec,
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
                          startSec = v ?? startSec;
                          if (ScheduleTimeFormat.isNoonSection(startSec)) {
                            endSec = ScheduleTimeFormat.noonSection;
                          } else if (ScheduleTimeFormat.isNoonSection(endSec) ||
                              endSec < startSec) {
                            endSec = startSec;
                          }
                        }),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: endSec,
                        decoration: InputDecoration(labelText: context.l10n.custom35),
                        items: ScheduleTimeFormat.isNoonSection(startSec)
                            ? [
                                DropdownMenuItem(
                                  value: ScheduleTimeFormat.noonSection,
                                  child: Text(
                                    context.l10n.custom36(ScheduleTimeFormat.noonSectionTime.start, ScheduleTimeFormat.noonSectionTime.end),
                                  ),
                                ),
                              ]
                            : [
                                for (var s = startSec;
                                    s <= ScheduleTimeFormat.totalSections;
                                    s++)
                                  DropdownMenuItem(
                                    value: s,
                                    child: Text(
                                      context.l10n.custom37(s, ScheduleTimeFormat.sectionAt(s).start, ScheduleTimeFormat.sectionAt(s).end),
                                    ),
                                  ),
                              ],
                        onChanged: (v) => setState(() => endSec = v ?? endSec),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.l10n.custom38),
            ),
            FilledButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                final spec = WeekSpec.parse(weeksCtrl.text.trim());
                if (spec.isEmpty) return;
                Navigator.pop(
                  ctx,
                  CourseBlockData(
                    id: existing?.id ??
                        'custom_${DateTime.now().microsecondsSinceEpoch}',
                    name: name,
                    courseCode: codeCtrl.text.trim(),
                    teacher: teacherCtrl.text.trim(),
                    classroom: roomCtrl.text.trim(),
                    weekday: weekday,
                    startSection: startSec,
                    endSection: endSec,
                    weekSpec: spec,
                    isCustom: true,
                  ),
                );
              },
              child: Text(context.l10n.custom39),
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();
    teacherCtrl.dispose();
    roomCtrl.dispose();
    weeksCtrl.dispose();
    codeCtrl.dispose();

    if (saved != null) {
      if (existing == null) {
        await vm.addCustomCourse(saved);
      } else {
        await vm.updateCustomCourse(saved);
      }
    }
  }
}
