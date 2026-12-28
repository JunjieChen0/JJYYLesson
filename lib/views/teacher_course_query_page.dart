import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../data/schedule_time_format.dart';
import '../models/course_block_data.dart';
import '../models/public_course_query.dart';
import '../models/teaching_summary.dart';
import '../services/njust_public_query_service.dart';
import '../services/njust_session.dart';
import '../widgets/liquid_glass.dart';
import '../l10n/l10n.dart';
import '../widgets/donate_action_button.dart';
import '../widgets/stat_widgets.dart';
import '../widgets/student_affairs_widgets.dart';

/// Queries QiangZhi public teacher (`kbxx_teacher`) or course (`kbxx_kc`) schedules.
class TeacherCourseQueryPage extends StatefulWidget {
  const TeacherCourseQueryPage({super.key, this.teacherName});

  /// Looked up right away.
  final String? teacherName;

  @override
  State<TeacherCourseQueryPage> createState() => _TeacherCourseQueryPageState();
}

class _TeacherCourseQueryPageState extends State<TeacherCourseQueryPage> {
  final TextEditingController _keywordCtrl = TextEditingController();
  PublicScheduleQueryMode _mode = PublicScheduleQueryMode.teacher;
  bool _gridView = false;
  bool _loading = false;
  String? _error;
  PublicScheduleQueryResult? _result;
  /// Teacher list from JWC, fetched once per page visit.
  TeacherDirectory? _directory;
  List<TeacherRef> _candidates = const [];

  List<String> get _dayLabels =>
      [for (var d = 1; d <= 7; d++) context.l10n.weekdayChip(d)];

