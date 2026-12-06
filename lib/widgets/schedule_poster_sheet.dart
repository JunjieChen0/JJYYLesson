import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';

import '../app/app_scope.dart';
import '../data/app_type_scale.dart';
import '../data/course_color_sets.dart';
import '../data/schedule_time_format.dart';
import '../models/course_block_data.dart';
import '../services/gallery_saver_service.dart';
import '../l10n/l10n.dart';

enum SchedulePosterMode {
  shareCard,
  lockWallpaper;

  String get label => switch (this) {
        SchedulePosterMode.shareCard => appL10n.posterModeShareCard,
        SchedulePosterMode.lockWallpaper => appL10n.posterModeWallpaper,
      };
}

class SchedulePosterSheet extends StatefulWidget {
  const SchedulePosterSheet({super.key, required this.selectedWeek});

  final int selectedWeek;

  static Future<void> show(
    BuildContext context, {
    required int selectedWeek,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SchedulePosterSheet(selectedWeek: selectedWeek),
    );
  }

  @override
  State<SchedulePosterSheet> createState() => _SchedulePosterSheetState();
}

class _SchedulePosterSheetState extends State<SchedulePosterSheet> {
  final GlobalKey _posterKey = GlobalKey();
  SchedulePosterMode _mode = SchedulePosterMode.shareCard;
  bool _showClassroom = true;
  bool _showWeekend = true;
  bool _darkPoster = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _darkPoster = Theme.of(context).brightness == Brightness.dark;
  }

  Future<void> _exportPoster() async {
    if (_saving) return;
    final l10n = context.l10n;
    setState(() => _saving = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary = _posterKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError(l10n.schedulePoster2);
      }
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError(l10n.schedulePoster3);
      }
      final bytes = byteData.buffer.asUint8List();
      final prefix = _mode == SchedulePosterMode.lockWallpaper
          ? 'jjyy_wallpaper'
          : 'jjyy_schedule';
      final fileName =
          '${prefix}_w${widget.selectedWeek}_${DateTime.now().millisecondsSinceEpoch}.png';
      final result = await GallerySaverService.saveImage(
        bytes: bytes,
        fileName: fileName,
        mimeType: 'image/png',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
      if (result.saved) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.schedulePoster4(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final scheduleVm = controller.scheduleViewModel;
    final settings = controller.settingsViewModel.settings;
    final week = widget.selectedWeek;
    final courses = scheduleVm.coursesForWeek(week);
    final effectiveStart = scheduleVm.schedule.effectiveSemesterStart(
      overrideStart: settings.semesterStartDate,
    );
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n.schedulePoster5,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  FilledButton.icon(
                    key: const ValueKey('poster_save_btn'),
                    onPressed: _saving ? null : _exportPoster,
                    icon: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_alt_rounded, size: 18),
                    label: Text(_saving ? context.l10n.schedulePoster6 : context.l10n.schedulePoster7),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<SchedulePosterMode>(
                  showSelectedIcon: false,
                  segments: [
                    for (final m in SchedulePosterMode.values)
                      ButtonSegment<SchedulePosterMode>(
                        value: m,
                        label: Text(m.label),
                      ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (s) => setState(() => _mode = s.first),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  FilterChip(
                    label: Text(context.l10n.schedulePoster8),
                    selected: _showClassroom,
                    visualDensity: VisualDensity.compact,
                    onSelected: (v) => setState(() => _showClassroom = v),
                  ),
                  FilterChip(
                    label: Text(context.l10n.schedulePoster9),
                    selected: _showWeekend,
                    visualDensity: VisualDensity.compact,
                    onSelected: (v) => setState(() => _showWeekend = v),
                  ),
                  FilterChip(
                    label: Text(context.l10n.schedulePoster10),
                    selected: _darkPoster,
                    visualDensity: VisualDensity.compact,
                    onSelected: (v) => setState(() => _darkPoster = v),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Flexible(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: RepaintBoundary(
                          key: _posterKey,
                          child: _SchedulePosterCanvas(
                            semester: scheduleVm.schedule.semester,
                            week: week,
                            semesterStart: effectiveStart,
                            courses: courses,
                            colorSetId: settings.colorSetId,
                            colorOverrides: settings.courseColorOverrides,
                            mode: _mode,
                            showClassroom: _showClassroom,
                            showWeekend: _showWeekend,
                            darkPoster: _darkPoster,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SchedulePosterCanvas extends StatelessWidget {
  const _SchedulePosterCanvas({
    required this.semester,
    required this.week,
    required this.semesterStart,
    required this.courses,
    required this.colorSetId,
    required this.colorOverrides,
    required this.mode,
    required this.showClassroom,
    required this.showWeekend,
    required this.darkPoster,
  });

  final String semester;
  final int week;
  final DateTime semesterStart;
  final List<CourseBlockData> courses;
  final String colorSetId;
  final Map<String, String> colorOverrides;
  final SchedulePosterMode mode;
  final bool showClassroom;
  final bool showWeekend;
  final bool darkPoster;

  @override
  Widget build(BuildContext context) {
    final palette = CourseColorSets.byId(colorSetId);
    final seed = palette.seedColor;
    final isWallpaper = mode == SchedulePosterMode.lockWallpaper;
    const width = 420.0;
    final height = isWallpaper ? 900.0 : 650.0;
    final dayCount = showWeekend ? 7 : 5;
    final brightness = darkPoster ? Brightness.dark : Brightness.light;
    final bgTop = darkPoster
        ? Color.lerp(const Color(0xFF0A0F18), seed, 0.22)!
        : Color.lerp(const Color(0xFFF3F7FD), seed, 0.14)!;
    final bgBottom = darkPoster
        ? Color.lerp(const Color(0xFF111827), seed, 0.12)!
        : Color.lerp(const Color(0xFFFFFFFF), seed, 0.06)!;
    final titleFg =
        darkPoster ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final mutedFg =
        darkPoster ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final lineColor =
        darkPoster ? Colors.white.withValues(alpha: 0.10) : Colors.black.withValues(alpha: 0.08);

    final monday = DateTime(
      semesterStart.year,
      semesterStart.month,
      semesterStart.day - (semesterStart.weekday - DateTime.monday),
    );
    final weekStart =
        DateTime(monday.year, monday.month, monday.day + (week - 1) * 7);
    final weekEnd =
        DateTime(weekStart.year, weekStart.month, weekStart.day + 6);

    final topSpacer = isWallpaper ? 156.0 : 18.0;
    const axisWidth = 28.0;
    final gridWidth = width - 24.0 - axisWidth;
    final colWidth = gridWidth / dayCount;
    final gridHeight = isWallpaper ? 620.0 : 510.0;
    final rowHeight = gridHeight / 13.0;

    final visibleCourses = courses
        .where((c) => c.weekday >= 1 && c.weekday <= dayCount)
        .toList();

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [bgTop, bgBottom],
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: topSpacer),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.schedulePoster18(week, semester.isNotEmpty ? ' · $semester' : ''),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: titleFg,
                  ),
                ),
              ),
              Text(
                '${weekStart.month}/${weekStart.day}-${weekEnd.month}/${weekEnd.day}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: mutedFg,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Weekday header
          Row(
            children: [
              const SizedBox(width: axisWidth),
              for (var d = 0; d < dayCount; d++)
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        context.l10n.weekdayShort(d + 1),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: titleFg,
                        ),
                      ),
                      Text(
                        '${weekStart.add(Duration(days: d)).month}/${weekStart.add(Duration(days: d)).day}',
                        style: TextStyle(fontSize: AppTypeScale.micro, color: mutedFg),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: gridHeight,
            child: Stack(
              children: [
                // Lines + period numbers
                for (var s = 0; s < 13; s++)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: s * rowHeight,
                    height: rowHeight,
                    child: Row(
                      children: [
                        SizedBox(
                          width: axisWidth,
                          child: Center(
                            child:                             Text(
                              '${s + 1}',
                              style: TextStyle(
                                fontSize: AppTypeScale.micro,
                                fontWeight: FontWeight.w600,
                                color: mutedFg,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border(
                                top: BorderSide(color: lineColor, width: 0.7),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                // Vertical column lines
                for (var d = 0; d <= dayCount; d++)
                  Positioned(
                    left: axisWidth + d * colWidth,
                    top: 0,
                    bottom: 0,
                    child: Container(width: 0.7, color: lineColor),
                  ),
                // Courses
                for (final course in visibleCourses)
                  () {
                    final startSec = ScheduleTimeFormat.isNoonSection(
                      course.startSection,
                    )
                        ? 5
                        : course.startSection.clamp(1, 13);
                    final endSec = ScheduleTimeFormat.isNoonSection(
                      course.endSection,
                    )
                        ? 6
                        : math.max(startSec, course.endSection.clamp(1, 13));
                    final left =
                        axisWidth + (course.weekday - 1) * colWidth + 2;
                    final top = (startSec - 1) * rowHeight + 1.5;
                    final boxHeight =
                        (endSec - startSec + 1) * rowHeight - 3.0;
                    final bg = CourseColorSets.colorForCourse(
                      course.name,
                      setId: colorSetId,
                      overrideHex: colorOverrides[course.name],
                      brightness: brightness,
                    );
                    final fg = CourseColorSets.foregroundFor(bg);
                    return Positioned(
                      left: left,
                      top: top,
                      width: colWidth - 4,
                      height: boxHeight,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: bg.withValues(alpha: darkPoster ? 0.88 : 0.94),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              course.name,
                              maxLines: (endSec - startSec >= 2) ? 3 : 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: AppTypeScale.micro,
                                height: 1.15,
                                fontWeight: FontWeight.w700,
                                color: fg,
                              ),
                            ),
                            if (showClassroom &&
                                course.classroom.isNotEmpty &&
                                boxHeight >= 34) ...[
                              const SizedBox(height: 2),
                              Text(
                                '@${course.classroom}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: AppTypeScale.micro,
                                  height: 1.1,
                                  color: fg.withValues(alpha: 0.85),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }(),
              ],
            ),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  context.l10n.schedulePoster20,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: mutedFg,
                  ),
                ),
                Text(
                  context.l10n.schedulePoster21(visibleCourses.length),
                  style: TextStyle(fontSize: 10.5, color: mutedFg),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
