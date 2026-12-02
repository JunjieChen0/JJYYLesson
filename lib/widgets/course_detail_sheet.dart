import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../data/course_color_sets.dart';
import '../data/schedule_time_format.dart';
import '../models/course_adjustment.dart';
import '../models/course_block_data.dart';

class CourseDetailSheet extends StatelessWidget {
  const CourseDetailSheet({
    super.key,
    required this.coursesAtSlot,
    required this.selectedWeek,
    this.onEditCustom,
  });

  final List<CourseBlockData> coursesAtSlot;
  final int selectedWeek;
  final ValueChanged<CourseBlockData>? onEditCustom;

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
    final settings = controller.settingsViewModel.settings;
    final palette = CourseColorSets.byId(settings.colorSetId).colors;
    const weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        child: ListView.separated(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          itemCount: coursesAtSlot.length,
          separatorBuilder: (_, __) => const Divider(height: 28),
          itemBuilder: (context, idx) {
            final course = coursesAtSlot[idx];
            final timeRange = ScheduleTimeFormat.timeRangeFor(
              course.startSection,
              course.endSection,
            );
            final currentOverride = settings.courseColorOverrides[course.name];

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        course.name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                    if (course.category != null && course.category!.isNotEmpty)
                      Chip(
                        label: Text(course.category!),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                _detailRow(
                  Icons.access_time_rounded,
                  '${weekdays[(course.weekday - 1).clamp(0, 6)]} '
                  '${ScheduleTimeFormat.formatSectionSummary(course.startSection, course.endSection)} '
                  '($timeRange 北京时间)',
                ),
                _detailRow(
                  Icons.date_range_rounded,
                  '周次: ${course.weekSpec.rawText.isNotEmpty ? course.weekSpec.rawText : course.weekSpec.formatCompact()}',
                ),
                if (course.classroom.isNotEmpty)
                  _detailRow(Icons.location_on_outlined, '教室: ${course.classroom}'),
                if (course.teacher.isNotEmpty)
                  _detailRow(Icons.person_outline, '教师: ${course.teacher}'),
                if (course.courseCode.isNotEmpty)
                  _detailRow(Icons.tag_rounded, '课程编号: ${course.courseCode}'),
                if (course.credits != null)
                  _detailRow(Icons.school_outlined, '学分: ${course.credits}'),
                if (course.groupName != null && course.groupName!.isNotEmpty)
                  _detailRow(Icons.group_outlined, '分组: ${course.groupName}'),
                if (course.note != null && course.note!.isNotEmpty)
                  _detailRow(Icons.notes_rounded, '备注: ${course.note}'),
                const SizedBox(height: 12),
                Text(
                  '卡片专属配色',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      label: const Text('默认'),
                      onPressed: () {
                        controller.settingsViewModel
                            .setCourseColorOverride(course.name, null);
                      },
                    ),
                    for (final c in palette)
                      GestureDetector(
                        onTap: () {
                          controller.settingsViewModel.setCourseColorOverride(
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
                              color: currentOverride == CourseColorSets.toHex(c)
                                  ? Theme.of(context).colorScheme.primary
                                  : Colors.black26,
                              width: currentOverride == CourseColorSets.toHex(c)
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
                      icon: const Icon(Icons.event_busy_outlined, size: 18),
                      label: Text('第$selectedWeek周停课'),
                      onPressed: () async {
                        await controller.scheduleViewModel.addAdjustment(
                          CourseAdjustment(
                            id: 'adj_${DateTime.now().microsecondsSinceEpoch}',
                            courseId: course.id,
                            courseName: course.name,
                            kind: CourseAdjustmentKind.cancel,
                            fromWeek: selectedWeek,
                            reason: '单周停课',
                          ),
                        );
                        if (context.mounted) Navigator.pop(context);
                      },
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                      label: const Text('单周调课'),
                      onPressed: () async {
                        await _promptQuickMove(context, course);
                      },
                    ),
                    if (course.isCustom && onEditCustom != null)
                      FilledButton.tonalIcon(
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('编辑'),
                        onPressed: () {
                          Navigator.pop(context);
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
  }

  Future<void> _promptQuickMove(
    BuildContext context,
    CourseBlockData course,
  ) async {
    final controller = AppScope.of(context);
    var toWeek = selectedWeek;
    var weekday = course.weekday;
    var startSec = course.startSection.clamp(1, ScheduleTimeFormat.maxSection);
    var endSec = startSec == ScheduleTimeFormat.noonSection
        ? ScheduleTimeFormat.noonSection
        : course.endSection.clamp(startSec, ScheduleTimeFormat.totalSections);
    final roomCtrl = TextEditingController(text: course.classroom);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('调课：${course.name}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('将第$selectedWeek周课程调整到：'),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: toWeek,
                  decoration: const InputDecoration(labelText: '目标周次'),
                  items: [
                    for (var w = 1; w <= 20; w++)
                      DropdownMenuItem(value: w, child: Text('第$w周')),
                  ],
                  onChanged: (v) => setState(() => toWeek = v ?? toWeek),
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
                            DropdownMenuItem(value: s, child: Text('第$s节')),
                          const DropdownMenuItem(
                            value: ScheduleTimeFormat.noonSection,
                            child: Text('中午 (第14节)'),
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
                            ? const [
                                DropdownMenuItem(
                                  value: ScheduleTimeFormat.noonSection,
                                  child: Text('中午 (第14节)'),
                                ),
                              ]
                            : [
                                for (var s = startSec;
                                    s <= ScheduleTimeFormat.totalSections;
                                    s++)
                                  DropdownMenuItem(
                                    value: s,
                                    child: Text('第$s节'),
                                  ),
                              ],
                        onChanged: (v) => setState(() => endSec = v ?? endSec),
                      ),
                    ),
                  ],
                ),
                TextField(
                  controller: roomCtrl,
                  decoration: const InputDecoration(labelText: '新教室（可选）'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('确认调课'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      await controller.scheduleViewModel.addAdjustment(
        CourseAdjustment(
          id: 'adj_${DateTime.now().microsecondsSinceEpoch}',
          courseId: course.id,
          courseName: course.name,
          kind: CourseAdjustmentKind.move,
          fromWeek: selectedWeek,
          toWeek: toWeek,
          newWeekday: weekday,
          newStartSection: startSec,
          newEndSection: endSec,
          newClassroom: roomCtrl.text.trim(),
          reason: '手动调课',
        ),
      );
      if (context.mounted) Navigator.pop(context);
    }
    roomCtrl.dispose();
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