  @override
  void initState() {
    super.initState();
    if (widget.teacherName case final name?) {
      _keywordCtrl.text = name;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _search();
      });
    }
  }

  @override
  void dispose() {
    _keywordCtrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final kw = _keywordCtrl.text.trim();
    if (kw.isEmpty) {
      setState(() => _error = context.l10n.teacherQ7);
      return;
    }
    final controller = AppScope.of(context);
    if (controller.loginViewModel.isDemoMode) {
      setState(() {
        _result = null;
        _candidates = const [];
        _error = context.l10n.teacherQDemo;
      });
      return;
    }
    await _runQuery(() async {
      final service = NjustPublicQueryService(controller.session);
      final sem = controller.scheduleViewModel.schedule.semester;
      if (_mode == PublicScheduleQueryMode.course) {
        return service.queryCourseSchedule(
          keyword: kw,
          semester: sem.isNotEmpty ? sem : null,
        );
      }
      final directory =
          _directory ??= await service.fetchTeacherDirectory();
      final matches =
          NjustPublicQueryService.matchTeachers(directory.teachers, kw);
      final exact = matches
          .where((t) => t.name.toLowerCase() == kw.toLowerCase())
          .toList();
      // A full name goes straight to the timetable (same-name teachers are
      // merged); a fragment matching several people needs a pick first.
      final targets = exact.isNotEmpty
          ? exact
          : (matches.length == 1 ? matches : const <TeacherRef>[]);
      if (targets.isEmpty) {
        if (mounted) {
          setState(() {
            _candidates = matches.take(_maxCandidates).toList();
            if (matches.isEmpty) _error = context.l10n.teacherQNoTeacher(kw);
          });
        }
        return null;
      }
      return _queryTeachers(service, targets, sem, directory.semester);
    });
  }

  /// Max teachers offered when a name fragment matches several people.
  static const int _maxCandidates = 30;

  Future<PublicScheduleQueryResult> _queryTeachers(
    NjustPublicQueryService service,
    List<TeacherRef> teachers,
    String scheduleSemester,
    String formSemester,
  ) async {
    final semester =
        scheduleSemester.isNotEmpty ? scheduleSemester : formSemester;
    final courses = <CourseBlockData>[];
    for (final t in teachers) {
      final res =
          await service.queryTeacherSchedule(teacher: t, semester: semester);
      courses.addAll(res.courses);
    }
    return PublicScheduleQueryResult(
      mode: PublicScheduleQueryMode.teacher,
      keyword: teachers.first.name,
      semester: semester,
      courses: courses,
    );
  }

  Future<void> _pickTeacher(TeacherRef teacher) async {
    final controller = AppScope.of(context);
    await _runQuery(
      () => _queryTeachers(
        NjustPublicQueryService(controller.session),
        [teacher],
        controller.scheduleViewModel.schedule.semester,
        _directory?.semester ?? '',
      ),
    );
  }

  /// Runs [query] with loading/error handling. A null result means the query
  /// already set its own state (e.g. teacher candidates to pick from).
  Future<void> _runQuery(
    Future<PublicScheduleQueryResult?> Function() query,
  ) async {
    final loginVm = AppScope.of(context).loginViewModel;
    setState(() {
      _loading = true;
      _error = null;
      _candidates = const [];
      // Drop the previous lookup so a failed search never shows stale rows.
      _result = null;
    });
    try {
      final res = await loginVm.runWithAutoRelogin(query);
      if (!mounted || res == null) return;
      setState(() {
        _result = res;
        if (res.courses.isEmpty) {
          _error = context.l10n.teacherQ8;
        }
      });
    } on IdsLoginException catch (e) {
      if (mounted) {
        setState(() => _error = context.l10n.teacherQ9(e.message));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = context.l10n.teacherQ10(e));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addCourseToSchedule(CourseBlockData course) async {
    final controller = AppScope.of(context);
    final customCourse = course.copyWith(
      id: 'pub_custom_${DateTime.now().microsecondsSinceEpoch}',
      isCustom: true,
      note: _mode == PublicScheduleQueryMode.teacher
          ? context.l10n.teacherQAuditNoteTeacher
          : context.l10n.teacherQAuditNoteCourse,
    );
    await controller.scheduleViewModel.addCustomCourse(customCourse);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.teacherQ12(course.name))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final liquidGlass = controller.settingsViewModel.settings.liquidGlass;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final courses = _result?.courses ?? const <CourseBlockData>[];

    return Stack(
      fit: StackFit.expand,
      children: [
        if (liquidGlass) const LiquidGlassBackdrop(),
        Scaffold(
          backgroundColor: liquidGlass ? Colors.transparent : null,
          appBar: AppBar(
            flexibleSpace:
                liquidGlass ? const LiquidGlassAppBarBackground() : null,
            title: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(context.l10n.teacherQ13),
            ),
            actions: [
              if (courses.isNotEmpty)
                IconButton(
                  tooltip: _gridView ? context.l10n.teacherQ14 : context.l10n.teacherQ15,
                  icon: Icon(
                    _gridView
                        ? Icons.view_list_rounded
                        : Icons.grid_view_rounded,
                  ),
                  onPressed: () => setState(() => _gridView = !_gridView),
                ),
              const DonateActionButton(),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
            children: [
              SegmentedButton<PublicScheduleQueryMode>(
                showSelectedIcon: false,
                segments: [
                  for (final m in PublicScheduleQueryMode.values)
                    ButtonSegment(
                      value: m,
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(m.label),
                      ),
                    ),
                ],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() {
                  _mode = s.first;
                  _error = null;
                  _candidates = const [];
                  // Results belong to the old mode; adding them would tag
                  // the course with the wrong audit note.
                  _result = null;
                }),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _keywordCtrl,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _search(),
                      decoration: InputDecoration(
                        labelText: _mode.hint,
                        prefixIcon: const Icon(Icons.search_rounded),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _loading ? null : _search,
                    child: _loading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(context.l10n.teacherQ16),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.teacherQ17,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Card(
                  color: scheme.errorContainer.withValues(alpha: 0.65),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      _error!,
                      style: TextStyle(color: scheme.onErrorContainer),
                    ),
                  ),
                ),
              ],
              if (_candidates.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  context.l10n.teacherQPickTeacher(_candidates.length),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in _candidates)
                      ActionChip(
                        label: Text(t.name),
                        onPressed: _loading ? null : () => _pickTeacher(t),
                      ),
                  ],
                ),
              ],
              if (courses.isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      context.l10n.teacherQ18(courses.length, _result!.semester),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildSummary(context, courses),
                if (_gridView)
                  _buildWeeklyGrid(context, courses, scheme)
                else
                  for (final c in courses)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(
                          c.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          context.l10n.teacherQ19(_dayLabels[(c.weekday - 1).clamp(0, 6)], c.startSection, c.endSection, c.weekSpec.rawText.isNotEmpty ? ' · ${c.weekSpec.rawText}' : '', c.classroom.isNotEmpty ? ' · ${c.classroom}' : '', c.teacher.isNotEmpty ? ' · ${c.teacher}' : ''),
                        ),
                        trailing: IconButton(
                          tooltip: context.l10n.teacherQ20,
                          icon: Icon(
                            Icons.add_circle_outline_rounded,
                            color: scheme.primary,
                          ),
                          onPressed: () => _addCourseToSchedule(c),
                        ),
                      ),
                    ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// How many courses to show in the summary; the rest is in the list.
  static const int _maxSummaryCourses = 6;

  Widget _buildSummary(BuildContext context, List<CourseBlockData> courses) {
    final l10n = context.l10n;
    final summary = TeachingSummary.of(courses);
    final most = summary.courses.first.sections;
    return XgCard(
      title: l10n.teacherQStats,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StatNumbers([
            (label: l10n.teacherQStatCourses, value: '${summary.courses.length}'),
            if (_mode == PublicScheduleQueryMode.course)
              (label: l10n.teacherQStatTeachers, value: '${summary.teachers}'),
            (label: l10n.teacherQStatSections, value: '${summary.sections}'),
            if (summary.busiestWeekday case final day?)
              (label: l10n.teacherQStatBusiest, value: _dayLabels[day - 1]),
          ]),
          const SizedBox(height: 8),
          for (final (:name, :sections)
              in summary.courses.take(_maxSummaryCourses))
            StatBar(
              label: name,
              note: l10n.teacherQStatSectionCount(sections),
              share: most == 0 ? 0 : sections / most,
            ),
        ],
      ),
    );
  }

  Widget _buildWeeklyGrid(
    BuildContext context,
    List<CourseBlockData> courses,
    ColorScheme scheme,
  ) {
    return LiquidGlassCard(
      enabled: false,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columnSpacing: 12,
            headingRowHeight: 34,
            dataRowMinHeight: 54,
            dataRowMaxHeight: 92,
            columns: [
              DataColumn(label: Text(context.l10n.teacherQ21)),
              for (var d = 1; d <= 7; d++)
                DataColumn(label: Text(context.l10n.teacherQ22(_dayLabels[d - 1]))),
            ],
            rows: [
              for (final period in ScheduleTimeFormat.bigSections)
                DataRow(
                  cells: [
                    DataCell(
                      Text(
                        '${period.startSection}-${period.endSection}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    for (var d = 1; d <= 7; d++)
                      DataCell(
                        SizedBox(
                          width: 96,
                          child: () {
                            final matched = courses
                                .where(
                                  (c) =>
                                      c.weekday == d &&
                                      c.startSection <= period.endSection &&
                                      c.endSection >= period.startSection,
                                )
                                .toList();
                            if (matched.isEmpty) {
                              return Text(
                                '-',
                                style: TextStyle(color: scheme.outlineVariant),
                              );
                            }
                            final first = matched.first;
                            return InkWell(
                              onTap: () => _addCourseToSchedule(first),
                              child: Text(
                                '${first.name}\n${first.classroom}',
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            );
                          }(),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
