import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import '../data/schedule_time_format.dart';
import '../models/course_block_data.dart';
import '../models/curriculum_progress.dart';
import '../models/public_course_query.dart';
import '../models/week_spec.dart';
import 'njust_jwc_service.dart';
import 'njust_session.dart';

/// Client and HTML parsers for NJUST QiangZhi execution plan (`pyfa_query`)
/// and public teacher/course schedules (`kbxx_teacher`, `kbxx_kc`).
class NjustPublicQueryService {
  NjustPublicQueryService(this.session);

  final NjustSession session;

  static final Uri curriculumPlanUri = Uri.parse(
    'https://bkjw.njust.edu.cn/njlgdx/pyfa/pyfa_query',
  );
  static final Uri teacherQueryUri = Uri.parse(
    'https://bkjw.njust.edu.cn/njlgdx/kbcx/kbxx_teacher',
  );
  static final Uri teacherTimetableIfrUri = Uri.parse(
    'https://bkjw.njust.edu.cn/njlgdx/kbcx/kbxx_teacher_ifr',
  );
  static final Uri courseQueryUri = Uri.parse(
    'https://bkjw.njust.edu.cn/njlgdx/kbcx/kbxx_kc',
  );
  static final Uri courseTimetableIfrUri = Uri.parse(
    'https://bkjw.njust.edu.cn/njlgdx/kbcx/kbxx_kc_ifr',
  );

  /// Fetches the student's execution plan (`pyfa_query`) from JWC and extracts credit targets.
  Future<CurriculumTargetConfig?> fetchCurriculumPlanTargets() async {
    final html = await session.getHtml(
      curriculumPlanUri,
      headers: {
        'Referer': session.resolveTargetUri(NjustJwcService.xsMainUri).toString(),
      },
    );
    NjustJwcService.assertValidJwcPage(html, pageLabel: '培养方案');
    return parseCurriculumPlanHtml(html);
  }

