import 'dart:convert';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import '../data/schedule_time_format.dart';
import '../models/cet_score_entry.dart';
import '../models/classroom_availability.dart';
import '../models/course_block_data.dart';
import '../models/course_category_catalog.dart';
import '../models/curriculum_progress.dart';
import '../models/exam_entry.dart';
import '../models/public_course_query.dart';
import '../models/schedule_result.dart';
import '../models/score_entry.dart';
import '../models/teaching_calendar.dart';
import '../models/week_spec.dart';
import 'njust_session.dart';
import 'schedule_xls_parser.dart';

/// Client and HTML parser for NJUST QiangZhi undergraduate academic portal (bkjw).
class NjustJwcService {
  NjustJwcService(this.session);

  final NjustSession session;

  static final Uri scheduleUri = Uri.parse(
    'https://bkjw.njust.edu.cn/njlgdx/xskb/xskb_list.do?Ves632DSdyV=NEW_XSD_PYGL',
  );
  static final Uri schedulePrintUri = Uri.parse(
    'https://bkjw.njust.edu.cn/njlgdx/xskb/xskb_print.do',
  );
  static final Uri scoresUri =
      Uri.parse('https://bkjw.njust.edu.cn/njlgdx/kscj/cjcx_list');
  static final Uri cetScoresUri =
      Uri.parse('https://bkjw.njust.edu.cn/njlgdx/kscj/djkscj_list');
  static final Uri examsUri =
      Uri.parse('https://bkjw.njust.edu.cn/njlgdx/xsks/xsksap_list');
  static final Uri xsMainUri =
      Uri.parse('https://bkjw.njust.edu.cn/njlgdx/framework/xsMain.jsp');
  static final Uri scoresQueryUri =
      Uri.parse('https://bkjw.njust.edu.cn/njlgdx/kscj/cjcx_query');
  static final Uri examsQueryUri =
      Uri.parse('https://bkjw.njust.edu.cn/njlgdx/xsks/xsksap_query');
  static final Uri jxzlUri = Uri.parse(
    'https://bkjw.njust.edu.cn/njlgdx/jxzl/jxzl_query?Ves632DSdyV=NEW_XSD_WDZM',
  );
  static final Uri classroomQueryUri = Uri.parse(
    'https://bkjw.njust.edu.cn/njlgdx/kbcx/kbxx_classroom',
  );
  static final Uri classroomBuildingsAjaxUri = Uri.parse(
    'https://bkjw.njust.edu.cn/njlgdx/kbcx/getJxlByAjax',
  );
  static final Uri classroomTimetableIfrUri = Uri.parse(
    'https://bkjw.njust.edu.cn/njlgdx/kbcx/kbxx_classroom_ifr',
  );
  static final Uri freeClassroomJsjyUri = Uri.parse(
    'https://bkjw.njust.edu.cn/njlgdx/kbxx/jsjy_query2',
  );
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

  Future<ScheduleResult> fetchSchedule({
    String? semester,
    CourseCategoryCatalog? catalog,
  }) async {
    final headers = {
      'Referer': session.resolveTargetUri(xsMainUri).toString(),
    };
    final html = semester != null && semester.isNotEmpty
        ? await session.postFormHtml(
            scheduleUri,
            {'xnxq01id': semester, 'zc': '', 'sfFD': '1'},
            headers: headers,
          )
        : await session.getHtml(scheduleUri, headers: headers);
    _assertValidJwcPage(html, pageLabel: '课表');

    final doc = html_parser.parse(html);
    final title = _extractPageTitle(doc);
    final hasKbTable = doc.querySelector('#kbtable') != null;
    final hasDataList = doc.querySelector('#dataList') != null;
    if (!hasKbTable) {
      session.log.error(
        'JWC',
        '课表页缺少 #kbtable (len=${html.length}, title=$title, hasDataList=$hasDataList)',
      );
      throw FormatException('未能从教务页面解析到课表表格（页面标题: $title）');
    }

    final initialSemester = _extractSelectedSemester(doc);
    final effectiveSemester = semester?.trim().isNotEmpty == true
        ? semester!.trim()
        : initialSemester;
    final formFields = _extractScheduleFormFields(
      doc,
      semester: effectiveSemester,
    );

    final extraDataListHtmls = <String>[];
    final totalPages = _extractDataListTotalPages(doc);
    if (totalPages > 1) {
      final listReferer = session.resolveTargetUri(scheduleUri).toString();
      for (var page = 2; page <= totalPages; page++) {
        try {
          final pageHtml = await session.postFormHtml(
            scheduleUri,
            {...formFields, 'pageIndex': '$page'},
            headers: {'Referer': listReferer},
          );
          _assertValidJwcPage(pageHtml, pageLabel: '课表明细第$page页');
          extraDataListHtmls.add(pageHtml);
        } on IdsLoginException {
          rethrow;
        } catch (e) {
          session.log.warn('JWC', '课表明细第$page页抓取失败，将跳过该页: $e');
        }
      }
    }

    final parsed = _parseScheduleHtmlInternal(
      html,
      catalog: catalog,
      source: 'bkjw',
      extraDataListHtmls: extraDataListHtmls,
    );

    final printResult = await _tryFetchSchedulePrintExport(
      semester: effectiveSemester.isNotEmpty
          ? effectiveSemester
          : parsed.result.semester,
      formFields: formFields,
      catalog: catalog,
    );

    final merged = mergeScheduleSources(
      htmlResult: parsed.result,
      printResult: printResult,
      explicitCourseIds: parsed.explicitCourseIds,
    );
    final modeLabel =
        printResult != null ? '打印导出+明细列表+课表网格' : '明细列表+课表网格';
    session.log.info(
      'JWC',
      '课表抓取完成 ($modeLabel, len=${html.length}, title=$title, semester=${merged.semester}, courses=${merged.courses.length})',
    );
    return merged;
  }

  static int _extractDataListTotalPages(dom.Document doc) {
    final pagingText = doc.querySelector('#PagingControl1_divOuterClass')?.text ??
        doc.querySelector('form#Form1')?.text ??
        '';
    final m = RegExp(r'共\s*(\d+)\s*页').firstMatch(pagingText);
    if (m == null) return 1;
    return (int.tryParse(m.group(1)!) ?? 1).clamp(1, 5);
  }

  static String _extractSelectedSemester(dom.Document doc) {
    final termSelect = doc.querySelector('select[name="xnxq01id"], #xnxq01id');
    if (termSelect == null) return '';
    String? firstVal;
    for (final opt in termSelect.querySelectorAll('option')) {
      final val = (opt.attributes['value'] ?? opt.text).trim();
      if (val.isEmpty) continue;
      firstVal ??= val;
      if (opt.attributes.containsKey('selected')) {
        return val;
      }
    }
    return firstVal ?? '';
  }

  static Map<String, String> _extractScheduleFormFields(
    dom.Document doc, {
    required String semester,
  }) {
    final anchor = doc.querySelector('select[name="xnxq01id"], #xnxq01id');
    dom.Element? form = anchor?.parent;
    while (form != null && form.localName != 'form') {
      form = form.parent;
    }
    form ??= doc.querySelector('form[action*="xskb"], form');

    final fields = <String, String>{};
    if (form != null) {
      for (final input in form.querySelectorAll('input[name]')) {
        final name = (input.attributes['name'] ?? '').trim();
        if (name.isEmpty) continue;
        final type = (input.attributes['type'] ?? 'text').toLowerCase();
        if (type == 'submit' || type == 'button' || type == 'reset') continue;
        if ((type == 'checkbox' || type == 'radio') &&
            !input.attributes.containsKey('checked')) {
          continue;
        }
        fields[name] = input.attributes['value'] ?? '';
      }
      for (final select in form.querySelectorAll('select[name]')) {
        final name = (select.attributes['name'] ?? '').trim();
        if (name.isEmpty) continue;
        final selected = select.querySelector('option[selected]') ??
            select.querySelector('option');
        final val = (selected?.attributes['value'] ?? selected?.text ?? '').trim();
        fields[name] = val;
      }
    }
    if (semester.isNotEmpty) {
      fields['xnxq01id'] = semester;
    }
    fields['zc'] = '';
    return fields;
  }

  Future<ScheduleResult?> _tryFetchSchedulePrintExport({
    required String semester,
    Map<String, String> formFields = const {},
    CourseCategoryCatalog? catalog,
  }) async {
    final referer = session.resolveTargetUri(scheduleUri).toString();
    final baseHeaders = {
      'Referer': referer,
      'Accept':
          'application/vnd.ms-excel, application/octet-stream, text/html, */*',
    };

    Future<ScheduleResult?> attempt(String method) async {
      final uri = method == 'GET' && semester.isNotEmpty
          ? schedulePrintUri.replace(
              queryParameters: {'xnxq01id': semester, 'zc': ''},
            )
          : schedulePrintUri;
      final target = session.resolveTargetUri(uri);
      final postBody = Map<String, String>.from(formFields);
      if (semester.isNotEmpty) {
        postBody['xnxq01id'] = semester;
      }
      postBody['zc'] = '';

      final resp = await session.sendWithRedirects(
        method,
        target,
        formBody: method == 'POST' ? postBody : null,
        headers: method == 'POST'
            ? {
                'Content-Type': 'application/x-www-form-urlencoded',
                ...baseHeaders,
              }
            : baseHeaders,
      );
      if (resp.statusCode != 200 || resp.bodyBytes.isEmpty) {
        return null;
      }
      if (!ScheduleXlsParser.isBiffXls(resp.bodyBytes)) {
        final html = NjustSession.decodeResponseBytes(
          resp.bodyBytes,
          contentType: resp.headers['content-type'],
        );
        _assertValidJwcPage(html, pageLabel: '课表打印导出');
      }
      return ScheduleXlsParser.parseBytes(
        resp.bodyBytes,
        catalog: catalog,
        fileName: 'xskb_print.xls',
      );
    }

    try {
      final postParsed = await attempt('POST');
      if (postParsed != null && postParsed.courses.isNotEmpty) {
        return postParsed;
      }
    } on IdsLoginException {
      rethrow;
    } catch (_) {}

    try {
      final getParsed = await attempt('GET');
      if (getParsed != null && getParsed.courses.isNotEmpty) {
        return getParsed;
      }
    } on IdsLoginException {
      rethrow;
    } catch (e) {
      session.log.warn('JWC', '课表打印导出不可用，将使用课表网格与明细列表: $e');
    }
    return null;
  }

  Future<List<ScoreEntry>> fetchScores({String? semester}) async {
    final headers = {
      'Referer': session.resolveTargetUri(scoresQueryUri).toString(),
    };
    var html = await session.postFormHtml(
      scoresUri,
      {
        'kksj': semester ?? '',
        'kcxz': '',
        'kcmc': '',
        'xsfs': 'all',
      },
      headers: headers,
    );
    _assertValidJwcPage(html, pageLabel: '成绩');

    var doc = html_parser.parse(html);
    if (!_hasScoreTable(doc)) {
      html = await session.getHtml(scoresUri, headers: headers);
      _assertValidJwcPage(html, pageLabel: '成绩');
      doc = html_parser.parse(html);
    }

    final title = _extractPageTitle(doc);
    final scoreTable = _findScoreTable(doc);
    if (scoreTable == null) {
      session.log.error(
        'JWC',
        '成绩页缺少成绩表格 (len=${html.length}, title=$title)',
      );
      throw FormatException('未能从教务页面解析到成绩表格（页面标题: $title）');
    }

    final entries = parseScoresHtml(html);
    final headerCols = _extractScoreHeaderInfo(scoreTable).headers;
    session.log.info(
      'JWC',
      '成绩抓取完成 (len=${html.length}, title=$title, cols=$headerCols, count=${entries.length})',
    );
    return entries;
  }

