import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:njust_schedule/models/public_course_query.dart';
import 'package:njust_schedule/services/njust_public_query_service.dart';
import 'package:njust_schedule/services/njust_session.dart';

// Fixtures mirror real JWC responses captured on 2026-12-11 (structure kept,
// names replaced): `kbxx_teacher`, `kbxx_teacher_ifr`, `kbxx_kc_ifr`.

const _teacherFormHtml = '''
<form action="/njlgdx/kbcx/kbxx_teacher_ifr" name="Form1" id="Form1" method="post">
学年学期：<select name="xnxqh" id="xnxqh">
<option value="2026-2027-1" selected="selected">2026-2027-1</option>
<option value="2025-2026-2">2025-2026-2</option>
</select>
教师:<select id="jg0101id" name="jg0101id">
<option value="">-请选择-</option>
<option value="wj001">Anthony Test</option>
<option value="AAAA0000000000000000000000000001">张三</option>
<option value="AAAA0000000000000000000000000002">张三丰</option>
<option value="AAAA0000000000000000000000000003">李四</option>
</select>
</form>
''';

String _dataListHtml({required List<String> rows, int pages = 1}) => '''
<form name="Form1" id="Form1" method="post">
<table id="dataList" class="Nsb_r_list Nsb_table">
<tbody><tr>
<th>序号</th><th>上课班级</th><th>排课人数</th><th>开课编号</th><th>开课课程</th>
<th>授课教师</th><th>教师所在院系</th><th>开课时间</th><th>上课地点</th>
<th>上课周次</th><th>单双周</th><th>分组名</th>
</tr>
${rows.join('\n')}
</tbody></table>
<div class="Nsb_r_list_fy3"> <span> 共$pages页&nbsp;${rows.length}条</span></div>
</form>
''';

String _row(
  String course,
  String teacher,
  String time,
  String room,
  String weeks, [
  String parity = '全周',
]) =>
    '<tr><td>1</td><td>\nJY9231265701\n</td><td>60</td><td>651223F1-0</td>'
    '<td>$course</td><td>$teacher</td><td>0VfOo4Byom</td><td>$time</td>'
    '<td>$room</td><td>$weeks</td><td>$parity</td><td></td></tr>';

String get _periodHeaderRow {
  const slots = ['010203', '0405', '0607', '080910', '111213', '14'];
  final day = slots.map((s) => '<td>$s</td>').join();
  return '<tr><td>课程\\节次</td>${List.filled(7, day).join()}</tr>';
}

/// One `#kbtable` data row: [filled] maps 0-based data column → cell HTML.
String _matrixRow(String course, Map<int, String> filled) {
  final cells = List.generate(42, (i) => '<td>${filled[i] ?? '&nbsp;'}</td>');
  return '<tr><td>\n<nobr>$course</nobr>\n</td>${cells.join()}</tr>';
}

String _block(String classes, String teacher, String weeks, String room) =>
    '<div id="" class="kbcontent1">$classes<br>$teacher\n($weeks)<br>\n$room\n</div>';

String get _courseMatrixHtml => '''
<table id="kbtable" border="1" class="Nsb_r_list Nsb_table"><tbody>
<tr><th>&nbsp;</th>
<th colspan="6">星期一</th><th colspan="6">星期二</th><th colspan="6">星期三</th>
<th colspan="6">星期四</th><th colspan="6">星期五</th><th colspan="6">星期六</th>
<th colspan="6">星期日</th></tr>
$_periodHeaderRow
${_matrixRow('操作系统', {
      // Monday 0607: two class sections in one cell.
      2: '<nobr>${_block('JY01', '张三', '4-6,8-12周', '致远A204')}'
          '${_block('JY02', '李四', '4-6,8-12周', '致远A308')}</nobr>',
      // Thursday 14 (noon).
      23: '<nobr>${_block('2023-辅修1班', '张三', '4-5,7-15周', 'IV-B209')}</nobr>',
    })}
${_matrixRow('UNIX 操作系统基础', {
      // Wednesday 010203.
      12: '<nobr>${_block('9241062301,9241062302', '王五', '11-12,14-15周', 'Ⅳ-B414')}</nobr>',
    })}
</tbody></table>
''';