  /// Parses QiangZhi execution plan (`pyfa_query`) HTML credit summary tables,
  /// accumulating multi-row modules within the same category instead of overwriting.
  static CurriculumTargetConfig? parseCurriculumPlanHtml(String html) {
    final doc = html_parser.parse(html);
    var totalTarget = 0.0;
    var requiredTarget = 0.0;
    var electiveTarget = 0.0;
    final categoryTargets = Map<String, double>.from(
      CurriculumTargetConfig.defaultCategoryTargets,
    );
    final seenCategories = <String>{};
    var foundAny = false;

    void accumulateCategory(String cat, double value) {
      if (seenCategories.add(cat)) {
        categoryTargets[cat] = value;
      } else {
        categoryTargets[cat] = (categoryTargets[cat] ?? 0.0) + value;
      }
      foundAny = true;
    }

    for (final row in doc.querySelectorAll('table tr')) {
      final cells = row
          .querySelectorAll('th, td')
          .map((e) => e.text.replaceAll(RegExp(r'\s+'), ' ').trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (cells.length < 2) continue;

      final label = cells.first;
      final nums = <double>[];
      for (final cell in cells.skip(1)) {
        final m = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(cell);
        if (m != null) {
          final v = double.tryParse(m.group(1)!);
          if (v != null && v > 0 && v <= 300) {
            nums.add(v);
          }
        }
      }
      if (nums.isEmpty) continue;
      final value = nums.first;

      if (RegExp(r'总计|合计|毕业最低|最低总学分').hasMatch(label)) {
        if (value >= 80) {
          totalTarget = value;
          foundAny = true;
        }
      } else if (label.contains('必修')) {
        requiredTarget += value;
        foundAny = true;
      } else if (label.contains('选修') && !label.contains('通识')) {
        electiveTarget += value;
        foundAny = true;
      }

      if (label.contains('通识') || label.contains('素质')) {
        accumulateCategory('通识素质', value);
      } else if (label.contains('体育')) {
        accumulateCategory('体育', value);
      } else if (label.contains('思政') || label.contains('思想政治')) {
        accumulateCategory('思政', value);
      } else if (label.contains('外语') || label.contains('英语')) {
        accumulateCategory('外语', value);
      } else if (label.contains('实验') || label.contains('实践')) {
        accumulateCategory('实验实践', value);
      } else if (label.contains('数学') ||
          label.contains('数理') ||
          label.contains('自然科学')) {
        accumulateCategory('数理基础', value);
      } else if (label.contains('专业')) {
        accumulateCategory('专业课', value);
      }
    }

    if (!foundAny) return null;
    final catSum = categoryTargets.values.fold<double>(0, (a, b) => a + b);
    final resolvedTotal = totalTarget > 0
        ? totalTarget
        : (requiredTarget + electiveTarget > 0
            ? requiredTarget + electiveTarget
            : (catSum > 0 ? catSum : 165.0));
    return CurriculumTargetConfig(
      totalRequiredCredits: resolvedTotal,
      requiredCourseCredits:
          requiredTarget > 0 ? requiredTarget : (resolvedTotal * 0.7),
      electiveCourseCredits:
          electiveTarget > 0 ? electiveTarget : (resolvedTotal * 0.3),
      categoryTargets: categoryTargets,
      syncedFromJwc: true,
      updatedAtIso: DateTime.now().toIso8601String(),
    );
  }

  /// Loads the school-wide teacher list (`select#jg0101id`) from the
  /// `kbxx_teacher` form, together with the term the form preselects.
  Future<TeacherDirectory> fetchTeacherDirectory() async {
    final html = await session.getHtml(teacherQueryUri, headers: _xsHeaders);
    NjustJwcService.assertValidJwcPage(
      html,
      pageLabel: PublicScheduleQueryMode.teacher.label,
    );
    return parseTeacherDirectoryHtml(html);
  }

  /// Fetches every page of one teacher's arrangements for [semester].
  ///
  /// JWC only filters by teacher ID (`jg0101id`); a name field is silently
  /// ignored and the unfiltered school-wide list comes back, so rows are also
  /// checked against the teacher's name as a guard.
  Future<PublicScheduleQueryResult> queryTeacherSchedule({
    required TeacherRef teacher,
    required String semester,
  }) async {
    final courses = <CourseBlockData>[];
    var totalPages = 1;
    for (var page = 1; page <= totalPages && page <= _maxTeacherPages; page++) {
      final html = await session.postFormHtml(
        teacherTimetableIfrUri,
        {
          'xnxqh': semester,
          'skyx': '',
          'jszc': '',
          'jg0101id': teacher.id,
          'zc1': '',
          'zc2': '',
          'jc1': '',
          'jc2': '',
          'pageIndex': '$page',
        },
        headers: {
          'Referer': session.resolveTargetUri(teacherQueryUri).toString(),
        },
      );
      NjustJwcService.assertValidJwcPage(
        html,
        pageLabel: PublicScheduleQueryMode.teacher.label,
      );
      final parsed = parseTeacherDataListHtml(html);
      totalPages = parsed.totalPages;
      courses.addAll(
        parsed.courses.where((c) => c.teacher.contains(teacher.name)),
      );
    }
    return PublicScheduleQueryResult(
      mode: PublicScheduleQueryMode.teacher,
      keyword: teacher.name,
      semester: semester,
      courses: courses,
    );
  }

  /// Queries the public course timetable (`kbxx_kc_ifr`) by course name.
  Future<PublicScheduleQueryResult> queryCourseSchedule({
    required String keyword,
    String? semester,
  }) async {
    final trimmed = keyword.trim();
    var term = (semester ?? '').trim();
    if (term.isEmpty) {
      final formHtml =
          await session.getHtml(courseQueryUri, headers: _xsHeaders);
      NjustJwcService.assertValidJwcPage(
        formHtml,
        pageLabel: PublicScheduleQueryMode.course.label,
      );
      term = _selectedTerm(html_parser.parse(formHtml));
    }
    final html = await session.postFormHtml(
      courseTimetableIfrUri,
      {
        'xnxqh': term,
        'skyx': '',
        'kkyx': '',
        'zzdKcSX': '',
        // The form's course-name input is `kc`; `kcmc` is silently ignored.
        'kc': trimmed,
        'zc1': '',
        'zc2': '',
        'jc1': '',
        'jc2': '',
      },
      headers: {
        'Referer': session.resolveTargetUri(courseQueryUri).toString(),
      },
    );
    NjustJwcService.assertValidJwcPage(
      html,
      pageLabel: PublicScheduleQueryMode.course.label,
    );
    return PublicScheduleQueryResult(
      mode: PublicScheduleQueryMode.course,
      keyword: trimmed,
      semester: term,
      courses: parseCourseMatrixHtml(html),
    );
  }

  Map<String, String> get _xsHeaders => {
        'Referer':
            session.resolveTargetUri(NjustJwcService.xsMainUri).toString(),
      };

  /// Safety cap on pagination; one teacher rarely fills more than one page.
  static const int _maxTeacherPages = 10;

  static String _selectedTerm(dom.Document doc) {
    final select = doc.querySelector('select[name="xnxqh"]');
    final opt = select?.querySelector('option[selected]') ??
        select?.querySelector('option');
    return (opt?.attributes['value'] ?? '').trim();
  }

  /// Parses `select#jg0101id` (value = teacher ID, text = name).
  static TeacherDirectory parseTeacherDirectoryHtml(String html) {
    final doc = html_parser.parse(html);
    final teachers = <TeacherRef>[];
    for (final opt in doc.querySelectorAll('select[name="jg0101id"] option')) {
      final id = (opt.attributes['value'] ?? '').trim();
      final name = NjustJwcService.cleanCellText(opt.text);
      if (id.isEmpty || name.isEmpty) continue;
      teachers.add(TeacherRef(id: id, name: name));
    }
    return TeacherDirectory(teachers: teachers, semester: _selectedTerm(doc));
  }

  /// Teachers whose name matches [query]: exact matches first, then names
  /// containing it. Case-insensitive so foreign teachers can be found too.
  static List<TeacherRef> matchTeachers(
    List<TeacherRef> teachers,
    String query,
  ) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final exact = <TeacherRef>[];
    final partial = <TeacherRef>[];
    for (final t in teachers) {
      final name = t.name.toLowerCase();
      if (name == q) {
        exact.add(t);
      } else if (name.contains(q)) {
        partial.add(t);
      }
    }
    return [...exact, ...partial];
  }

