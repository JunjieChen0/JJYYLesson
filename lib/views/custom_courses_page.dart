import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../data/schedule_time_format.dart';
import '../models/course_block_data.dart';
import '../models/week_spec.dart';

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
          title: const Text('自定义课程与调课'),
          bottom: const TabBar(
            tabs: [
              Tab(text: '自定义课程'),
              Tab(text: '调课 / 停课记录'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openCourseEditor(),
          icon: const Icon(Icons.add),
          label: const Text('添加课程'),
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
      return const Center(
        child: Text('暂无自定义课程，点击右下角添加'),
      );
    }
    const weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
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
      return const Center(
        child: Text('暂无停课或调课记录\n可在课表点击任意课程卡片发起调课'),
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
                  ? '第${adj.fromWeek}周 -> 第${adj.toWeek}周 ${adj.reason}'
                  : '第${adj.fromWeek}周 ${adj.reason}',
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
          title: Text(existing == null ? '新增自定义课程' : '编辑自定义课程'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: '课程名称 *'),
                ),
                TextField(
                  controller: roomCtrl,
                  decoration: const InputDecoration(labelText: '上课教室'),
                ),
                TextField(
                  controller: teacherCtrl,
                  decoration: const InputDecoration(labelText: '任课教师'),
                ),
                TextField(
                  controller: weeksCtrl,
                  decoration: const InputDecoration(
                    labelText: '上课周次',
                    hintText: '例如：1-16(周) 或 1-15单',
                  ),
                ),
                TextField(
                  controller: codeCtrl,
                  decoration: const InputDecoration(labelText: '课程编号（用于自动分类）'),
                ),
                DropdownButtonFormField<int>(
                  initialValue: weekday,
                  decoration: const InputDecoration(labelText: '星期'),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('周一')),
                    DropdownMenuItem(value: 2, child: Text('周二')),
                    DropdownMenuItem(value: 3, child: Text('周三')),
                    DropdownMenuItem(value: 4, child: Text('周四')),
                    DropdownMenuItem(value: 5, child: Text('周五')),
                    DropdownMenuItem(value: 6, child: Text('周六')),
                    DropdownMenuItem(value: 7, child: Text('周日')),
                  ],
                  onChanged: (v) => setState(() => weekday = v ?? weekday),
                ),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: startSec,
                        decoration: const InputDecoration(labelText: '开始节'),
                        items: [
                          for (var s = 1;
                              s <= ScheduleTimeFormat.totalSections;
                              s++)
                            DropdownMenuItem(
                              value: s,
                              child: Text(
                                '第$s节 (${ScheduleTimeFormat.sectionAt(s).start}-${ScheduleTimeFormat.sectionAt(s).end})',
                              ),
                            ),
                          DropdownMenuItem(
                            value: ScheduleTimeFormat.noonSection,
                            child: Text(
                              '中午 (${ScheduleTimeFormat.noonSectionTime.start}-${ScheduleTimeFormat.noonSectionTime.end})',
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
                        decoration: const InputDecoration(labelText: '结束节'),
                        items: ScheduleTimeFormat.isNoonSection(startSec)
                            ? [
                                DropdownMenuItem(
                                  value: ScheduleTimeFormat.noonSection,
                                  child: Text(
                                    '中午 (${ScheduleTimeFormat.noonSectionTime.start}-${ScheduleTimeFormat.noonSectionTime.end})',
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
                                      '第$s节 (${ScheduleTimeFormat.sectionAt(s).start}-${ScheduleTimeFormat.sectionAt(s).end})',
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
              child: const Text('取消'),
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
              child: const Text('保存'),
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