  Future<List<CetScoreEntry>> fetchCetScores() async {
    final headers = {
      'Referer': session.resolveTargetUri(xsMainUri).toString(),
    };
    var html = await session.getHtml(cetScoresUri, headers: headers);
    _assertValidJwcPage(html, pageLabel: '四六级与等级考试成绩');

    var doc = html_parser.parse(html);
    if (_findCetScoreTable(doc) == null) {
      html = await session.postFormHtml(
        cetScoresUri,
        const {},
        headers: headers,
      );
      _assertValidJwcPage(html, pageLabel: '四六级与等级考试成绩');
      doc = html_parser.parse(html);
    }

    final title = _extractPageTitle(doc);
    final entries = parseCetScoresHtml(html);
    session.log.info(
      'JWC',
      '等级考试/四六级成绩抓取完成 (len=${html.length}, title=$title, count=${entries.length})',
    );
    return entries;
  }

  Future<List<ExamEntry>> fetchExams({String? semester}) async {
    final headers = {
      'Referer': session.resolveTargetUri(examsQueryUri).toString(),
    };
    var html = await session.postFormHtml(
      examsUri,
      {'xqlb': '', 'xnxqid': semester ?? ''},
      headers: headers,
    );
    _assertValidJwcPage(html, pageLabel: '考试安排');

    var doc = html_parser.parse(html);
    if (doc.querySelector('#dataList') == null &&
        doc.querySelector('table') == null) {
      html = await session.getHtml(examsUri, headers: headers);
      _assertValidJwcPage(html, pageLabel: '考试安排');
      doc = html_parser.parse(html);
    }

    final title = _extractPageTitle(doc);
    final exams = parseExamsHtml(html);
    session.log.info(
      'JWC',
      '考试抓取完成 (len=${html.length}, title=$title, count=${exams.length})',
    );
    return exams;
  }

  /// Fetches the official first-week Monday from NJUST `jxzl_query` teaching calendar.
  Future<DateTime?> fetchSemesterStartDateFromJxzl({String? semester}) async {
    try {
      final headers = {
        'Referer': session.resolveTargetUri(xsMainUri).toString(),
      };
      final html = semester != null && semester.isNotEmpty
          ? await session.postFormHtml(
              jxzlUri,
              {'xnxq01id': semester},
              headers: headers,
            )
          : await session.getHtml(jxzlUri, headers: headers);
      _assertValidJwcPage(html, pageLabel: '教学周历');
      final start = parseJxzlFirstWeekStartDate(html, semester: semester);
      if (start != null) {
        session.log.info(
          'JWC',
          '教学周历同步开学周一: ${start.toIso8601String().split('T').first}',
        );
      }
      return start;
    } catch (e) {
      session.log.warn('JWC', '获取教学周历失败: $e');
      return null;
    }
  }

  /// Parses the Week 1 Monday from QiangZhi `jxzl_query` calendar table HTML.
  static DateTime? parseJxzlFirstWeekStartDate(
    String html, {
    String? semester,
  }) {
    final doc = html_parser.parse(html);
    var cells = doc.querySelectorAll('#kbtable td, #kbtable th');
    if (cells.isEmpty) {
      cells = doc.querySelectorAll('table td, table th');
    }

    DateTime? minDate;
    DateTime? maxDate;
    if (semester != null) {
      final termMatch =
          RegExp(r'^(\d{4})-(\d{4})-([12])$').firstMatch(semester.trim());
      if (termMatch != null) {
        final y1 = int.parse(termMatch.group(1)!);
        final y2 = int.parse(termMatch.group(2)!);
        if (termMatch.group(3) == '1') {
          minDate = DateTime(y1, 8, 1);
          maxDate = DateTime(y2, 2, 28);
        } else {
          minDate = DateTime(y2, 1, 15);
          maxDate = DateTime(y2, 8, 31);
        }
      }
    }

    final dateRegex = RegExp(r'(\d{4})[-/年](\d{1,2})[-/月](\d{1,2})');
    final dates = <DateTime>[];

    for (final cell in cells) {
      final candidates = [
        cell.attributes['title'] ?? '',
        cell.text,
      ];
      for (final raw in candidates) {
        for (final m in dateRegex.allMatches(raw)) {
          final y = int.parse(m.group(1)!);
          final mo = int.parse(m.group(2)!);
          final d = int.parse(m.group(3)!);
          final dt = DateTime(y, mo, d);
          if (dt.year != y || dt.month != mo || dt.day != d) continue;
          if (minDate != null && dt.isBefore(minDate)) continue;
          if (maxDate != null && dt.isAfter(maxDate)) continue;
          dates.add(dt);
        }
      }
    }

    if (dates.isEmpty) return null;
    dates.sort();
    return ScheduleResult.snapToMonday(dates.first);
  }

  /// Fetches the full teaching calendar (`jxzl_query`) including all weeks and semester options.
  Future<TeachingCalendarData> fetchTeachingCalendar({String? semester}) async {
    final headers = {
      'Referer': session.resolveTargetUri(xsMainUri).toString(),
    };
    final html = semester != null && semester.isNotEmpty
        ? await session.postFormHtml(
            jxzlUri,
            {'xnxq01id': semester},
            headers: headers,
          )
        : await session.getHtml(jxzlUri, headers: headers);
    _assertValidJwcPage(html, pageLabel: '教学周历');
    return parseJxzlCalendarHtml(html, fallbackSemester: semester);
  }

  /// Parses full week list, semester options, and remarks from `jxzl_query` HTML.
  static TeachingCalendarData parseJxzlCalendarHtml(
    String html, {
    String? fallbackSemester,
  }) {
    final doc = html_parser.parse(html);
    final semSelect = doc.querySelector('select[name="xnxq01id"], #xnxq01id');
    final availableSemesters = <String>[];
    var selectedSemester = '';
    if (semSelect != null) {
      for (final opt in semSelect.querySelectorAll('option')) {
        final val = (opt.attributes['value'] ?? opt.text).trim();
        if (val.isEmpty) continue;
        if (!availableSemesters.contains(val)) {
          availableSemesters.add(val);
        }
        if (opt.attributes.containsKey('selected') || selectedSemester.isEmpty) {
          if (opt.attributes.containsKey('selected')) {
            selectedSemester = val;
          }
        }
      }
    }
    if (selectedSemester.isEmpty) {
      selectedSemester = fallbackSemester?.trim() ??
          (availableSemesters.isNotEmpty ? availableSemesters.first : '');
    }

    final firstMonday = parseJxzlFirstWeekStartDate(
      html,
      semester: selectedSemester.isNotEmpty ? selectedSemester : fallbackSemester,
    );

    final table = doc.querySelector('#kbtable') ?? doc.querySelector('table');
    final parsedWeeks = <int, TeachingCalendarWeek>{};
    final dateRegex = RegExp(r'(\d{4})[-/年](\d{1,2})[-/月](\d{1,2})');

    if (table != null) {
      for (final row in table.querySelectorAll('tr')) {
        final cells = row.querySelectorAll('th, td');
        if (cells.length < 3) continue;

        final firstText = _cleanCellText(cells.first.text);
        final weekMatch = RegExp(r'第?\s*(\d{1,2})\s*周?').firstMatch(firstText);
        if (weekMatch == null || firstText.contains('周次')) continue;
        final weekNum = int.tryParse(weekMatch.group(1)!);
        if (weekNum == null || weekNum < 1 || weekNum > 30) continue;

        final rowDates = <DateTime>[];
        for (var c = 1; c < cells.length; c++) {
          final candidates = [
            cells[c].attributes['title'] ?? '',
            cells[c].text,
          ];
          for (final raw in candidates) {
            for (final m in dateRegex.allMatches(raw)) {
              final y = int.parse(m.group(1)!);
              final mo = int.parse(m.group(2)!);
              final d = int.parse(m.group(3)!);
              final dt = DateTime(y, mo, d);
              if (dt.year == y && dt.month == mo && dt.day == d) {
                rowDates.add(dt);
              }
            }
          }
        }

        DateTime weekStart;
        DateTime weekEnd;
        if (rowDates.isNotEmpty) {
          rowDates.sort();
          weekStart = ScheduleResult.snapToMonday(rowDates.first);
          weekEnd = DateTime(
            weekStart.year,
            weekStart.month,
            weekStart.day + 6,
          );
        } else if (firstMonday != null) {
          weekStart = DateTime(
            firstMonday.year,
            firstMonday.month,
            firstMonday.day + (weekNum - 1) * 7,
          );
          weekEnd = DateTime(
            weekStart.year,
            weekStart.month,
            weekStart.day + 6,
          );
        } else {
          continue;
        }

        var remark = '';
        if (cells.length >= 9) {
          final lastText = _cleanCellText(cells.last.text);
          if (lastText.isNotEmpty &&
              !dateRegex.hasMatch(lastText) &&
              int.tryParse(lastText) == null) {
            remark = lastText;
          }
        }
        parsedWeeks[weekNum] = TeachingCalendarWeek(
          weekNumber: weekNum,
          startDate: weekStart,
          endDate: weekEnd,
          remark: remark,
        );
      }
    }

    final resolvedFirstMonday = firstMonday ??
        (parsedWeeks.isNotEmpty
            ? parsedWeeks.entries
                .reduce((a, b) => a.key < b.key ? a : b)
                .value
                .startDate
            : null);

    final sortedWeeks = parsedWeeks.values.toList()
      ..sort((a, b) => a.weekNumber.compareTo(b.weekNumber));

    return TeachingCalendarData(
      semester: selectedSemester,
      availableSemesters: availableSemesters,
      firstWeekMonday: resolvedFirstMonday,
      weeks: sortedWeeks,
      fetchedAt: DateTime.now(),
    );
  }

  /// Fetches available semesters and campuses from `kbxx_classroom`.
  Future<ClassroomQueryMeta> fetchClassroomQueryMeta() async {
    final headers = {
      'Referer': session.resolveTargetUri(xsMainUri).toString(),
    };
    final html = await session.getHtml(classroomQueryUri, headers: headers);
    _assertValidJwcPage(html, pageLabel: '空教室查询');
    return parseClassroomQueryMeta(html);
  }

  /// Parses semester options and campus options from `kbxx_classroom` HTML.
  static ClassroomQueryMeta parseClassroomQueryMeta(String html) {
    final doc = html_parser.parse(html);
    final semesters = <String>[];
    var selectedSemester = '';
    final semSelect = doc.querySelector('#xnxqh, select[name="xnxqh"]');
    if (semSelect != null) {
      for (final opt in semSelect.querySelectorAll('option')) {
        final val = (opt.attributes['value'] ?? opt.text).trim();
        if (val.isEmpty) continue;
        if (!semesters.contains(val)) semesters.add(val);
        if (opt.attributes.containsKey('selected')) {
          selectedSemester = val;
        }
      }
    }
    if (selectedSemester.isEmpty && semesters.isNotEmpty) {
      selectedSemester = semesters.first;
    }

    final campuses = <CampusOption>[];
    final xqSelect = doc.querySelector('#xqid, select[name="xqid"]');
    if (xqSelect != null) {
      for (final opt in xqSelect.querySelectorAll('option')) {
        final id = (opt.attributes['value'] ?? '').trim();
        final name = _cleanCellText(opt.text);
        if (id.isEmpty || name.isEmpty || name.contains('请选择')) continue;
        campuses.add(CampusOption(id: id, name: name));
      }
    }

    return ClassroomQueryMeta(
      semesters: semesters,
      selectedSemester: selectedSemester,
      campuses:
          campuses.isNotEmpty ? campuses : ClassroomQueryMeta.defaultCampuses,
    );
  }

