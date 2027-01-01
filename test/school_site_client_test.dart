import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:njust_schedule/models/innovation_models.dart';
import 'package:njust_schedule/services/diagnostic_log.dart';
import 'package:njust_schedule/services/innovation_client.dart';
import 'package:njust_schedule/services/lab_client.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/school_site.dart';
import 'package:njust_schedule/services/school_site_client.dart';

import 'school_site_fake_server.dart';
import 'school_site_pages_html.dart';

const _tasks = '/student/xkkebiao.aspx';
const _rooms = '/gzc_index/List_kfyy2.aspx';
const _topics = '/XuanTi/StudentChoose';

void main() {
  late FakeSchoolSites server;
  late NjustSession session;

  setUp(() {
    server = FakeSchoolSites();
    session = NjustSession(client: server.client);
    server.pages.addAll({
      _tasks: (r) => labTasksHtml(r.method == 'POST' ? r.bodyFields : {}),
      '/student/cjlook.aspx': (r) =>
          labGradesHtml(r.method == 'POST' ? r.bodyFields : {}),
      _rooms: (r) =>
          labRoomsHtml(r.method == 'POST' ? r.bodyFields : {}),
      '/System/Home/Index': (_) => innovationHomeHtml,
      for (final MapEntry(:key, :value) in innovationListsHtml.entries)
        key: (_) => value,
      _topics: (r) => innovationTopicsHtml(r.url.queryParameters),
      '/CXCY/NJUST/DownloadData': (_) => innovationMaterialsHtml,
      '/CXCY/NJUST/DownloadData/Detail/d1': (_) => innovationMaterialHtml,
    });
  });

  group('an outage is no expired sign-in', () {
    final isOutage = throwsA(
      isA<SchoolSiteException>()
          .having((e) => e.message, 'message', contains('502')),
    );

    test('when signing in', () async {
      server.isDown = true;
      await expectLater(LabClient(session).loadTasks(), isOutage);
      await expectLater(
        InnovationClient(session).loadTopics(),
        isOutage,
      );
    });

    test('while the site is in use', () async {
      final client = LabClient(session);
      await client.loadTasks();
      server.isDown = true;
      await expectLater(client.loadTasks(), isOutage);
      expect(server.signIns, 1);
    });
  });

  group('lab courses', () {
    late LabClient client;
    setUp(() => client = LabClient(session));

    test('signs in once and reads the schedule', () async {
      final table = await client.loadTasks();
      expect(table.term, 't1');
      expect(table.courses, hasLength(2));
      expect(table.course, 'c1');
      final task = table.rows.first;
      expect(task.name, '示例实验一');
      expect(task.hours, '2');
      expect(task.teacher, '王老师');
      expect(task.time, '2026-12-30 14:00-16:00 第18周星期三7-8节');
      expect(task.place, '机房1001');
      expect(task.state, '已开课');
      expect(task.previewDue, '2026-12-29');
      expect(task.reportDue, '2027-01-06');
      expect(
        task.actions.map((action) => action.label),
        ['预习报告', '交流互动', '实验评价'],
      );
      expect(task.isDone, isFalse);
      expect(table.rows.last.isDone, isTrue);
      expect(table.rows.last.time, isEmpty);

      final request = server.requestsTo(_tasks).single;
      expect(request.url.queryParameters, {'sid': 'S1', 'screen': 'C1'});
      await client.loadGrades();
      expect(server.signIns, 1);
    });

    test('an action presses its button on the page', () async {
      final table = await client.loadTasks();
      final [report, _, rating] = table.rows.first.actions;
      final link = await client.findActionPage(table, report);
      expect(link.path, '/student/lbyx.aspx');
      final linkForm = server.requestsTo(_tasks).last.bodyFields;
      expect(linkForm['__EVENTTARGET'], r'gvUser$ctl02$lbyx');
      expect(linkForm['ddlkc'], 'c1');
      final button = await client.findActionPage(table, rating);
      expect(button.path, '/student/btnpj.aspx');
      final buttonForm = server.requestsTo(_tasks).last.bodyFields;
      expect(buttonForm['__EVENTTARGET'], isEmpty);
      expect(buttonForm[r'gvUser$ctl02$btnpj'], '实验评价');
    });

    test('an action signs in again when the sign-in expired', () async {
      final table = await client.loadTasks();
      server.labOpen = false;
      final page = await client.findActionPage(table, table.rows.first.actions[0]);
      expect(page.path, '/student/lbyx.aspx');
      expect(server.signIns, 2);
    });

    test('an action that leads nowhere is an error', () async {
      final table = await client.loadTasks();
      server.buttonsWork = false;
      await expectLater(
        client.findActionPage(table, table.rows.first.actions[0]),
        throwsA(isA<SchoolSiteException>()),
      );
    });

    test('changing the course sends the page back once', () async {
      final table = await client.loadTasks();
      final other = await client.loadTasks(
        from: table,
        term: table.term,
        course: 'c2',
      );
      expect(other.course, 'c2');
      expect(other.rows.single.name, '乙课实验');
      final sent = server.requestsTo(_tasks).last;
      expect(server.requestsTo(_tasks), hasLength(2));
      expect(sent.bodyFields['__EVENTTARGET'], 'ddlkc');
      expect(sent.bodyFields['__VIEWSTATE'], 'state-t1c1');
    });

    test('a term without courses is empty', () async {
      final table = await client.loadTasks(term: 't0');
      expect(table.term, 't0');
      expect(table.courses, isEmpty);
      expect(table.rows, isEmpty);
    });

    test('a refresh starts over and keeps the choice', () async {
      final table = await client.loadTasks(term: 't1', course: 'c2');
      expect(table.course, 'c2');
      expect(server.requestsTo(_tasks).first.method, 'GET');
    });

    test('grades come with or without the course in front', () async {
      final grades = (await client.loadGrades()).rows;
      expect([for (final grade in grades) grade.name], [
        '[1]示例实验一',
        '[2]示例实验二',
      ]);
      expect(grades.first.score, '92');
      expect(grades.first.hasScore, isTrue);
      expect(grades.last.hasScore, isFalse);
    });

    test('rooms load page by page', () async {
      final first = await client.loadRooms();
      expect(first.items.first.name, '房间1-1');
      expect(first.items.first.isOpen, isTrue);
      expect(first.items.last.isOpen, isFalse);
      expect(first.items.last.state, '已过期');
      final second = await first.next!();
      expect(second.items.first.name, '房间2-1');
      expect(second.next, isNull);
    });

    test('an expired sign-in is renewed', () async {
      await client.loadTasks();
      server.labOpen = false;
      expect((await client.loadTasks()).rows, hasLength(2));
      expect(server.signIns, 2);
    });

    test('a late answer does not end the new sign-in', () async {
      await client.loadTasks();
      server.labOpen = false;
      final renewed = Completer<void>();
      server.hold = (request) async {
        if (request.url.path == _rooms && !renewed.isCompleted) {
          await renewed.future;
        }
      };
      final rooms = client.loadRooms();
      await client.loadTasks();
      expect(server.signIns, 2);
      renewed.complete();
      await rooms;
      expect(server.signIns, 2);
    });

    test('an expired campus session asks for a login', () async {
      server.casSignedIn = false;
      await expectLater(client.loadTasks(), throwsA(isA<IdsLoginException>()));
    });

    test('a changed page is reported', () async {
      server.pages[_tasks] = (_) => '<html><body>新页面</body></html>';
      await expectLater(
        client.loadTasks(),
        throwsA(isA<SchoolSiteException>()),
      );
    });
  });

  group('innovation projects', () {
    late InnovationClient client;
    setUp(() => client = InnovationClient(session));

    int steps() => server
        .requestsTo('/About/UnifiedAuthenticationLogin')
        .where((request) => request.method == 'POST')
        .length;

    test('both steps of the sign-in are taken, encrypted', () async {
      await client.open();
      expect(server.signIns, 1);
      expect(steps(), 1);
      expect(
        server.requests.every((request) => request.url.scheme == 'https'),
        isTrue,
      );
    });

    test('a session that is still open skips the second step', () async {
      await client.open();
      await client.open(renew: true);
      expect(steps(), 1);
    });

    test('a failing second step is repeated once', () async {
      server.failingSteps = 1;
      await client.open();
      expect(steps(), 2);
    });

    test('it is given up after that', () async {
      server.failingSteps = 9;
      await expectLater(client.open(), throwsA(isA<SchoolSiteException>()));
      expect(steps(), 2);
    });

    test('requests at the same time share one sign-in', () async {
      await Future.wait([client.loadOverview(), client.loadTopics()]);
      expect(steps(), 1);
    });

    test('the steps of a project are put together', () async {
      final overview = await client.loadOverview();
      expect(overview.isPartial, isFalse);
      final deadline = overview.deadlines.single;
      expect(deadline.title, '省级选题');
      expect(deadline.batch, '2027年大学生创新创业训练计划');
      expect(deadline.start, '2026-12-01 01:00');
      expect(deadline.end, '2027-01-22 23:55');

      final project = overview.projects.single;
      expect(project.name, '示例项目');
      expect(project.number, 'N001');
      expect(project.level, '国家级');
      expect(project.stages.keys, [
        InnovationStep.proposal,
        InnovationStep.contract,
        InnovationStep.reports,
        InnovationStep.conclusion,
      ]);
      final proposal = project.stages[InnovationStep.proposal]!;
      expect(proposal.state, '学校发布项目');
      expect(proposal.tone, InnovationTone.good);
      expect(proposal.actionUri, isNull);
      expect(proposal.pdfUri!.path, '/Item/Declare/ExportWord');
      expect(
        project.stages[InnovationStep.contract]!.tone,
        InnovationTone.bad,
      );
      final reports = project.stages[InnovationStep.reports]!;
      expect((reports.reportsDone, reports.reportsTotal), (1, 3));
      final conclusion = project.stages[InnovationStep.conclusion]!;
      expect(conclusion.score, '88.5');
      expect(
        '${conclusion.actionUri}',
        'https://bqw.njust.edu.cn:81/JieTi/Declare/AddZongJie?itemId=1',
      );
    });

    test('a step that fails does not hide the others', () async {
      server.pages['/ZhongQi/Declare/Index'] = (_) => '<html></html>';
      final overview = await client.loadOverview();
      expect(overview.isPartial, isTrue);
      expect(overview.projects, hasLength(1));
    });

    test('topics can be narrowed down and go on', () async {
      final (choices, first) = await client.loadTopics(
        name: '系统 甲',
        filters: {InnovationFilter.batch: 'b0', InnovationFilter.level: '省级'},
      );
      expect(choices.count, 2);
      expect(choices.chosen[InnovationFilter.batch], 'b0');
      expect(choices.options[InnovationFilter.college], hasLength(2));
      final topic = first.items.single;
      expect(topic.id, 'id-0');
      expect(topic.name, '选题b0-1');
      expect(topic.subject, '工学 / 计算机类');
      expect(topic.applicant, '李老师');
      expect(topic.state, '未选择');
      expect(topic.chooseUri!.queryParameters, {'xuanTiId': 'g1'});

      final second = await first.next!();
      expect(second.items.single.name, '选题b0-2');
      expect(second.next, isNull);
      expect(server.requestsTo(_topics).last.url.queryParameters, {
        'XuanTiName': '系统 甲',
        'BatchID': 'b0',
        'ApplyItemLevel': '省级',
        'pageIndex': '2',
      });
    });

    test('no matching topics is not an error', () async {
      final (choices, first) = await client.loadTopics(name: '没有');
      expect(choices.count, 0);
      expect(first.items, isEmpty);
      expect(first.next, isNull);
    });

    test('links that are no address are left out', () {
      final page = html_parser.parse('<div class="c-file--shade">'
          '<a class="c-file--action" href="javascript:void(0)">删除</a></div>'
          '<div class="c-file--shade">'
          '<a class="c-file--action" href="mailto:a@b.c">邮件</a></div>'
          '<div class="c-file--shade">'
          '<a class="c-file--action" href="https://example.com/f">外站</a></div>'
          '<div class="c-file--shade">'
          '<a class="c-file--action" href="/f">下载</a></div>');
      expect(
        InnovationClient.parseFiles(page).map((file) => file.uri.path),
        ['/f'],
      );
    });

    test('files are listed and downloaded with the sign-in', () async {
      final material = (await client.loadMaterials()).single;
      expect(material.title, '示例操作指南');
      expect(material.date, '2026-11-17');
      expect(material.files.single.name, '示例指南.pdf');
      server.innovationOpen = false;
      final request = await client.createDownload(material.files.single.uri);
      expect(server.innovationOpen, isTrue);
      expect(request.url.path, '/DownloadData4Index/DownloadFile4Attachment/f1');
      expect(request.headers['Cookie'], contains('ASP.NET_SessionId=bqw1'));
    });

    test('an expired sign-in is renewed', () async {
      await client.loadTopics();
      server.innovationOpen = false;
      final (_, first) = await client.loadTopics();
      expect(first.items, hasLength(1));
      expect(server.signIns, 2);
    });
  });

  test('web pages get the cookies of their own site only', () async {
    final lab = LabClient(session);
    final innovation = InnovationClient(session);
    await lab.open();
    await innovation.open();
    expect(lab.cookies.map((cookie) => cookie.value), ['lab1']);
    expect(innovation.cookies.map((cookie) => cookie.value), ['bqw1']);
  });

  test('the log does not keep what identifies the student', () {
    expect(
      DiagnosticLog.sanitize(
        'GET ${SchoolSite.lab.root}student/xsDefault.aspx?sid=98D6E8&screen=1',
      ),
      isNot(contains('98D6E8')),
    );
  });
}