http.Response _html(String body) => http.Response.bytes(
      utf8.encode(body),
      200,
      headers: {'content-type': 'text/html; charset=utf-8'},
    );

void main() {
  group('teacher directory', () {
    test('parses jg0101id options and the preselected term', () {
      final dir =
          NjustPublicQueryService.parseTeacherDirectoryHtml(_teacherFormHtml);

      expect(dir.semester, '2026-2027-1');
      expect(dir.teachers.map((t) => t.name),
          ['Anthony Test', '张三', '张三丰', '李四']);
      expect(dir.teachers[1].id, 'AAAA0000000000000000000000000001');
    });

    test('matches exact names first, then fragments, ignoring case', () {
      final teachers = NjustPublicQueryService.parseTeacherDirectoryHtml(
        _teacherFormHtml,
      ).teachers;

      expect(
        NjustPublicQueryService.matchTeachers(teachers, '张三')
            .map((t) => t.name),
        ['张三', '张三丰'],
      );
      expect(
        NjustPublicQueryService.matchTeachers(teachers, 'anthony')
            .map((t) => t.id),
        ['wj001'],
      );
      expect(NjustPublicQueryService.matchTeachers(teachers, '赵六'), isEmpty);
      expect(NjustPublicQueryService.matchTeachers(teachers, '  '), isEmpty);
    });
  });

  group('teacher arrangement list (#dataList)', () {
    test('decodes the 开课时间 weekday + section code', () {
      expect(NjustPublicQueryService.parseArrangementTime('1010203'),
          (weekday: 1, start: 1, end: 3));
      expect(NjustPublicQueryService.parseArrangementTime('2111213'),
          (weekday: 2, start: 11, end: 13));
      expect(NjustPublicQueryService.parseArrangementTime('414'),
          (weekday: 4, start: 14, end: 14));
      expect(NjustPublicQueryService.parseArrangementTime(''), isNull);
      expect(NjustPublicQueryService.parseArrangementTime('10102'),
          (weekday: 1, start: 1, end: 2));
      expect(NjustPublicQueryService.parseArrangementTime('101020'), isNull);
      expect(NjustPublicQueryService.parseArrangementTime('9010203'), isNull);
    });

    test('parses rows, weeks, odd/even parity and the page count', () {
      final parsed = NjustPublicQueryService.parseTeacherDataListHtml(
        _dataListHtml(pages: 3, rows: [
          _row('企业创新实践（Ⅰ）', '张三', '1010203', '', '1-2'),
          _row('数据结构', '张三', '3060708', 'Ⅳ-A101', '1-15', '单周'),
          _row('网课', '张三', '', '', '1-16'),
        ]),
      );

      expect(parsed.totalPages, 3);
      expect(parsed.courses, hasLength(2));
      final first = parsed.courses.first;
      expect(first.name, '企业创新实践（Ⅰ）');
      expect(first.teacher, '张三');
      expect((first.weekday, first.startSection, first.endSection), (1, 1, 3));
      expect(first.weekSpec.weeks, {1, 2});
      final second = parsed.courses[1];
      expect((second.weekday, second.startSection, second.endSection),
          (3, 6, 8));
      expect(second.classroom, 'Ⅳ-A101');
      expect(second.weekSpec.weeks, {1, 3, 5, 7, 9, 11, 13, 15});
    });
  });

  group('course matrix (#kbtable)', () {
    test('maps 6 periods per day and splits every class section', () {
      final courses =
          NjustPublicQueryService.parseCourseMatrixHtml(_courseMatrixHtml);

      expect(courses, hasLength(4));
      final monday = courses.where((c) => c.weekday == 1).toList();
      expect(monday.map((c) => c.teacher), ['张三', '李四']);
      expect(monday.map((c) => c.classroom), ['致远A204', '致远A308']);
      for (final c in monday) {
        expect(c.name, '操作系统');
        expect((c.startSection, c.endSection), (6, 7));
        expect(c.weekSpec.weeks, {4, 5, 6, 8, 9, 10, 11, 12});
      }

      final noon = courses.singleWhere((c) => c.weekday == 4);
      expect((noon.startSection, noon.endSection), (14, 14));
      expect(noon.classroom, 'IV-B209');

      final unix = courses.singleWhere((c) => c.name == 'UNIX 操作系统基础');
      expect((unix.weekday, unix.startSection, unix.endSection), (3, 1, 3));
      expect(unix.teacher, '王五');
      expect(unix.weekSpec.weeks, {11, 12, 14, 15});
    });

    test('handles sections without a teacher or a classroom', () {
      final html = _courseMatrixHtml.replaceFirst(
        _matrixRow('UNIX 操作系统基础', {
          12: '<nobr>${_block('9241062301,9241062302', '王五', '11-12,14-15周', 'Ⅳ-B414')}</nobr>',
        }),
        _matrixRow('高等数学', {
          // Real shapes: "classes<br> (weeks)<br> " and "classes<br>teacher (weeks)<br> ".
          0: '<div class="kbcontent1">9261022701,9261023801<br> (4-6,8-18周)<br> </div>'
              '<div class="kbcontent1">9231305901<br>赵六 (1-3周)<br> </div>',
        }),
      );

      final maths = NjustPublicQueryService.parseCourseMatrixHtml(html)
          .where((c) => c.name == '高等数学')
          .toList();

      expect(maths, hasLength(2));
      expect(maths[0].teacher, '');
      expect(maths[0].classroom, '');
      expect(maths[0].weekSpec.weeks, contains(18));
      expect(maths[1].teacher, '赵六');
      expect(maths[1].classroom, '');
      expect(maths[1].weekSpec.weeks, {1, 2, 3});
    });

    test('returns nothing for a page without #kbtable', () {
      expect(NjustPublicQueryService.parseCourseMatrixHtml('<html></html>'),
          isEmpty);
    });
  });

  group('requests', () {
    test('teacher query posts jg0101id, follows pages, drops other teachers',
        () async {
      final posts = <Map<String, String>>[];
      final client = MockClient((req) async {
        if (!req.url.path.endsWith('/kbxx_teacher_ifr')) {
          return http.Response('unexpected ${req.url}', 404);
        }
        final fields = Uri.splitQueryString(req.body);
        posts.add(fields);
        final page = fields['pageIndex'];
        return _html(_dataListHtml(pages: 2, rows: [
          if (page == '1') _row('操作系统', '张三', '1010203', 'A1', '1-8'),
          if (page == '2') _row('编译原理', '张三,李四', '2040506', 'A2', '9-16'),
          _row('别人的课', '李四', '5010203', 'B1', '1-16'),
        ]));
      });
      final service = NjustPublicQueryService(NjustSession(client: client));

      final res = await service.queryTeacherSchedule(
        teacher: const TeacherRef(id: 'T1', name: '张三'),
        semester: '2026-2027-1',
      );

      expect(posts, hasLength(2));
      expect(posts.first['jg0101id'], 'T1');
      expect(posts.first['xnxqh'], '2026-2027-1');
      expect(posts.first.containsKey('jsmc'), isFalse);
      expect(posts.map((p) => p['pageIndex']), ['1', '2']);
      expect(res.courses.map((c) => c.name), ['操作系统', '编译原理']);
    });

    test('course query sends the course name as kc', () async {
      Map<String, String>? posted;
      final client = MockClient((req) async {
        if (!req.url.path.endsWith('/kbxx_kc_ifr')) {
          return http.Response('unexpected ${req.url}', 404);
        }
        posted = Uri.splitQueryString(req.body);
        return _html(_courseMatrixHtml);
      });
      final service = NjustPublicQueryService(NjustSession(client: client));

      final res = await service.queryCourseSchedule(
        keyword: ' 操作系统 ',
        semester: '2026-2027-1',
      );

      expect(posted?['kc'], '操作系统');
      expect(posted?.containsKey('kcmc'), isFalse);
      expect(res.mode, PublicScheduleQueryMode.course);
      expect(res.courses, hasLength(4));
    });
  });
}
