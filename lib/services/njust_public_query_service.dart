import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import '../models/classroom_availability.dart';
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

  /// Queries QiangZhi public teacher (`kbxx_teacher`) or public course (`kbxx_kc`) timetable.
  Future<PublicScheduleQueryResult> queryPublicSchedules({
    required PublicScheduleQueryMode mode,
    required String keyword,
    String? semester,
  }) async {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) {
      return PublicScheduleQueryResult(
        mode: mode,
        keyword: trimmed,
        semester: semester ?? '',
        courses: const [],
      );
    }

    final formUri =
        mode == PublicScheduleQueryMode.teacher ? teacherQueryUri : courseQueryUri;
    final ifrUri = mode == PublicScheduleQueryMode.teacher
        ? teacherTimetableIfrUri
        : courseTimetableIfrUri;
    final xsHeaders = {
      'Referer': session.resolveTargetUri(NjustJwcService.xsMainUri).toString(),
    };

    var resolvedSemester = (semester ?? '').trim();
    if (resolvedSemester.isEmpty) {
      final formHtml = await session.getHtml(formUri, headers: xsHeaders);
      NjustJwcService.assertValidJwcPage(formHtml, pageLabel: mode.label);
      final formDoc = html_parser.parse(formHtml);
      resolvedSemester = NjustJwcService.extractSelectedSemester(formDoc);
      if (resolvedSemester.isEmpty) {
        final opt =
            formDoc.querySelector('select[name="xnxqh"] option[selected]') ??
                formDoc.querySelector('select[name="xnxqh"] option');
        resolvedSemester = (opt?.attributes['value'] ?? '').trim();
      }
    }

    final form = mode == PublicScheduleQueryMode.teacher
        ? <String, String>{
            'xnxqh': resolvedSemester,
            'skyx': '',
            'jsmc': trimmed,
            'zc1': '',
            'zc2': '',
            'skxq': '',
            'skjc': '',
          }
        : <String, String>{
            'xnxqh': resolvedSemester,
            'skyx': '',
            'kcmc': trimmed,
            'kcxz': '',
            'kcsx': '',
            'zc1': '',
            'zc2': '',
          };

    final html = await session.postFormHtml(
      ifrUri,
      form,
      headers: {'Referer': session.resolveTargetUri(formUri).toString()},
    );
    NjustJwcService.assertValidJwcPage(html, pageLabel: mode.label);
    final courses = parsePublicScheduleMatrixHtml(
      html,
      mode: mode,
      fallbackKeyword: trimmed,
    );
    return PublicScheduleQueryResult(
      mode: mode,
      keyword: trimmed,
      semester: resolvedSemester,
      courses: courses,
    );
  }

  /// Parses QiangZhi `kbxx_teacher_ifr` / `kbxx_kc_ifr` timetable matrices.
  static List<CourseBlockData> parsePublicScheduleMatrixHtml(
    String html, {
    required PublicScheduleQueryMode mode,
    required String fallbackKeyword,
  }) {
    final doc = html_parser.parse(html);
    final table = _locateMatrixTable(doc);
    if (table == null) return const [];

    final split = _splitMatrixRows(table);
    if (split.headers.isEmpty || split.data.isEmpty) return const [];
    final colMap = _mapMatrixColumns(split.headers);

    final results = <CourseBlockData>[];
    var seq = 0;

    for (final row in split.data) {
      final cells = _expandHtmlCellsPreservingBreaks(row);
      if (cells.length < 2) continue;
      final rowSubject = NjustJwcService.cleanCellText(cells.first);
      if (rowSubject.isEmpty ||
          rowSubject.contains('注：') ||
          rowSubject.contains('合计')) {
        continue;
      }

      for (var c = 1; c < cells.length; c++) {
        final rawText = cells[c].trim();
        if (rawText.isEmpty || rawText == '-' || rawText == '无') continue;
        final mapped = colMap[c];
        if (mapped == null) continue;
        seq++;
        final parsed = _parseCellBlock(
          seq: seq,
          rawText: rawText,
          rowSubject: rowSubject,
          mode: mode,
          fallbackKeyword: fallbackKeyword,
          weekday: mapped.weekday,
          slotIndex: mapped.slotIndex,
        );
        if (parsed != null) results.add(parsed);
      }
    }
    return results;
  }

  static dom.Element? _locateMatrixTable(dom.Document doc) {
    final primary = doc.querySelector('#kbtable');
    if (primary != null) return primary;
    for (final candidate in doc.querySelectorAll('table')) {
      if (candidate.querySelectorAll('tr').length >= 2 &&
          (candidate.text.contains('星期') ||
              candidate.text.contains('第一大节') ||
              candidate.text.contains('教师') ||
              candidate.text.contains('课程'))) {
        return candidate;
      }
    }
    return null;
  }

  static ({List<dom.Element> headers, List<dom.Element> data}) _splitMatrixRows(
    dom.Element table,
  ) {
    final headerRows = <dom.Element>[];
    final dataRows = <dom.Element>[];
    for (final row in table.querySelectorAll('tr')) {
      final cells = row.querySelectorAll('th, td');
      if (cells.isEmpty) continue;
      final isHeader = row.querySelector('th') != null ||
          (dataRows.isEmpty &&
              (row.text.contains('星期') ||
                  row.text.contains('第一大节') ||
                  row.text.contains('教师') ||
                  row.text.contains('课程')));
      if (isHeader && dataRows.isEmpty) {
        headerRows.add(row);
      } else {
        dataRows.add(row);
      }
    }
    return (headers: headerRows, data: dataRows);
  }

  static Map<int, ({int weekday, int slotIndex})> _mapMatrixColumns(
    List<dom.Element> headerRows,
  ) {
    final topExpanded = NjustJwcService.expandRowHeaders(headerRows.first);
    final bottomExpanded = headerRows.length > 1
        ? NjustJwcService.expandSecondHeaderRow(headerRows.first, headerRows.last)
        : const <String>[];
    final colMap = <int, ({int weekday, int slotIndex})>{};
    final totalCols = bottomExpanded.length > topExpanded.length
        ? bottomExpanded.length
        : topExpanded.length;

    for (var c = 1; c < totalCols; c++) {
      final topLabel = c < topExpanded.length ? topExpanded[c] : '';
      final bottomLabel = c < bottomExpanded.length ? bottomExpanded[c] : '';
      final day = NjustJwcService.parseWeekdayLabel(topLabel) ??
          NjustJwcService.parseWeekdayLabel('$topLabel $bottomLabel') ??
          (((c - 1) ~/ 5) + 1).clamp(1, 7);
      final slotIdx = NjustJwcService.mapPeriodToBigSlotIndex(
        bottomLabel.isNotEmpty ? bottomLabel : topLabel,
        fallbackPos: (c - 1) % 5,
      );
      colMap[c] = (weekday: day, slotIndex: slotIdx);
    }
    return colMap;
  }

  static List<String> _expandHtmlCellsPreservingBreaks(dom.Element row) {
    final cells = <String>[];
    for (final cell in row.querySelectorAll('th, td')) {
      final text = cell.innerHtml
          .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
          .replaceAll(RegExp(r'</(p|div|li)>', caseSensitive: false), '\n')
          .replaceAll(RegExp(r'<[^>]+>'), ' ')
          .replaceAll('&nbsp;', ' ')
          .replaceAll('\u00A0', ' ');
      final span = int.tryParse(cell.attributes['colspan'] ?? '1') ?? 1;
      for (var i = 0; i < span.clamp(1, 16); i++) {
        cells.add(text);
      }
    }
    return cells;
  }

  static CourseBlockData? _parseCellBlock({
    required int seq,
    required String rawText,
    required String rowSubject,
    required PublicScheduleQueryMode mode,
    required String fallbackKeyword,
    required int weekday,
    required int slotIndex,
  }) {
    final def = ClassroomStatus.bigSectionDefs[
        slotIndex.clamp(0, ClassroomStatus.bigSectionDefs.length - 1)];
    final lines = rawText
        .split(RegExp(r'\n+'))
        .map((e) => NjustJwcService.cleanCellText(e))
        .where((e) => e.isNotEmpty)
        .toList();
    if (lines.isEmpty) return null;

    final joinedText = lines.join('\n');
    final weekMatch = RegExp(
      r'([0-9,\-~到至单双]+(?:\([单双]?周?\)|周[（(]?[单双]?[)）]?))',
    ).firstMatch(joinedText);
    final weekSpec = weekMatch != null
        ? WeekSpec.parse(weekMatch.group(1)!)
        : WeekSpec.fromWeeks(List.generate(16, (i) => i + 1));

    var courseName =
        mode == PublicScheduleQueryMode.course ? rowSubject : lines.first;
    if (mode == PublicScheduleQueryMode.teacher &&
        weekMatch != null &&
        lines.length == 1 &&
        weekMatch.start > 0) {
      courseName = joinedText.substring(0, weekMatch.start).trim();
    }
    final teacher = mode == PublicScheduleQueryMode.teacher
        ? rowSubject
        : (lines.length > 1 && !lines[1].contains('周') ? lines[1] : '');
    var classroom = '';
    for (final line in lines.reversed) {
      if (line != courseName &&
          line != teacher &&
          !RegExp(r'^\d+[-,\d]*[\(（]?[单双]?周').hasMatch(line)) {
        classroom = line;
        break;
      }
    }
    if (classroom.isEmpty && weekMatch != null) {
      final tail = joinedText.substring(weekMatch.end).trim();
      if (tail.isNotEmpty) classroom = tail;
    }
    courseName = courseName.replaceAll(RegExp(r'\[[^\]]*\]'), '').trim();
    if (courseName.isEmpty) courseName = fallbackKeyword;

    return CourseBlockData(
      id: 'pub_${seq}_${courseName.hashCode}',
      name: courseName,
      teacher: teacher,
      classroom: classroom,
      weekday: weekday,
      startSection: def.start,
      endSection: def.end,
      weekSpec: weekSpec,
      isCustom: true,
      note: '全校课表查询添加',
    );
  }
}