  /// Loads buildings for a specific campus (`01` 孝陵卫, `4y` 江阴校区).
  Future<List<BuildingOption>> fetchBuildingsForCampus(String campusId) async {
    final resp = await session.postFormHtml(
      classroomBuildingsAjaxUri,
      {'xqid': campusId},
      headers: {
        'Referer': session.resolveTargetUri(classroomQueryUri).toString(),
        'X-Requested-With': 'XMLHttpRequest',
      },
    );
    if (resp.contains('<!DOCTYPE') || resp.contains('<html')) {
      _assertValidJwcPage(resp, pageLabel: '教学楼列表');
    }
    return parseBuildingsJson(resp);
  }

  static List<BuildingOption> parseBuildingsJson(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! List) return const [];
    final buildings = <BuildingOption>[];
    for (final item in decoded) {
      if (item is! Map) continue;
      final id = (item['dm'] ?? item['id'] ?? '').toString().trim();
      final name = (item['dmmc'] ?? item['name'] ?? '').toString().trim();
      if (id.isEmpty || name.isEmpty) continue;
      buildings.add(BuildingOption(id: id, name: name));
    }
    return buildings;
  }

  /// Queries all 5 big-section periods for matching classrooms via `kbxx_classroom_ifr`.
  Future<List<ClassroomStatus>> fetchClassroomOccupancy({
    required String semester,
    required String campusId,
    String buildingId = '',
    required int week,
    required int weekday,
  }) async {
    final html = await session.postFormHtml(
      classroomTimetableIfrUri,
      {
        'xnxqh': semester,
        'skyx': '',
        'xqid': campusId,
        'jzwid': buildingId,
        'zc1': '$week',
        'zc2': '$week',
        'xq': '$weekday',
        'xq2': '$weekday',
        'jc1': '',
        'jc2': '',
      },
      headers: {
        'Referer': session.resolveTargetUri(classroomQueryUri).toString(),
      },
    );
    _assertValidJwcPage(html, pageLabel: '教室课表');
    return parseClassroomTimetableHtml(html, targetWeekday: weekday);
  }

  /// Parses QiangZhi `kbxx_classroom_ifr` HTML matrix into normalized 5-period classroom availability.
  static List<ClassroomStatus> parseClassroomTimetableHtml(
    String html, {
    required int targetWeekday,
  }) {
    final doc = html_parser.parse(html);
    dom.Element? table = doc.querySelector('#kbtable');
    if (table == null) {
      for (final candidate in doc.querySelectorAll('table')) {
        if (candidate.text.contains('教室') &&
            candidate.querySelectorAll('tr').length >= 2) {
          table = candidate;
          break;
        }
      }
    }
    if (table == null) return const [];

    final rows = table.querySelectorAll('tr');
    if (rows.length < 2) return const [];

    // Locate header rows before data rows.
    final headerRows = <dom.Element>[];
    final dataRows = <dom.Element>[];
    for (final row in rows) {
      final cells = row.querySelectorAll('th, td');
      if (cells.isEmpty) continue;
      final isHeader = row.querySelector('th') != null ||
          (dataRows.isEmpty &&
              (cells.first.text.contains('教室') ||
                  row.text.contains('第一大节') ||
                  row.text.contains('1-3') ||
                  row.text.contains('星期')));
      if (isHeader && dataRows.isEmpty) {
        headerRows.add(row);
      } else {
        dataRows.add(row);
      }
    }
    if (headerRows.isEmpty || dataRows.isEmpty) return const [];

    // Expand column header labels (supporting 1-row or 2-row QiangZhi headers with rowspan).
    final topExpanded = _expandRowHeaders(headerRows.first);
    final bottomExpanded = headerRows.length > 1
        ? _expandSecondHeaderRow(headerRows.first, headerRows.last)
        : const <String>[];

    // Map each column index (after col 0 = classroom name) to (weekday, slotIndex 0..4).
    final colMap = <int, ({int? weekday, int slotIndex})>{};
    final totalDataCols = bottomExpanded.length > topExpanded.length
        ? bottomExpanded.length
        : topExpanded.length;

    for (var c = 1; c < totalDataCols; c++) {
      final topLabel = c < topExpanded.length ? topExpanded[c] : '';
      final bottomLabel = c < bottomExpanded.length ? bottomExpanded[c] : '';
      final combined = '$topLabel $bottomLabel';
      final day = _parseWeekdayLabel(topLabel) ?? _parseWeekdayLabel(combined);
      final slotIdx = _mapPeriodToBigSlotIndex(
        bottomLabel.isNotEmpty ? bottomLabel : topLabel,
        fallbackPos: (c - 1) % 5,
      );
      colMap[c] = (weekday: day, slotIndex: slotIdx);
    }

    final targetCols = <int, int>{};
    for (final entry in colMap.entries) {
      if (entry.value.weekday == targetWeekday) {
        targetCols[entry.value.slotIndex] = entry.key;
      }
    }
    // Single-day response without explicit weekday header uses columns 1..5 directly.
    if (targetCols.isEmpty) {
      for (final entry in colMap.entries) {
        if (entry.value.weekday == null &&
            !targetCols.containsKey(entry.value.slotIndex)) {
          targetCols[entry.value.slotIndex] = entry.key;
        }
      }
    }

    final results = <ClassroomStatus>[];
    for (final row in dataRows) {
      final expandedCells = _expandDataCells(row);
      if (expandedCells.length < 2) continue;
      final rawRoom = _cleanCellText(expandedCells.first);
      if (rawRoom.isEmpty ||
          rawRoom.contains('注：') ||
          rawRoom.contains('教室名称')) {
        continue;
      }

      int? capacity;
      var displayName = rawRoom;
      final capMatch =
          RegExp(r'^(.+?)\s*[\(（](\d{1,4})人?[\)）]\s*$').firstMatch(rawRoom);
      if (capMatch != null) {
        displayName = capMatch.group(1)!.trim();
        capacity = int.tryParse(capMatch.group(2)!);
      }

      final slots = <ClassroomSlotStatus>[];
      for (var slotIdx = 0;
          slotIdx < ClassroomStatus.bigSectionDefs.length;
          slotIdx++) {
        final def = ClassroomStatus.bigSectionDefs[slotIdx];
        final colIdx = targetCols[slotIdx];
        final cellText = (colIdx != null && colIdx < expandedCells.length)
            ? _cleanCellText(expandedCells[colIdx])
            : '';
        final free = cellText.isEmpty ||
            cellText == '-' ||
            cellText == '无' ||
            cellText == '空闲';
        slots.add(
          ClassroomSlotStatus(
            slotIndex: slotIdx,
            label: def.label,
            startSection: def.start,
            endSection: def.end,
            isFree: free,
            occupiedText: free ? '' : cellText,
          ),
        );
      }
      results.add(
        ClassroomStatus(name: displayName, capacity: capacity, slots: slots),
      );
    }

    return results;
  }

  /// Queries idle classrooms for a section window via QiangZhi `kbxx/jsjy_query2`.
  Future<List<ClassroomStatus>> fetchFreeClassroomsViaJsjy({
    required String semester,
    required String campusId,
    String buildingId = '',
    required int week,
    required int weekday,
    required int startSection,
    required int endSection,
  }) async {
    final html = await session.postFormHtml(
      freeClassroomJsjyUri,
      {
        'typewhere': 'jszq',
        'xnxqid': semester,
        'xqbh': campusId,
        'jxqbh': '',
        'jxlbh': buildingId,
        'jsbh': '',
        'bj': '',
        'zc1': '$week',
        'zc2': '$week',
        'XQ1': '$weekday',
        'xq2': '$weekday',
        'jc1': startSection.toString().padLeft(2, '0'),
        'jc2': endSection.toString().padLeft(2, '0'),
      },
      headers: {
        'Referer': session.resolveTargetUri(xsMainUri).toString(),
      },
    );
    _assertValidJwcPage(html, pageLabel: '空闲教室');
    return parseFreeClassroomsJsjyHtml(
      html,
      freeStartSection: startSection,
      freeEndSection: endSection,
    );
  }

  /// Parses QiangZhi `kbxx/jsjy_query2` idle-classroom `#dataList` HTML into [ClassroomStatus] entries.
  @visibleForTesting
  static List<ClassroomStatus> parseFreeClassroomsJsjyHtml(
    String html, {
    required int freeStartSection,
    required int freeEndSection,
  }) {
    final doc = html_parser.parse(html);
    dom.Element? table = doc.querySelector('#dataList');
    if (table == null) {
      for (final candidate in doc.querySelectorAll('table')) {
        final t = candidate.text;
        if ((t.contains('教室') || t.contains('座位数')) &&
            candidate.querySelectorAll('tr').length >= 2) {
          table = candidate;
          break;
        }
      }
    }
    if (table == null) return const [];

    final rows = table.querySelectorAll('tr');
    if (rows.length < 2) return const [];

    int? nameCol;
    int? capacityCol;
    int? buildingCol;
    int dataStartRow = 0;

    for (var r = 0; r < rows.length; r++) {
      final headers = rows[r]
          .querySelectorAll('th, td')
          .map((e) => _cleanCellText(e.text))
          .toList();
      if (headers.isEmpty) continue;
      final foundName = headers.indexWhere(
        (h) => h == '教室' || h == '教室名称' || h.contains('教室名称'),
      );
      final foundCap = headers.indexWhere(
        (h) => h.contains('座位数') || h.contains('容量') || h.contains('有效座位'),
      );
      if (foundName >= 0 || foundCap >= 0 || rows[r].querySelector('th') != null) {
        nameCol = foundName >= 0 ? foundName : null;
        capacityCol = foundCap >= 0 ? foundCap : null;
        final foundBld = headers.indexWhere((h) => h.contains('教学楼'));
        buildingCol = foundBld >= 0 ? foundBld : null;
        dataStartRow = r + 1;
        break;
      }
    }

    final results = <ClassroomStatus>[];
    for (var r = dataStartRow; r < rows.length; r++) {
      final cells = rows[r]
          .querySelectorAll('td')
          .map((e) => _cleanCellText(e.text))
          .toList();
      if (cells.isEmpty) continue;

      String rawName = '';
      if (nameCol != null && nameCol < cells.length) {
        rawName = cells[nameCol];
      } else {
        for (final c in cells) {
          if (c.isEmpty ||
              int.tryParse(c) != null ||
              c.contains('全选') ||
              c == '选择') {
            continue;
          }
          rawName = c;
          break;
        }
      }
      if (rawName.isEmpty ||
          rawName.contains('暂无') ||
          rawName.contains('无记录') ||
          rawName.contains('没有符合')) {
        continue;
      }

      int? capacity;
      var displayName = rawName;
      final capInName =
          RegExp(r'^(.+?)\s*[\(（](\d{1,4})人?[\)）]\s*$').firstMatch(rawName);
      if (capInName != null) {
        displayName = capInName.group(1)!.trim();
        capacity = int.tryParse(capInName.group(2)!);
      } else if (capacityCol != null && capacityCol < cells.length) {
        final m = RegExp(r'\d{1,4}').firstMatch(cells[capacityCol]);
        if (m != null) capacity = int.tryParse(m.group(0)!);
      }

      final building = (buildingCol != null && buildingCol < cells.length)
          ? cells[buildingCol]
          : '';

      final slots = <ClassroomSlotStatus>[];
      for (var i = 0; i < ClassroomStatus.bigSectionDefs.length; i++) {
        final def = ClassroomStatus.bigSectionDefs[i];
        final overlaps =
            def.start <= freeEndSection && def.end >= freeStartSection;
        slots.add(
          ClassroomSlotStatus(
            slotIndex: i,
            label: def.label,
            startSection: def.start,
            endSection: def.end,
            isFree: overlaps,
            occupiedText: overlaps ? '' : '未查该时段',
          ),
        );
      }

      results.add(
        ClassroomStatus(
          name: displayName,
          capacity: capacity,
          buildingName: building,
          fromFreeQuery: true,
          slots: slots,
        ),
      );
    }

    return results;
  }

  static List<String> _expandRowHeaders(dom.Element row) {
    final labels = <String>[];
    for (final cell in row.querySelectorAll('th, td')) {
      final text = _cleanCellText(cell.text);
      final span = int.tryParse(cell.attributes['colspan'] ?? '1') ?? 1;
      for (var i = 0; i < span.clamp(1, 16); i++) {
        labels.add(text);
      }
    }
    return labels;
  }

  static List<String> _expandSecondHeaderRow(
    dom.Element firstRow,
    dom.Element secondRow,
  ) {
    final spannedDown = <bool>[];
    for (final cell in firstRow.querySelectorAll('th, td')) {
      final colSpan = int.tryParse(cell.attributes['colspan'] ?? '1') ?? 1;
      final rowSpan = int.tryParse(cell.attributes['rowspan'] ?? '1') ?? 1;
      for (var i = 0; i < colSpan.clamp(1, 16); i++) {
        spannedDown.add(rowSpan > 1);
      }
    }

    final result = <String>[];
    void fillSpannedColumns() {
      while (result.length < spannedDown.length && spannedDown[result.length]) {
        result.add('');
      }
    }

    for (final cell in secondRow.querySelectorAll('th, td')) {
      fillSpannedColumns();
      final text = _cleanCellText(cell.text);
      final colSpan = int.tryParse(cell.attributes['colspan'] ?? '1') ?? 1;
      for (var i = 0; i < colSpan.clamp(1, 16); i++) {
        fillSpannedColumns();
        result.add(text);
      }
    }
    fillSpannedColumns();
    return result;
  }

  static List<String> _expandDataCells(dom.Element row) {
    final values = <String>[];
    for (final cell in row.querySelectorAll('th, td')) {
      final text = _cleanCellText(cell.text);
      final span = int.tryParse(cell.attributes['colspan'] ?? '1') ?? 1;
      for (var i = 0; i < span.clamp(1, 16); i++) {
        values.add(text);
      }
    }
    return values;
  }

  static String _cleanCellText(String raw) => raw
      .replaceAll('\u00A0', ' ')
      .replaceAll('&nbsp;', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static int? _parseWeekdayLabel(String text) {
    if (text.contains('星期一') || text.contains('周一')) return 1;
    if (text.contains('星期二') || text.contains('周二')) return 2;
    if (text.contains('星期三') || text.contains('周三')) return 3;
    if (text.contains('星期四') || text.contains('周四')) return 4;
    if (text.contains('星期五') || text.contains('周五')) return 5;
    if (text.contains('星期六') || text.contains('周六')) return 6;
    if (text.contains('星期日') || text.contains('星期天') || text.contains('周日')) {
      return 7;
    }
    return null;
  }

  static int _mapPeriodToBigSlotIndex(String label, {required int fallbackPos}) {
    final norm = label.replaceAll(RegExp(r'\s+'), '');
    if (norm.contains('第一') ||
        norm.contains('1-3') ||
        norm.contains('010203') ||
        norm.contains('0102')) {
      return 0;
    }
    if (norm.contains('第二') ||
        norm.contains('4-5') ||
        norm.contains('0405') ||
        norm.contains('0304')) {
      return 1;
    }
    if (norm.contains('第三') ||
        norm.contains('6-7') ||
        norm.contains('0607') ||
        norm.contains('0506')) {
      return 2;
    }
    if (norm.contains('第四') ||
        norm.contains('8-10') ||
        norm.contains('080910') ||
        norm.contains('0708')) {
      return 3;
    }
    if (norm.contains('第五') ||
        norm.contains('11-13') ||
        norm.contains('111213') ||
        norm.contains('0910')) {
      return 4;
    }
    return fallbackPos.clamp(0, 4);
  }

  @visibleForTesting
  static void assertValidJwcPageForTest(
    String html, {
    required String pageLabel,
  }) =>
      _assertValidJwcPage(html, pageLabel: pageLabel);

  static void _assertValidJwcPage(String html, {required String pageLabel}) {
    if (html.contains('id="pwdFromId"') ||
        html.contains('id="casLoginForm"') ||
        html.contains('<title>统一身份认证') ||
        (html.contains('authserver') && html.contains('pwdEncryptSalt'))) {
      throw const IdsLoginException('教务登录态已失效，请重新登录');
    }
    if (NjustSession.isUnauthenticatedBkjwHtml(html)) {
      throw const IdsLoginException('教务系统返回登录页（未建立有效教务会话），请重新登录或切换 WebVPN');
    }
    if (html.contains('wengine-auth') ||
        (html.contains('webvpn.njust.edu.cn') && html.contains('cas_login'))) {
      throw const IdsLoginException('WebVPN 会话已失效，请重新登录');
    }
    final hasValidContent = html.contains('kbtable') ||
        html.contains('dataList') ||
        html.contains('id="xqid"') ||
        html.contains('name="xnxqh"') ||
        html.contains('name="xnxq01id"') ||
        html.contains('kbxx_classroom') ||
        html.contains('jsjy_query') ||
        html.contains('jxzl_query');
    final isEvalBlocked = html.contains('未评教') ||
        html.contains('请先评教') ||
        html.contains('评教未完成') ||
        html.contains('请先完成教学评价') ||
        html.contains('需要先进行教学评价');
    if (isEvalBlocked && !hasValidContent) {
      throw FormatException('教务系统提示需先完成教学评价，暂时无法拉取$pageLabel');
    }
  }

  static String _extractPageTitle(dom.Document doc) {
    final title = doc.querySelector('title')?.text.trim() ?? '';
    return title.isEmpty ? '无标题' : title;
  }

  static bool _hasScoreTable(dom.Document doc) => _findScoreTable(doc) != null;

  static dom.Element? _findScoreTable(dom.Document doc) {
    final dataList = doc.querySelector('#dataList');
    if (dataList != null && _extractScoreHeaderInfo(dataList).valid) {
      return dataList;
    }
    for (final table in doc.querySelectorAll('table')) {
      if (_extractScoreHeaderInfo(table).valid) {
        return table;
      }
    }
    return null;
  }

  static ({
    bool valid,
    int headerRowIndex,
    List<String> headers,
    int? idxSemester,
    int? idxCode,
    int? idxName,
    int? idxScore,
    int? idxCredit,
    int? idxGpa,
    int? idxAttr,
    int? idxNature,
    int? idxExam,
  }) _extractScoreHeaderInfo(dom.Element table) {
    final rows = table.querySelectorAll('tr');
    for (var rowIdx = 0; rowIdx < rows.length; rowIdx++) {
      final headers = _extractRowHeaders(rows[rowIdx]);
      if (headers.isEmpty) continue;
      final idxName = _findColumn(headers, ['课程名称', '课程名', '课程']);
      final idxScore = _findColumn(headers, ['总成绩', '成绩', '最终成绩']);
      if (idxName != null && idxScore != null) {
        return (
          valid: true,
          headerRowIndex: rowIdx,
          headers: headers,
          idxSemester: _findColumn(headers, ['开课学期', '学期']),
          idxCode: _findColumn(headers, ['课程编号', '课程代码', '课程号']),
          idxName: idxName,
          idxScore: idxScore,
          idxCredit: _findColumn(headers, ['学分']),
          idxGpa: _findColumn(headers, ['绩点']),
          idxAttr: _findColumn(headers, ['课程属性']),
          idxNature: _findColumn(headers, ['课程性质']),
          idxExam: _findColumn(headers, ['考试性质']),
        );
      }
    }
    return (
      valid: false,
      headerRowIndex: 0,
      headers: const [],
      idxSemester: null,
      idxCode: null,
      idxName: null,
      idxScore: null,
      idxCredit: null,
      idxGpa: null,
      idxAttr: null,
      idxNature: null,
      idxExam: null,
    );
  }

  /// Parses QiangZhi `xskb_list.do` HTML (`#kbtable` + optional `#dataList`).
  static ScheduleResult parseScheduleHtml(
    String html, {
    CourseCategoryCatalog? catalog,
    String source = 'bkjw',
    List<String> extraDataListHtmls = const [],
  }) =>
      _parseScheduleHtmlInternal(
        html,
        catalog: catalog,
        source: source,
        extraDataListHtmls: extraDataListHtmls,
      ).result;

  static ({ScheduleResult result, Set<String> explicitCourseIds})
      _parseScheduleHtmlInternal(
    String html, {
    CourseCategoryCatalog? catalog,
    String source = 'bkjw',
    List<String> extraDataListHtmls = const [],
  }) {
    final doc = html_parser.parse(html);

    // 1. Available & selected semesters.
    var selectedSemester = '';
    final semesters = <String>[];
    final termSelect = doc.querySelector('select[name="xnxq01id"], #xnxq01id');
    if (termSelect != null) {
      for (final opt in termSelect.querySelectorAll('option')) {
        final val = (opt.attributes['value'] ?? opt.text).trim();
        if (val.isEmpty) continue;
        semesters.add(val);
        if (opt.attributes.containsKey('selected')) {
          selectedSemester = val;
        }
      }
    }
    if (selectedSemester.isEmpty && semesters.isNotEmpty) {
      selectedSemester = semesters.first;
    }

    // 2. Enrich metadata (courseCode, credits, & exact section map) from #dataList (including paginated pages).
    final codeByName = <String, String>{};
    final creditByName = <String, double>{};
    final dataListSlots = <String, List<_DataListSlot>>{};
    _mergeDataListFromDoc(doc, codeByName, creditByName, dataListSlots);
    for (final extraHtml in extraDataListHtmls) {
      if (extraHtml.trim().isEmpty) continue;
      _mergeDataListFromDoc(
        html_parser.parse(extraHtml),
        codeByName,
        creditByName,
        dataListSlots,
      );
    }

    // 3. Parse #kbtable grid cells.
    final kbTable = doc.querySelector('#kbtable');
    final courses = <CourseBlockData>[];
    final explicitCourseIds = <String>{};
    if (kbTable != null) {
      final rows = kbTable.querySelectorAll('tr');
      var bigSectionRow = 0;
      for (final row in rows) {
        final cells = row.querySelectorAll('td');
        if (cells.isEmpty) continue;
        bigSectionRow++;
        final defaultRange = defaultSectionRangeForRow(
          bigSectionRow,
          row.querySelector('th')?.text ?? '',
        );

        for (var col = 0; col < cells.length && col < 7; col++) {
          final weekday = col + 1;
          final cell = cells[col];
          final contentDiv = _selectCellContentDiv(cell);
          final counterpartDiv = _selectCounterpartDiv(cell, contentDiv);
          final blocks = _splitCourseSegments(contentDiv);
          final counterpartSegments = counterpartDiv != null
              ? _splitCourseSegments(counterpartDiv)
              : const <String>[];

          for (var i = 0; i < blocks.length; i++) {
            final parsed = _parseCourseSegment(
              blocks[i],
              weekday: weekday,
              defaultStart: defaultRange.$1,
              defaultEnd: defaultRange.$2,
              codeByName: codeByName,
              creditByName: creditByName,
              catalog: catalog,
              seq: '${bigSectionRow}_${col}_$i',
            );
            if (parsed == null) continue;

            var course = parsed.course;
            var hasExplicit = parsed.hasExplicitSections;

            // Check sibling div (.kbcontent vs .kbcontent1) if primary block lacked small sections.
            if (!hasExplicit && counterpartSegments.isNotEmpty) {
              final normCourseName = _normalizeCourseName(course.name);
              for (final altHtml in counterpartSegments) {
                final altParsed = _parseCourseSegment(
                  altHtml,
                  weekday: weekday,
                  defaultStart: defaultRange.$1,
                  defaultEnd: defaultRange.$2,
                  codeByName: codeByName,
                  creditByName: creditByName,
                  catalog: catalog,
                  seq: '${bigSectionRow}_${col}_alt',
                );
                if (altParsed != null &&
                    altParsed.hasExplicitSections &&
                    _normalizeCourseName(altParsed.course.name) ==
                        normCourseName) {
                  course = course.copyWith(
                    startSection: altParsed.course.startSection,
                    endSection: altParsed.course.endSection,
                  );
                  hasExplicit = true;
                  break;
                }
              }
            }

            // Refine using #dataList `上课时间` when #kbtable didn't specify small sections.
            if (!hasExplicit && dataListSlots.isNotEmpty) {
              final matchedSlot = _findMatchingDataListSlot(
                dataListSlots,
                courseName: course.name,
                teacher: course.teacher,
                weekday: weekday,
                defaultStart: defaultRange.$1,
                defaultEnd: defaultRange.$2,
              );
              if (matchedSlot != null) {
                course = course.copyWith(
                  startSection: matchedSlot.startSection,
                  endSection: matchedSlot.endSection,
                );
                hasExplicit = true;
              }
            }

            if (hasExplicit) {
              explicitCourseIds.add(course.id);
            }
            courses.add(course);
          }
        }
      }
    }

    return (
      result: ScheduleResult(
        semester: selectedSemester,
        availableSemesters: semesters,
        courses: courses,
        syncedAt: ScheduleTimeFormat.nowBeijing(),
        source: source,
      ),
      explicitCourseIds: explicitCourseIds,
    );
  }

  /// Cross-validates and merges `xskb_print.do` exact small sections onto `#kbtable` courses.
  static ScheduleResult mergeScheduleSources({
    required ScheduleResult htmlResult,
    required ScheduleResult? printResult,
    Set<String> explicitCourseIds = const {},
  }) {
    if (printResult == null || printResult.courses.isEmpty) {
      return htmlResult;
    }
    if (htmlResult.courses.isEmpty) {
      return printResult.copyWith(
        semester: htmlResult.semester.isNotEmpty
            ? htmlResult.semester
            : printResult.semester,
        availableSemesters: htmlResult.availableSemesters.isNotEmpty
            ? htmlResult.availableSemesters
            : printResult.availableSemesters,
        source: 'bkjw-print',
      );
    }

    final mergedCourses = <CourseBlockData>[];
    for (final course in htmlResult.courses) {
      final normName = _normalizeCourseName(course.name);
      final courseBig = ScheduleTimeFormat.sectionAt(course.startSection).bigSection;
      final hasExplicit = explicitCourseIds.contains(course.id);

      CourseBlockData? bestMatch;
      var bestScore = -1;
      for (final p in printResult.courses) {
        if (p.weekday != course.weekday) continue;
        final pNorm = _normalizeCourseName(p.name);
        if (pNorm != normName &&
            !pNorm.contains(normName) &&
            !normName.contains(pNorm)) {
          continue;
        }
        final pBig = ScheduleTimeFormat.sectionAt(p.startSection).bigSection;
        final sameBig = pBig == courseBig;
        final overlapsRange = p.startSection <= course.endSection &&
            p.endSection >= course.startSection;
        if (!sameBig && !overlapsRange) continue;

        final overlapWeeks =
            course.weekSpec.weeks.intersection(p.weekSpec.weeks).length;
        final score = (pNorm == normName ? 100 : 50) + overlapWeeks;
        if (score > bestScore) {
          bestScore = score;
          bestMatch = p;
        }
      }

      if (bestMatch != null) {
        final courseSpan = course.endSection - course.startSection;
        final printSpan = bestMatch.endSection - bestMatch.startSection;
        final shouldRefineSections = !hasExplicit &&
            !ScheduleTimeFormat.isNoonSection(course.startSection) &&
            !ScheduleTimeFormat.isNoonSection(bestMatch.startSection) &&
            bestMatch.startSection >= course.startSection &&
            bestMatch.endSection <= course.endSection &&
            printSpan < courseSpan;
        mergedCourses.add(
          course.copyWith(
            startSection:
                shouldRefineSections ? bestMatch.startSection : course.startSection,
            endSection:
                shouldRefineSections ? bestMatch.endSection : course.endSection,
            classroom: course.classroom.isEmpty && bestMatch.classroom.isNotEmpty
                ? bestMatch.classroom
                : course.classroom,
            teacher: course.teacher.isEmpty && bestMatch.teacher.isNotEmpty
                ? bestMatch.teacher
                : course.teacher,
          ),
        );
      } else {
        mergedCourses.add(course);
      }
    }

    return htmlResult.copyWith(
      courses: mergedCourses,
      source: 'bkjw+print',
    );
  }

  /// Parses QiangZhi `cjcx_list` HTML (`#dataList`).
  static List<ScoreEntry> parseScoresHtml(String html) {
    final doc = html_parser.parse(html);
    final table = _findScoreTable(doc) ??
        doc.querySelector('#dataList') ??
        doc.querySelector('table');
    if (table == null) return const [];

    final headerInfo = _extractScoreHeaderInfo(table);
    final idxSemester = headerInfo.idxSemester;
    final idxCode = headerInfo.idxCode;
    final idxName = headerInfo.idxName;
    final idxScore = headerInfo.idxScore;
    final idxCredit = headerInfo.idxCredit;
    final idxGpa = headerInfo.idxGpa;
    final idxAttr = headerInfo.idxAttr;
    final idxNature = headerInfo.idxNature;
    final idxExam = headerInfo.idxExam;

    if (idxName == null || idxScore == null) return const [];

    final entries = <ScoreEntry>[];
    var rowIdx = 0;
    for (final row in table.querySelectorAll('tr').skip(headerInfo.headerRowIndex + 1)) {
      final cells = row.querySelectorAll('td');
      if (cells.length <= idxName || cells.length <= idxScore) continue;
      if (cells.any((c) => c.text.contains('未查询到数据'))) continue;
      final name = cells[idxName].text.trim();
      final scoreText = cells[idxScore].text.trim();
      if (name.isEmpty || scoreText.isEmpty) continue;

      final semester = (idxSemester != null && idxSemester < cells.length)
          ? cells[idxSemester].text.trim()
          : '';
      final code = (idxCode != null && idxCode < cells.length)
          ? cells[idxCode].text.trim()
          : '';
      final credit = (idxCredit != null && idxCredit < cells.length)
          ? (double.tryParse(cells[idxCredit].text.trim()) ?? 0.0)
          : 0.0;
      final gpa = (idxGpa != null && idxGpa < cells.length)
          ? double.tryParse(cells[idxGpa].text.trim())
          : null;

      entries.add(
        ScoreEntry(
          id: 'score_${semester}_${code}_${rowIdx++}',
          semester: semester,
          courseCode: code,
          courseName: name,
          scoreText: scoreText,
          credit: credit,
          gpa: gpa,
          courseAttribute: (idxAttr != null && idxAttr < cells.length)
              ? cells[idxAttr].text.trim()
              : '',
          courseNature: (idxNature != null && idxNature < cells.length)
              ? cells[idxNature].text.trim()
              : '',
          examType: (idxExam != null && idxExam < cells.length)
              ? cells[idxExam].text.trim()
              : '',
        ),
      );
    }
    return entries;
  }

  /// Parses QiangZhi `djkscj_list` HTML (CET-4 / CET-6 / national level exams).
  static List<CetScoreEntry> parseCetScoresHtml(String html) {
    final doc = html_parser.parse(html);
    final table = _findCetScoreTable(doc);
    if (table == null) return const [];

    final headerInfo = _extractCetHeaderInfo(table);
    final idxName = headerInfo.idxName;
    if (idxName == null) return const [];

    final entries = <(int, CetScoreEntry)>[];
    var rowIdx = 0;
    for (final row in table.querySelectorAll('tr').skip(headerInfo.headerRowCount)) {
      final cells = row.querySelectorAll('td');
      if (cells.length <= idxName) continue;
      if (cells.any((c) =>
          c.text.contains('未查询到数据') ||
          c.text.contains('暂无数据') ||
          c.text.contains('没有找到'))) {
        continue;
      }

      String readCell(int? idx) {
        if (idx == null || idx >= cells.length) return '';
        final cleaned = cells[idx]
            .text
            .replaceAll('\u00A0', ' ')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        if (cleaned == '-' || cleaned == '--' || cleaned == '无') {
          return '';
        }
        return cleaned;
      }

      final examName = readCell(idxName);
      if (examName.isEmpty) continue;

      final totalScore = readCell(headerInfo.idxTotal);
      final writtenScore = readCell(headerInfo.idxWritten);
      final machineScore = readCell(headerInfo.idxMachine);
      final levelText = readCell(headerInfo.idxLevel);
      final writtenLevel = readCell(headerInfo.idxWrittenLevel);
      final machineLevel = readCell(headerInfo.idxMachineLevel);
      final examDate = readCell(headerInfo.idxDate);
      final ticketNumber = readCell(headerInfo.idxTicket);

      bool isMeaningfulScore(String v) =>
          v.isNotEmpty && v != '0' && v != '0.0' && v != '0.00';

      final scoreCandidates = [totalScore, writtenScore, machineScore];
      final levelCandidates = [levelText, writtenLevel, machineLevel];

      var scoreText = scoreCandidates.firstWhere(
        isMeaningfulScore,
        orElse: () => '',
      );
      if (scoreText.isEmpty) {
        scoreText = levelCandidates.firstWhere(
          (v) => v.isNotEmpty,
          orElse: () => '',
        );
      }
      if (scoreText.isEmpty) {
        scoreText = scoreCandidates.firstWhere(
          (v) => v.isNotEmpty,
          orElse: () => '',
        );
      }
      if (scoreText.isEmpty) continue;

      final effectiveLevel = levelText.isNotEmpty
          ? levelText
          : (writtenLevel.isNotEmpty ? writtenLevel : machineLevel);

      final entry = CetScoreEntry(
        id: 'cet_${rowIdx}_${examName.hashCode}_${examDate.hashCode}',
        examName: examName,
        scoreText: scoreText,
        writtenScore: writtenScore,
        machineScore: machineScore,
        totalScore: totalScore,
        levelText: effectiveLevel,
        examDate: examDate,
        ticketNumber: ticketNumber,
      );
      entries.add((rowIdx++, entry));
    }

    entries.sort((a, b) {
      final keyA = _normalizeCetDateKey(a.$2.examDate);
      final keyB = _normalizeCetDateKey(b.$2.examDate);
      if (keyA != keyB) return keyB.compareTo(keyA);
      return a.$1.compareTo(b.$1);
    });
    return [for (final item in entries) item.$2];
  }

  static int _normalizeCetDateKey(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 8) {
      return int.tryParse(digits.substring(0, 8)) ?? 0;
    }
    if (digits.length == 6) {
      return int.tryParse('${digits}00') ?? 0;
    }
    if (digits.length == 4) {
      return int.tryParse('${digits}0000') ?? 0;
    }
    return 0;
  }

  static dom.Element? _findCetScoreTable(dom.Document doc) {
    final dataList = doc.querySelector('#dataList');
    if (dataList != null && _extractCetHeaderInfo(dataList).valid) {
      return dataList;
    }
    for (final table in doc.querySelectorAll('table')) {
      if (_extractCetHeaderInfo(table).valid) {
        return table;
      }
    }
    return null;
  }

  static ({
    bool valid,
    int headerRowCount,
    int? idxName,
    int? idxTotal,
    int? idxWritten,
    int? idxMachine,
    int? idxLevel,
    int? idxWrittenLevel,
    int? idxMachineLevel,
    int? idxDate,
    int? idxTicket,
  }) _extractCetHeaderInfo(dom.Element table) {
    final expanded = _extractMergedHeaderRows(table);
    if (expanded.headers.isEmpty) {
      return (
        valid: false,
        headerRowCount: 0,
        idxName: null,
        idxTotal: null,
        idxWritten: null,
        idxMachine: null,
        idxLevel: null,
        idxWrittenLevel: null,
        idxMachineLevel: null,
        idxDate: null,
        idxTicket: null,
      );
    }

    final headers = expanded.headers;
    int? findMatching(bool Function(String h) predicate) {
      for (var i = 0; i < headers.length; i++) {
        if (predicate(headers[i])) return i;
      }
      return null;
    }

    final idxName = _findColumn(headers, [
      '考级课程',
      '考试名称',
      '等级考试名称',
      '等级考试',
      '考试科目',
      '课程名称',
      '级别名称',
    ]);
    final idxTotal =
        findMatching((h) => (h.contains('总成绩') || h.contains('总分')) && !h.contains('等级')) ??
        findMatching((h) =>
            h.contains('成绩') &&
            !h.contains('笔试') &&
            !h.contains('机试') &&
            !h.contains('口试') &&
            !h.contains('听力') &&
            !h.contains('阅读') &&
            !h.contains('写作') &&
            !h.contains('等级'));
    final idxWritten = findMatching((h) => h.contains('笔试') && !h.contains('等级'));
    final idxMachine = findMatching(
      (h) => (h.contains('机试') || h.contains('口试')) && !h.contains('等级'),
    );
    final idxLevel =
        findMatching((h) => h.contains('总等级') || (h.contains('总') && h.contains('等级'))) ??
        findMatching((h) =>
            (h.contains('等级') && !h.contains('等级考试')) ||
            h.contains('状态') ||
            h.contains('是否通过'));
    final idxWrittenLevel = findMatching((h) => h.contains('笔试') && h.contains('等级'));
    final idxMachineLevel = findMatching((h) => h.contains('机试') && h.contains('等级'));
    final idxDate = _findColumn(headers, ['考试日期', '考试时间', '日期', '时间', '学期']);
    final idxTicket = _findColumn(headers, ['准考证号', '准考证', '考号']);

    final valid = idxName != null &&
        (idxTotal != null || idxWritten != null || idxLevel != null);
    return (
      valid: valid,
      headerRowCount: expanded.headerRowCount,
      idxName: idxName,
      idxTotal: idxTotal,
      idxWritten: idxWritten,
      idxMachine: idxMachine,
      idxLevel: idxLevel,
      idxWrittenLevel: idxWrittenLevel,
      idxMachineLevel: idxMachineLevel,
      idxDate: idxDate,
      idxTicket: idxTicket,
    );
  }

  /// Expands multi-row `colspan` / `rowspan` table headers into per-column labels.
  static ({int headerRowCount, List<String> headers}) _extractMergedHeaderRows(
    dom.Element table,
  ) {
    final rows = table.querySelectorAll('tr');
    if (rows.isEmpty) return (headerRowCount: 0, headers: const []);

    final grid = <List<String?>>[];
    var headerRowCount = 0;

    for (var r = 0; r < rows.length && r < 3; r++) {
      final row = rows[r];
      final cells = row.querySelectorAll('th, td');
      if (cells.isEmpty) break;

      final isAllTh = cells.every((c) => c.localName == 'th');
      final hasPendingRowspan = r < grid.length && grid[r].any((v) => v != null);
      if (r > 0 && !isAllTh && !hasPendingRowspan) break;

      while (grid.length <= r) {
        grid.add(<String?>[]);
      }

      var col = 0;
      for (final cell in cells) {
        while (col < grid[r].length && grid[r][col] != null) {
          col++;
        }
        final text = cell.text.replaceAll(RegExp(r'\s+'), '').trim();
        final rowspan = (int.tryParse(cell.attributes['rowspan'] ?? '1') ?? 1)
            .clamp(1, 3);
        final colspan = (int.tryParse(cell.attributes['colspan'] ?? '1') ?? 1)
            .clamp(1, 20);

        for (var dr = 0; dr < rowspan && r + dr < 3; dr++) {
          while (grid.length <= r + dr) {
            grid.add(<String?>[]);
          }
          final targetRow = grid[r + dr];
          while (targetRow.length < col + colspan) {
            targetRow.add(null);
          }
          for (var dc = 0; dc < colspan; dc++) {
            targetRow[col + dc] = text;
          }
        }
        col += colspan;
      }
      headerRowCount = r + 1;
    }

    if (headerRowCount == 0 || grid.isEmpty) {
      return (headerRowCount: 0, headers: const []);
    }

    final maxCols = grid
        .take(headerRowCount)
        .fold<int>(0, (m, row) => row.length > m ? row.length : m);
    final headers = <String>[];
    for (var c = 0; c < maxCols; c++) {
      final parts = <String>[];
      for (var r = 0; r < headerRowCount; r++) {
        final v = c < grid[r].length ? (grid[r][c] ?? '') : '';
        if (v.isNotEmpty && (parts.isEmpty || parts.last != v)) {
          parts.add(v);
        }
      }
      headers.add(parts.join('/'));
    }
    return (headerRowCount: headerRowCount, headers: headers);
  }

  /// Parses QiangZhi `xsksap_list` HTML (`#dataList`).
  static List<ExamEntry> parseExamsHtml(String html) {
    final doc = html_parser.parse(html);
    final table = doc.querySelector('#dataList') ?? doc.querySelector('table');
    if (table == null) return const [];

    final headers = _extractHeaders(table);
    final idxCode = _findColumn(headers, ['课程编号', '课程代码']);
    final idxName = _findColumn(headers, ['课程名称', '课程']);
    final idxTime = _findColumn(headers, ['考试时间', '时间']);
    final idxRoom = _findColumn(headers, ['考场', '考试地点', '地点']);
    final idxSeat = _findColumn(headers, ['座位号', '座号']);
    final idxCampus = _findColumn(headers, ['校区']);

    if (idxName == null) return const [];

    final entries = <ExamEntry>[];
    var idx = 0;
    for (final row in table.querySelectorAll('tr').skip(1)) {
      final cells = row.querySelectorAll('td');
      if (cells.length <= idxName) continue;
      final name = cells[idxName].text.trim();
      if (name.isEmpty) continue;

      final timeText = (idxTime != null && idxTime < cells.length)
          ? cells[idxTime].text.trim()
          : '';
      final parsedTimes = _parseExamTimeRange(timeText);

      entries.add(
        ExamEntry(
          id: 'exam_${idx++}_${name.hashCode}',
          courseName: name,
          courseCode: (idxCode != null && idxCode < cells.length)
              ? cells[idxCode].text.trim()
              : '',
          startDateTime: parsedTimes.$1,
          endDateTime: parsedTimes.$2,
          timeText: timeText,
          room: (idxRoom != null && idxRoom < cells.length)
              ? cells[idxRoom].text.trim()
              : '',
          seat: (idxSeat != null && idxSeat < cells.length)
              ? cells[idxSeat].text.trim()
              : '',
          campus: (idxCampus != null && idxCampus < cells.length)
              ? cells[idxCampus].text.trim()
              : '',
        ),
      );
    }
    return entries;
  }

  static (DateTime?, DateTime?) _parseExamTimeRange(String raw) {
    final m = RegExp(
      r'(\d{4})[-/年](\d{1,2})[-/月](\d{1,2})[日\sT]*(\d{1,2}):(\d{2})\s*[-~至]\s*(\d{1,2}):(\d{2})',
    ).firstMatch(raw);
    if (m == null) return (null, null);
    final y = int.parse(m.group(1)!);
    final mo = int.parse(m.group(2)!);
    final d = int.parse(m.group(3)!);
    final sh = int.parse(m.group(4)!);
    final sm = int.parse(m.group(5)!);
    final eh = int.parse(m.group(6)!);
    final em = int.parse(m.group(7)!);
    return (DateTime(y, mo, d, sh, sm), DateTime(y, mo, d, eh, em));
  }

  static dom.Element _selectCellContentDiv(dom.Element cell) {
    final kb = cell.querySelector('.kbcontent');
    final kb1 = cell.querySelector('.kbcontent1');
    if (kb != null && _hasMeaningfulHtmlContent(kb)) return kb;
    if (kb1 != null && _hasMeaningfulHtmlContent(kb1)) return kb1;
    return kb ?? kb1 ?? cell;
  }

  static dom.Element? _selectCounterpartDiv(
    dom.Element cell,
    dom.Element selected,
  ) {
    final kb = cell.querySelector('.kbcontent');
    final kb1 = cell.querySelector('.kbcontent1');
    if (identical(selected, kb)) return kb1;
    if (identical(selected, kb1)) return kb;
    return null;
  }

  static bool _hasMeaningfulHtmlContent(dom.Element el) {
    final text = el.text.replaceAll('\u00A0', '').trim();
    return text.isNotEmpty;
  }

  static List<String> _extractRowHeaders(dom.Element row) => row
      .querySelectorAll('th, td')
      .map((e) => e.text.replaceAll(RegExp(r'\s+'), '').trim())
      .toList();

  static List<String> _extractHeaders(dom.Element table) {
    final firstRow = table.querySelector('tr');
    if (firstRow == null) return const [];
    return _extractRowHeaders(firstRow);
  }

  static int? _findColumn(List<String> headers, List<String> candidates) {
    for (final candidate in candidates) {
      final exact = headers.indexOf(candidate);
      if (exact >= 0) return exact;
    }
    for (final candidate in candidates) {
      for (var i = 0; i < headers.length; i++) {
        if (headers[i].contains(candidate)) return i;
      }
    }
    return null;
  }

  static (int, int) defaultSectionRangeForRow(int row, String thText) {
    final cleaned = thText.replaceAll(RegExp(r'\d{1,2}:\d{2}'), '');
    if (cleaned.contains('中午') || cleaned.contains('午间')) {
      return (ScheduleTimeFormat.noonSection, ScheduleTimeFormat.noonSection);
    }
    final explicit =
        RegExp(r'(\d{1,2}(?:\s*[-~,、]\s*\d{1,2})+)').firstMatch(cleaned);
    if (explicit != null) {
      final nums = RegExp(r'\d{1,2}')
          .allMatches(explicit.group(1)!)
          .map((m) => int.parse(m.group(0)!))
          .toList();
      if (nums.isNotEmpty &&
          nums.every((n) => n >= 1 && n <= ScheduleTimeFormat.maxSection)) {
        nums.sort();
        return (nums.first, nums.last);
      }
    }
    if (cleaned.contains('第一大节') || cleaned.contains('一大节')) {
      return ScheduleTimeFormat.bigSectionRange(1);
    }
    if (cleaned.contains('第二大节') || cleaned.contains('二大节')) {
      return ScheduleTimeFormat.bigSectionRange(2);
    }
    if (cleaned.contains('第三大节') || cleaned.contains('三大节')) {
      return ScheduleTimeFormat.bigSectionRange(3);
    }
    if (cleaned.contains('第四大节') || cleaned.contains('四大节')) {
      return ScheduleTimeFormat.bigSectionRange(4);
    }
    if (cleaned.contains('第五大节') || cleaned.contains('五大节')) {
      return ScheduleTimeFormat.bigSectionRange(5);
    }
    return ScheduleTimeFormat.bigSectionRange(row);
  }

  /// Parses explicit small-section ranges from strings such as `01-02`, `0102`, `010203`, `1-2小节`.
  static List<(int, int)> parseSectionRanges(String raw) {
    final normalized = raw.replaceAll('\u00A0', ' ').trim();
    if (normalized.isEmpty) return const [];

    final ranges = <(int, int)>[];
    final segments = normalized.split(
      RegExp(r'[;；、](?=\s*第?\s*\d{1,2}\s*[-~])|(?<=\d)\s*,\s*(?=第?\s*\d{1,2}\s*[-~])'),
    );

    for (final rawSeg in segments) {
      var seg = rawSeg
          .replaceFirst(RegExp(r'^第\s*'), '')
          .replaceFirst(RegExp(r'\s*小?节$'), '')
          .trim();
      if (seg.isEmpty) continue;

      final compactDigits = RegExp(r'^(\d{4,6})$').firstMatch(seg);
      if (compactDigits != null) {
        final code = compactDigits.group(1)!;
        if (code.length.isEven) {
          final nums = <int>[];
          for (var i = 0; i < code.length; i += 2) {
            nums.add(int.parse(code.substring(i, i + 2)));
          }
          final validBounds = nums.every(
            (n) => n >= 1 && n <= ScheduleTimeFormat.maxSection,
          );
          var strictlyAscending = true;
          for (var i = 0; i + 1 < nums.length; i++) {
            if (nums[i + 1] <= nums[i] ||
                (nums.length >= 3 && nums[i + 1] != nums[i] + 1)) {
              strictlyAscending = false;
              break;
            }
          }
          if (validBounds && strictlyAscending) {
            ranges.add((nums.first, nums.last));
          }
        }
        continue;
      }

      if (seg.contains('周')) continue;
      if (!RegExp(r'^\d{1,2}(?:\s*[-~,、]\s*\d{1,2})*$').hasMatch(seg)) {
        continue;
      }
      final nums = RegExp(r'\d{1,2}')
          .allMatches(seg)
          .map((m) => int.parse(m.group(0)!))
          .toList();
      if (nums.isNotEmpty &&
          nums.every((n) => n >= 1 && n <= ScheduleTimeFormat.maxSection)) {
        nums.sort();
        ranges.add((nums.first, nums.last));
      }
    }
    return ranges;
  }

  /// Extracts explicit small-section bounds (e.g. `[01-02节]`, `[0102]`, `(1-2小节)`) from text.
  static (int, int)? extractExplicitSectionRange(String text) {
    final normalized = text.replaceAll('\u00A0', ' ').trim();
    if (normalized.isEmpty) return null;

    // 1. Bracketed sections ending with 节/小节: [01-02节], [0102节], [01-02-03小节].
    for (final m in RegExp(r'\[([^\]]*小?节)\]').allMatches(normalized)) {
      final parsed = parseSectionRanges(m.group(1)!);
      if (parsed.isNotEmpty) return parsed.first;
    }

    // 2. Bracketed section list or compact digits without "节": [01-02], [0102], [010203].
    for (final m in RegExp(
      r'\[(\s*(?:\d{1,2}(?:\s*[-~,、]\s*\d{1,2})+|\d{4,6})\s*)\](?!\s*周)',
    ).allMatches(normalized)) {
      final parsed = parseSectionRanges(m.group(1)!);
      if (parsed.isNotEmpty) return parsed.first;
    }

    // 3. Parenthesized sections: (01-02节), （1-2小节）, (0102节).
    for (final m in RegExp(
      r'[（(]\s*第?\s*([^)）]+?)\s*小?节\s*[)）]',
    ).allMatches(normalized)) {
      final parsed = parseSectionRanges(m.group(1)!);
      if (parsed.isNotEmpty) return parsed.first;
    }

    // 4. Plain text sections: 第1-2节, 1-2小节, 01-02节.
    final plainMatch = RegExp(
      r'(?:第\s*(\d{1,2}(?:\s*[-~,、]\s*\d{1,2})*)\s*小?节)|(?:(?<![\d.])(\d{1,2}(?:\s*[-~,、]\s*\d{1,2})+)\s*小?节)',
    ).firstMatch(normalized);
    if (plainMatch != null) {
      final slice = plainMatch.group(1) ?? plainMatch.group(2) ?? '';
      final parsed = parseSectionRanges(slice);
      if (parsed.isNotEmpty) return parsed.first;
    }

    return null;
  }

  /// Returns true when a plain timetable line looks like a building/classroom name.
  static bool looksLikeClassroomLine(String line) {
    if (line.contains('教授') ||
        line.contains('教师') ||
        line.contains('助教') ||
        line.contains('讲师') ||
        line.contains('研究员') ||
        line.contains('实验师')) {
      return false;
    }
    return line.contains('楼') ||
        line.contains('室') ||
        line.contains('馆') ||
        line.contains('操场') ||
        line.contains('球场') ||
        line.contains('体育场') ||
        line.contains('田径场') ||
        line.contains('线上') ||
        line.contains('中心') ||
        RegExp(r'(?:[一二三四五六七八九十\d]|新|旧|主|东|西|南|北)教').hasMatch(line) ||
        RegExp(r'[A-Za-z]-?\d{2,4}|\d{3,4}').hasMatch(line);
  }

  static void _mergeDataListFromDoc(
    dom.Document doc,
    Map<String, String> codeByName,
    Map<String, double> creditByName,
    Map<String, List<_DataListSlot>> dataListSlots,
  ) {
    final dataTable =
        doc.querySelector('#dataList') ?? _findScheduleDataListTable(doc);
    if (dataTable == null) return;
    final headers = _extractHeaders(dataTable);
    final idxCode = _findColumn(headers, ['课程号', '课程编号', '课程代码']);
    final idxName = _findColumn(headers, ['课程名称', '课程']);
    final idxCredit = _findColumn(headers, ['学分']);
    for (final row in dataTable.querySelectorAll('tr').skip(1)) {
      final cells = row.querySelectorAll('td');
      if (cells.isEmpty || idxName == null || idxName >= cells.length) continue;
      final name = cells[idxName].text.trim();
      if (name.isEmpty) continue;
      if (idxCode != null && idxCode < cells.length) {
        final code = cells[idxCode].text.trim();
        if (code.isNotEmpty) codeByName[name] = code;
      }
      if (idxCredit != null && idxCredit < cells.length) {
        final credit = double.tryParse(cells[idxCredit].text.trim());
        if (credit != null) creditByName[name] = credit;
      }
    }
    final pageSlots = _parseDataListSectionMap(dataTable);
    for (final entry in pageSlots.entries) {
      final list = dataListSlots.putIfAbsent(entry.key, () => []);
      for (final slot in entry.value) {
        final exists = list.any(
          (s) =>
              s.weekday == slot.weekday &&
              s.startSection == slot.startSection &&
              s.endSection == slot.endSection &&
              s.teacher == slot.teacher,
        );
        if (!exists) list.add(slot);
      }
    }
  }

  static String _normalizeCourseName(String raw) => raw
      .replaceAll('\u00A0', ' ')
      .replaceAll('（', '(')
      .replaceAll('）', ')')
      .replaceAll(RegExp(r'\s+'), '')
      .trim();

  static dom.Element? _findScheduleDataListTable(dom.Document doc) {
    for (final table in doc.querySelectorAll('table')) {
      if ((table.attributes['id'] ?? '').toLowerCase() == 'kbtable') continue;
      final headers = _extractHeaders(table);
      final hasName = _findColumn(headers, ['课程名称', '课程']) != null;
      final hasMeta =
          _findColumn(headers, ['上课时间', '开课时间', '学分', '课程号', '课程编号']) !=
              null;
      if (hasName && hasMeta) return table;
    }
    return null;
  }

  static Map<String, List<_DataListSlot>> _parseDataListSectionMap(
    dom.Element dataTable,
  ) {
    final headers = _extractHeaders(dataTable);
    final idxName = _findColumn(headers, ['课程名称', '课程']);
    final idxTeacher = _findColumn(headers, ['教师', '任课教师', '老师']);
    final idxTime = _findColumn(headers, ['上课时间', '开课时间', '时间地点', '时间', '节次']);

    if (idxName == null) return const {};

    const cnDayMap = {
      '一': 1,
      '二': 2,
      '三': 3,
      '四': 4,
      '五': 5,
      '六': 6,
      '日': 7,
      '天': 7,
    };

    final slotsByCourse = <String, List<_DataListSlot>>{};
    for (final row in dataTable.querySelectorAll('tr').skip(1)) {
      final cells = row.querySelectorAll('td');
      if (cells.length <= idxName) continue;
      final courseName = _normalizeCourseName(cells[idxName].text);
      if (courseName.isEmpty) continue;
      final teacher = (idxTeacher != null && idxTeacher < cells.length)
          ? cells[idxTeacher].text.replaceAll(RegExp(r'\s+'), '').trim()
          : '';

      final candidateTexts = <String>[
        if (idxTime != null && idxTime < cells.length) cells[idxTime].text,
        if (idxTime == null)
          for (var c = 0; c < cells.length; c++)
            if (c != idxName) cells[c].text,
      ];

      final rowSlots = <_DataListSlot>[];
      for (final rawText in candidateTexts) {
        final text = rawText.replaceAll('\u00A0', ' ').trim();
        if (text.isEmpty) continue;

        // Pattern 1: 星期一(1-2), 星期一(0102), 周三(08-09节), 星期五[1-2小节]
        for (final m in RegExp(
          r'(?:星期|周)([一二三四五六日天])\s*[（(\[]([^)）\]]+)[)）\]]',
        ).allMatches(text)) {
          final weekday = cnDayMap[m.group(1)!];
          if (weekday == null) continue;
          for (final range in parseSectionRanges(m.group(2)!)) {
            rowSlots.add(
              _DataListSlot(
                weekday: weekday,
                startSection: range.$1,
                endSection: range.$2,
                teacher: teacher,
              ),
            );
          }
        }

        // Pattern 2: 星期一 第1-2节, 周二1-2小节
        for (final m in RegExp(
          r'(?:星期|周)([一二三四五六日天])\s*第?\s*(\d{1,2}(?:\s*[-~,、]\s*\d{1,2})*)\s*小?节',
        ).allMatches(text)) {
          final weekday = cnDayMap[m.group(1)!];
          if (weekday == null) continue;
          for (final range in parseSectionRanges(m.group(2)!)) {
            rowSlots.add(
              _DataListSlot(
                weekday: weekday,
                startSection: range.$1,
                endSection: range.$2,
                teacher: teacher,
              ),
            );
          }
        }

        // Pattern 3: QiangZhi kcsj 5/7-digit codes (e.g. 10102, 1010203, 3080910, 21414).
        for (final m in RegExp(
          r'(?<!\d)([1-7])((?:0[1-9]|1[0-4]){2,3})(?!\d)',
        ).allMatches(text)) {
          final weekday = int.tryParse(m.group(1)!);
          if (weekday == null) continue;
          for (final range in parseSectionRanges(m.group(2)!)) {
            rowSlots.add(
              _DataListSlot(
                weekday: weekday,
                startSection: range.$1,
                endSection: range.$2,
                teacher: teacher,
              ),
            );
          }
        }
      }

      if (rowSlots.isNotEmpty) {
        slotsByCourse.putIfAbsent(courseName, () => []).addAll(rowSlots);
      }
    }
    return slotsByCourse;
  }

  static _DataListSlot? _findMatchingDataListSlot(
    Map<String, List<_DataListSlot>> slotsByCourse, {
    required String courseName,
    required String teacher,
    required int weekday,
    required int defaultStart,
    required int defaultEnd,
  }) {
    final candidates = slotsByCourse[_normalizeCourseName(courseName)];
    if (candidates == null || candidates.isEmpty) return null;

    final cleanTeacher = teacher.replaceAll(RegExp(r'\s+'), '').trim();
    final matching = candidates.where((slot) =>
        slot.weekday == weekday &&
        slot.startSection >= defaultStart &&
        slot.endSection <= defaultEnd).toList();
    if (matching.isEmpty) return null;

    if (cleanTeacher.isNotEmpty) {
      for (final slot in matching) {
        if (slot.teacher.isNotEmpty &&
            (slot.teacher.contains(cleanTeacher) ||
                cleanTeacher.contains(slot.teacher))) {
          return slot;
        }
      }
    }
    return matching.first;
  }

  static List<String> _splitCourseSegments(dom.Element contentDiv) {
    final inner = contentDiv.innerHtml.trim();
    if (inner.isEmpty || inner == '&nbsp;') return const [];
    return inner
        .split(RegExp(r'-{5,}(?:<br\s*/?>)?'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty && s != '&nbsp;')
        .toList();
  }

  static ({CourseBlockData course, bool hasExplicitSections})? _parseCourseSegment(
    String segmentHtml, {
    required int weekday,
    required int defaultStart,
    required int defaultEnd,
    required Map<String, String> codeByName,
    required Map<String, double> creditByName,
    CourseCategoryCatalog? catalog,
    required String seq,
  }) {
    final frag = html_parser.parseFragment(segmentHtml);
    var teacher = frag.querySelector('font[title*="老师"], font[title*="教师"]')?.text.trim() ?? '';
    var weekText = frag.querySelector('font[title*="周次"]')?.text.trim() ?? '';
    final sectionFontText =
        frag.querySelector('font[title*="节次"], font[title*="节"]')?.text.trim() ?? '';
    var classroom = frag.querySelector('font[title*="教室"], font[title*="地点"]')?.text.trim() ?? '';
    final groupName = frag.querySelector('font[title*="分组"]')?.text.trim();

    // Extract course name from text lines before <font> tags.
    final normalizedHtml = segmentHtml
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
    final plainLines = html_parser
        .parseFragment(normalizedHtml)
        .text!
        .split('\n')
        .map((l) => l.replaceAll('\u00A0', ' ').trim())
        .where((l) => l.isNotEmpty)
        .toList();

    if (plainLines.isEmpty) return null;

    // Exclude lines matching teacher/week/classroom/group to obtain course name.
    String courseName = '';
    for (final line in plainLines) {
      if (line == teacher ||
          line == weekText ||
          line == sectionFontText ||
          line == classroom ||
          line == groupName) {
        continue;
      }
      courseName = line;
      break;
    }
    if (courseName.isEmpty) return null;

    // Fallback for plain <br/> print tables (e.g. xskb_print.do) without <font title="..."> tags.
    for (final line in plainLines) {
      if (line == courseName ||
          line == teacher ||
          line == weekText ||
          line == sectionFontText ||
          line == classroom ||
          line == groupName ||
          ScheduleXlsParser.isPureHoursLine(line)) {
        continue;
      }
      if (weekText.isEmpty &&
          (ScheduleXlsParser.looksLikeWeekLine(line) ||
              extractExplicitSectionRange(line) != null)) {
        weekText = line;
        continue;
      }
      if (classroom.isEmpty && looksLikeClassroomLine(line)) {
        classroom = line;
        continue;
      }
      if (teacher.isEmpty) {
        teacher = line;
        continue;
      }
      if (classroom.isEmpty) {
        classroom = line;
      }
    }

    // Parse explicit section range or per-session class hours across candidates.
    var startSection = defaultStart;
    var endSection = defaultEnd;
    var hasExplicitSections = false;

    final sectionCandidates = <String>[
      if (weekText.isNotEmpty) weekText,
      if (sectionFontText.isNotEmpty && sectionFontText != weekText) sectionFontText,
      for (final line in plainLines)
        if (line != courseName && line != teacher && line != classroom) line,
    ];
    for (final candidate in sectionCandidates) {
      final explicit = extractExplicitSectionRange(candidate);
      if (explicit != null) {
        startSection = explicit.$1;
        endSection = explicit.$2;
        hasExplicitSections = true;
        break;
      }
    }
    if (!hasExplicitSections) {
      for (final candidate in sectionCandidates) {
        final hours = ScheduleXlsParser.extractLessonHours(candidate);
        if (hours != null) {
          startSection = defaultStart;
          endSection =
              (defaultStart + hours - 1).clamp(defaultStart, defaultEnd);
          hasExplicitSections = true;
          break;
        }
      }
    }

    final cleanWeekInput = weekText.isNotEmpty
        ? ScheduleXlsParser.stripLessonHours(weekText)
        : '1-16(周)';
    final weekSpec = WeekSpec.parse(
      cleanWeekInput.isNotEmpty ? cleanWeekInput : '1-16(周)',
    );
    final code = codeByName[courseName] ?? '';
    final credits = creditByName[courseName];
    final category = catalog?.resolveCategory(courseCode: code);

    return (
      course: CourseBlockData(
        id: 'jwc_${seq}_${courseName.hashCode}',
        name: courseName,
        courseCode: code,
        teacher: teacher,
        classroom: classroom,
        weekday: weekday,
        startSection: startSection,
        endSection: endSection,
        weekSpec: weekSpec,
        credits: credits,
        category: category,
        groupName: (groupName != null && groupName.isNotEmpty) ? groupName : null,
      ),
      hasExplicitSections: hasExplicitSections,
    );
  }

  /// Fetches the student's execution plan (`pyfa_query`) from JWC and extracts credit targets.
  Future<CurriculumTargetConfig?> fetchCurriculumPlanTargets() async {
    final html = await session.getHtml(
      curriculumPlanUri,
      headers: {'Referer': session.resolveTargetUri(xsMainUri).toString()},
    );
    _assertValidJwcPage(html, pageLabel: '培养方案');
    return parseCurriculumPlanHtml(html);
  }

  /// Parses QiangZhi execution plan (`pyfa_query`) HTML credit summary tables.
  static CurriculumTargetConfig? parseCurriculumPlanHtml(String html) {
    final doc = html_parser.parse(html);
    var totalTarget = 0.0;
    var requiredTarget = 0.0;
    var electiveTarget = 0.0;
    final categoryTargets = Map<String, double>.from(
      CurriculumTargetConfig.defaultCategoryTargets,
    );
    var foundAny = false;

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
        categoryTargets['通识素质'] = value;
        foundAny = true;
      } else if (label.contains('体育')) {
        categoryTargets['体育'] = value;
        foundAny = true;
      } else if (label.contains('思政') || label.contains('思想政治')) {
        categoryTargets['思政'] = value;
        foundAny = true;
      } else if (label.contains('外语') || label.contains('英语')) {
        categoryTargets['外语'] = value;
        foundAny = true;
      } else if (label.contains('实验') || label.contains('实践')) {
        categoryTargets['实验实践'] = value;
        foundAny = true;
      } else if (label.contains('数学') ||
          label.contains('数理') ||
          label.contains('自然科学')) {
        categoryTargets['数理基础'] = value;
        foundAny = true;
      } else if (label.contains('专业')) {
        categoryTargets['专业课'] = value;
        foundAny = true;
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
    final xsHeaders = {'Referer': session.resolveTargetUri(xsMainUri).toString()};

    var resolvedSemester = (semester ?? '').trim();
    if (resolvedSemester.isEmpty) {
      final formHtml = await session.getHtml(formUri, headers: xsHeaders);
      _assertValidJwcPage(formHtml, pageLabel: mode.label);
      final formDoc = html_parser.parse(formHtml);
      resolvedSemester = _extractSelectedSemester(formDoc);
      if (resolvedSemester.isEmpty) {
        final opt = formDoc.querySelector('select[name="xnxqh"] option[selected]') ??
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
    _assertValidJwcPage(html, pageLabel: mode.label);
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
    dom.Element? table = doc.querySelector('#kbtable');
    if (table == null) {
      for (final candidate in doc.querySelectorAll('table')) {
        if (candidate.querySelectorAll('tr').length >= 2 &&
            (candidate.text.contains('星期') ||
                candidate.text.contains('第一大节') ||
                candidate.text.contains('教师') ||
                candidate.text.contains('课程'))) {
          table = candidate;
          break;
        }
      }
    }
    if (table == null) return const [];

    final rows = table.querySelectorAll('tr');
    if (rows.length < 2) return const [];

    final headerRows = <dom.Element>[];
    final dataRows = <dom.Element>[];
    for (final row in rows) {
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
    if (headerRows.isEmpty || dataRows.isEmpty) return const [];

    final topExpanded = _expandRowHeaders(headerRows.first);
    final bottomExpanded = headerRows.length > 1
        ? _expandSecondHeaderRow(headerRows.first, headerRows.last)
        : const <String>[];
    final colMap = <int, ({int weekday, int slotIndex})>{};
    final totalCols = bottomExpanded.length > topExpanded.length
        ? bottomExpanded.length
        : topExpanded.length;

    for (var c = 1; c < totalCols; c++) {
      final topLabel = c < topExpanded.length ? topExpanded[c] : '';
      final bottomLabel = c < bottomExpanded.length ? bottomExpanded[c] : '';
      final day = _parseWeekdayLabel(topLabel) ??
          _parseWeekdayLabel('$topLabel $bottomLabel') ??
          (((c - 1) ~/ 5) + 1).clamp(1, 7);
      final slotIdx = _mapPeriodToBigSlotIndex(
        bottomLabel.isNotEmpty ? bottomLabel : topLabel,
        fallbackPos: (c - 1) % 5,
      );
      colMap[c] = (weekday: day, slotIndex: slotIdx);
    }

    final results = <CourseBlockData>[];
    var seq = 0;

    for (final row in dataRows) {
      final domCells = row.querySelectorAll('th, td');
      final cells = <String>[];
      for (final cell in domCells) {
        final htmlWithNewlines = cell.innerHtml
            .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
            .replaceAll(RegExp(r'</(p|div|li)>', caseSensitive: false), '\n')
            .replaceAll(RegExp(r'<[^>]+>'), ' ')
            .replaceAll('&nbsp;', ' ')
            .replaceAll('\u00A0', ' ');
        final span = int.tryParse(cell.attributes['colspan'] ?? '1') ?? 1;
        for (var i = 0; i < span.clamp(1, 16); i++) {
          cells.add(htmlWithNewlines);
        }
      }
      if (cells.length < 2) continue;
      final rowSubject = _cleanCellText(cells.first);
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
        final def = ClassroomStatus.bigSectionDefs[
            mapped.slotIndex.clamp(0, ClassroomStatus.bigSectionDefs.length - 1)];

        final lines = rawText
            .split(RegExp(r'\n+'))
            .map((e) => _cleanCellText(e))
            .where((e) => e.isNotEmpty)
            .toList();
        if (lines.isEmpty) continue;

        final joinedText = lines.join('\n');
        final weekMatch = RegExp(
          r'([0-9,\-~到至单双]+(?:\([单双]?周?\)|周[（(]?[单双]?[)）]?))',
        ).firstMatch(joinedText);
        final weekSpec = weekMatch != null
            ? WeekSpec.parse(weekMatch.group(1)!)
            : WeekSpec.fromWeeks(List.generate(16, (i) => i + 1));

        var courseName = mode == PublicScheduleQueryMode.course
            ? rowSubject
            : lines.first;
        if (mode == PublicScheduleQueryMode.teacher &&
            weekMatch != null &&
            lines.length == 1 &&
            weekMatch.start > 0) {
          courseName = joinedText.substring(0, weekMatch.start).trim();
        }
        var teacher = mode == PublicScheduleQueryMode.teacher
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
        courseName = courseName
            .replaceAll(RegExp(r'\[[^\]]*\]'), '')
            .trim();
        if (courseName.isEmpty) courseName = fallbackKeyword;

        seq++;
        results.add(
          CourseBlockData(
            id: 'pub_${seq}_${courseName.hashCode}',
            name: courseName,
            teacher: teacher,
            classroom: classroom,
            weekday: mapped.weekday,
            startSection: def.start,
            endSection: def.end,
            weekSpec: weekSpec,
            isCustom: true,
            note: '全校课表查询添加',
          ),
        );
      }
    }
    return results;
  }
}

class _DataListSlot {
  const _DataListSlot({
    required this.weekday,
    required this.startSection,
    required this.endSection,
    this.teacher = '',
  });

  final int weekday;
  final int startSection;
  final int endSection;
  final String teacher;
}