  /// Parses the `table#dataList` arrangement list returned by
  /// `kbxx_teacher_ifr`, plus the page count from its `共N页` footer.
  static ({List<CourseBlockData> courses, int totalPages})
      parseTeacherDataListHtml(String html) {
    final doc = html_parser.parse(html);
    final pages = RegExp(r'共\s*(\d+)\s*页').firstMatch(doc.body?.text ?? '');
    final totalPages = int.tryParse(pages?.group(1) ?? '') ?? 1;
    final rows = doc.querySelector('#dataList')?.querySelectorAll('tr') ??
        const <dom.Element>[];
    if (rows.isEmpty) return (courses: const [], totalPages: totalPages);

    final headers = rows.first
        .querySelectorAll('th, td')
        .map((c) => NjustJwcService.cleanCellText(c.text))
        .toList();
    int col(String label) => headers.indexWhere((h) => h.contains(label));
    final nameCol = col('开课课程');
    final timeCol = col('开课时间');
    if (nameCol < 0 || timeCol < 0) {
      return (courses: const [], totalPages: totalPages);
    }
    final teacherCol = col('授课教师');
    final roomCol = col('上课地点');
    final weeksCol = col('上课周次');
    final parityCol = col('单双周');
    final codeCol = col('开课编号');

    final courses = <CourseBlockData>[];
    for (final row in rows.skip(1)) {
      final cells = row
          .querySelectorAll('td')
          .map((c) => NjustJwcService.cleanCellText(c.text))
          .toList();
      String at(int i) => i >= 0 && i < cells.length ? cells[i] : '';
      final slot = parseArrangementTime(at(timeCol));
      final name = at(nameCol);
      if (slot == null || name.isEmpty) continue;
      final parity = at(parityCol);
      final weeks = at(weeksCol);
      courses.add(
        CourseBlockData(
          id: 'pub_t_${at(codeCol)}_${slot.weekday}_${slot.start}_'
              '${courses.length}',
          name: name,
          teacher: at(teacherCol),
          classroom: at(roomCol),
          weekday: slot.weekday,
          startSection: slot.start,
          endSection: slot.end,
          weekSpec: WeekSpec.parse(
            parity.contains('单') || parity.contains('双')
                ? '$weeks($parity)'
                : weeks,
          ),
          isCustom: true,
        ),
      );
    }
    return (courses: courses, totalPages: totalPages);
  }

  /// Decodes the `开课时间` code: weekday digit followed by two-digit
  /// sections, e.g. `1010203` = Monday 1–3, `414` = Thursday 14 (noon).
  static ({int weekday, int start, int end})? parseArrangementTime(
    String code,
  ) {
    final digits = code.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 3 || digits.length.isEven) return null;
    final weekday = int.parse(digits[0]);
    if (weekday < 1 || weekday > 7) return null;
    final range = _sectionRange(_twoDigitSections(digits.substring(1)));
    if (range == null) return null;
    return (weekday: weekday, start: range.start, end: range.end);
  }

  /// Parses the `table#kbtable` matrix returned by `kbxx_kc_ifr`.
  ///
  /// Row 1 holds `星期X` headers (colspan = periods per day), row 2 the
  /// period labels (`010203`, `0405`, … `14`). Each data row starts with the
  /// course name; a cell may hold several `div.kbcontent1` blocks, one per
  /// class section: `班级<br>教师 (周次)<br>教室`.
  static List<CourseBlockData> parseCourseMatrixHtml(String html) {
    final doc = html_parser.parse(html);
    final rows = doc.querySelector('#kbtable')?.querySelectorAll('tr') ??
        const <dom.Element>[];
    if (rows.length < 3) return const [];

    final dayLabels = NjustJwcService.expandRowHeaders(rows[0]);
    final periodLabels = rows[1]
        .querySelectorAll('th, td')
        .map((c) => NjustJwcService.cleanCellText(c.text))
        .toList();

    final courses = <CourseBlockData>[];
    for (final row in rows.skip(2)) {
      final cells = row.querySelectorAll('th, td');
      if (cells.length < 2) continue;
      final courseName = NjustJwcService.cleanCellText(cells.first.text);
      if (courseName.isEmpty) continue;
      for (var c = 1; c < cells.length; c++) {
        final blocks = cells[c].querySelectorAll('div.kbcontent1');
        if (blocks.isEmpty) continue;
        final weekday = c < dayLabels.length
            ? NjustJwcService.parseWeekdayLabel(dayLabels[c])
            : null;
        final range = c < periodLabels.length
            ? _sectionRange(_twoDigitSections(periodLabels[c]))
            : null;
        if (weekday == null || range == null) continue;
        for (final block in blocks) {
          final course = _parseCourseBlock(
            block,
            courseName: courseName,
            weekday: weekday,
            start: range.start,
            end: range.end,
            seq: courses.length,
          );
          if (course != null) courses.add(course);
        }
      }
    }
    return courses;
  }

  static CourseBlockData? _parseCourseBlock(
    dom.Element block, {
    required String courseName,
    required int weekday,
    required int start,
    required int end,
    required int seq,
  }) {
    // `<br>`-separated: class names | "teacher (weeks)" | classroom. The
    // teacher and the classroom may each be missing.
    final segments = block.innerHtml
        .split(RegExp(r'<br\s*/?>', caseSensitive: false))
        .map((s) => NjustJwcService.cleanCellText(
              s.replaceAll(RegExp(r'<[^>]+>'), ' '),
            ))
        .toList();
    final weeksPattern = RegExp(r'^(.*?)\s*[（(]([^()（）]*周[^()（）]*)[)）]$');
    final weeksIdx = segments.indexWhere(weeksPattern.hasMatch);
    if (weeksIdx < 0) return null;
    final match = weeksPattern.firstMatch(segments[weeksIdx])!;
    return CourseBlockData(
      id: 'pub_k_${seq}_${weekday}_${start}_${courseName.hashCode}',
      name: courseName,
      teacher: match.group(1)!.trim(),
      classroom:
          segments.skip(weeksIdx + 1).where((s) => s.isNotEmpty).join(' '),
      weekday: weekday,
      startSection: start,
      endSection: end,
      weekSpec: WeekSpec.parse(match.group(2)!.trim()),
      isCustom: true,
    );
  }

  /// `010203` → [1, 2, 3]; `14` → [14].
  static List<int> _twoDigitSections(String label) {
    final digits = label.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty || digits.length.isOdd) return const [];
    return [
      for (var i = 0; i + 2 <= digits.length; i += 2)
        int.parse(digits.substring(i, i + 2)),
    ];
  }

  static ({int start, int end})? _sectionRange(List<int> sections) {
    final valid = sections
        .where((s) => s >= 1 && s <= ScheduleTimeFormat.maxSection)
        .toList()
      ..sort();
    if (valid.isEmpty) return null;
    return (start: valid.first, end: valid.last);
  }
}
