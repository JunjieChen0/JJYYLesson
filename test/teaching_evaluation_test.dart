import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/l10n/l10n.dart';
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/models/teaching_evaluation.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/teaching_evaluation_service.dart';
import 'package:njust_schedule/views/scores_page.dart';
import 'package:njust_schedule/views/teaching_evaluation_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Course {
  _Course(this.code, this.name, this.teacher);

  final String code;
  final String name;
  final String teacher;
  bool saved = false;
  bool submitted = false;
  Map<String, String> answers = const {};
}

/// In-memory JWC with the same markup as the real evaluation pages.
class _FakeJwcServer {
  final courses = [
    _Course('001', '测试课程甲', '教师甲'),
    _Course('002', '测试课程乙', '教师乙'),
    _Course('003', '测试课程丙', '教师丙'),
  ];

  /// Raw bodies of every POST to `xspj_save.do`.
  final posts = <String>[];

  /// Category ids whose list was requested, in order.
  final listRequests = <String>[];
  bool secondCategory = false;
  int pageCount = 1;

  /// Saves beyond this many are answered but not stored.
  int acceptedSaves = 1000;

  /// Edit pages do not mark saved answers.
  bool hideAnswers = false;
  int _listsInFlight = 0;
  int maxListsInFlight = 0;
  bool dropResponse = false;
  bool ignoreSave = false;
  bool listDown = false;
  bool expired = false;

  /// Reads answered with the error page of the school before JWC works again.
  int errorPages = 0;
  bool errorAfterSave = false;
  bool redirectSave = false;
  bool shareRow = false;
  String? brokenEdit;
  String dropField = '';
  String extraControl = '';
  String saveAlert = '';

  static const _questions = ['1', '2', '3'];
  static const _scores = [10.0, 8.0, 6.0];

  http.Response _html(String body) => http.Response.bytes(
        utf8.encode('<html><body>$body</body></html>'),
        200,
        headers: {'content-type': 'text/html;charset=UTF-8'},
      );

  Future<http.Response> handle(http.Request req) async {
    if (expired) return _html('<form id="pwdFromId"></form>');
    final path = req.url.path;
    if (path.endsWith('errorTips500.html')) {
      return http.Response.bytes(
        utf8.encode(_schoolErrorPage),
        200,
        headers: {'content-type': 'text/html'},
      );
    }
    if (errorPages > 0) {
      errorPages--;
      return _toErrorPage();
    }
    if (path.endsWith('xspj_find.do')) return _html(_find());
    if (path.endsWith('xspj_list.do')) {
      if (listDown) throw http.ClientException('offline');
      final category = req.url.queryParameters['pj01id']!;
      listRequests.add(category);
      _listsInFlight++;
      if (_listsInFlight > maxListsInFlight) maxListsInFlight = _listsInFlight;
      // The first category answers last, so order cannot depend on timing.
      await Future<void>.delayed(
        Duration(milliseconds: category == 'C1' ? 20 : 5),
      );
      _listsInFlight--;
      return _html(_list().replaceAll('pj01id=C1', 'pj01id=$category'));
    }
    if (path.endsWith('xspj_edit.do')) {
      final id = req.url.queryParameters['jx0404id']!;
      if (id == brokenEdit) throw http.ClientException('offline');
      return _html(_edit(id));
    }
    if (path.endsWith('xspj_save.do')) return _save(req.body);
    return http.Response('unexpected ${req.url}', 404);
  }

  /// JWC hides its server errors behind this page, which answers with 200.
  static http.Response _toErrorPage() => http.Response('', 302, headers: {
        'location': 'https://error.njust.edu.cn/errorpage/errorTips500.html',
      });

  static const _schoolErrorPage = '<html><head><meta charset="UTF-8">'
      '<title>出错啦</title></head><body><div class="error-page">'
      '<img id="errorImg" alt="500"></div></body></html>';

  String _find() => '''
<table><tr><th>序号</th><th>学年学期</th><th>评价分类</th><th>评价批次</th>
<th>开始时间</th><th>结束时间</th><th>是否已完成</th><th>操作</th></tr>
<tr><td>1</td><td>2026-2027-1</td><td>学生评教</td><td>期末评教</td>
<td>2026-12-21</td><td>2027-02-26</td><td><font color="red">否</font></td>
<td>[<a href="/njlgdx/xspj/xspj_list.do?pj0502id=B1&amp;xnxq01id=2026-2027-1&amp;pj01id=C1" title="点击进入评价">理论课评教</a>]
${secondCategory ? '[<a href="/njlgdx/xspj/xspj_list.do?pj0502id=B1&amp;xnxq01id=2026-2027-1&amp;pj01id=C2">理论课评课</a>]' : ''}</td>
</tr></table>''';

  String _list() {
    final rows = [
      for (final (i, c) in courses.indexed)
        '<tr><td>${i + 1}</td><td>${c.code}</td><td>${c.name}</td>'
            '<td>${c.teacher}</td><td>${c.saved ? 28 : 0}</td>'
            '<td>${c.saved ? '是' : '否'}</td>'
            '<td>${c.submitted ? '是' : '否'}</td><td>[<a href="'
            "javascript:openWindow('/njlgdx/xspj/xspj_edit.do?xnxq01id=2026-2027-1"
            '&amp;pj01id=C1&amp;pj0502id=B1&amp;jx02id=X${c.code}'
            '&amp;jx0404id=T${c.code}&amp;xsflid=&amp;zpf=0&amp;jg0101id=J${c.code}'
            '${c.submitted ? '&amp;type=view' : ''}'
            "',1000,700)\">${c.submitted ? '查看' : '评价'}</a>]"
            "${shareRow ? '[<a href="/njlgdx/xspj/xspj_edit.do?pj01id=C1&amp;jx0404id=other">评价</a>]' : ''}</td></tr>",
    ].join();
    return '<table id="dataList"><tr><th>序号</th><th>课程编号</th>'
        '<th>课程名称</th><th>授课教师</th><th>总评分</th><th>已评</th>'
        '<th>是否提交</th><th>操作</th></tr>$rows</table>共$pageCount页 ${courses.length}条';
  }

  String _edit(String classId) {
    final course = courses.firstWhere((c) => 'T${c.code}' == classId);
    final rows = [
      for (final q in _questions)
        '<tr><td>题目$q<input type="hidden" name="pj06xh" value="$q"></td><td>${[
          for (final (i, label) in ['很符合', '较符合', '一般'].indexed)
            '<input type="radio" name="pj0601id_$q" value="Q$q$i" '
                '${!hideAnswers && course.answers['pj0601id_$q'] == 'Q$q$i' ? 'checked' : ''}> $label'
                '<input type="hidden" name="pj0601fz_${q}_Q$q$i" value="${_scores[i]}">',
        ].join()}</td></tr>',
    ].join();
    return '''
<form id="Form1" method="post" action="/njlgdx/xspj/xspj_save.do">
<input type="hidden" name="issubmit" id="issubmit" value="0">
<input type="hidden" name="pj09id" value="P${course.code}">
<input type="hidden" name="pj01id" value="C1">
<input type="hidden" name="jx0404id" value="$classId">
<input type="hidden" name="jg0101id" value="J${course.code}">
${dropField == 'jx02id' ? '' : '<input type="hidden" name="jx02id" value="X${course.code}">'}
<input type="hidden" name="pj0502id" value="B1">
<input type="hidden" name="xsflid" value="">
<input type="hidden" name="xnxq01id" value="2026-2027-1">
<input type="hidden" name="pj02id" value="D1">
<table id="table1"><tr><th>评价指标（权重）</th><th>评价选项</th></tr>$rows</table>
$extraControl
<input type="button" value="保  存"></form>
<script>function saveData(){ alert("评价的每项指标都必须选择!"); }</script>''';
  }

  http.Response _save(String body) {
    posts.add(body);
    if (redirectSave) {
      return http.Response('', 307, headers: {'location': 'xspj_save.do'});
    }
    final fields = Uri.splitQueryString(body);
    if (!ignoreSave && posts.length <= acceptedSaves) {
      final course =
          courses.firstWhere((c) => 'T${c.code}' == fields['jx0404id']);
      course
        ..saved = true
        ..submitted = fields['issubmit'] == '1'
        ..answers = {
          for (final e in fields.entries)
            if (e.key.startsWith('pj0601id_')) e.key: e.value,
        };
    }
    if (dropResponse) throw http.ClientException('offline');
    if (errorAfterSave) return _toErrorPage();
    return _html(saveAlert.isEmpty ? '' : "<script>alert('$saveAlert');</script>");
  }
}

EvaluationForm _answer(EvaluationForm form) =>
    form.fillAll(0).select(form.questions.last.id, 1);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Real glyph widths: the default test font draws every glyph 1em wide.
  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root == null) return;
    final loader = FontLoader('Roboto');
    for (final name in ['Regular', 'Medium', 'Bold']) {
      final file =
          File('$root/bin/cache/artifacts/material_fonts/Roboto-$name.ttf');
      if (file.existsSync()) {
        loader.addFont(
          Future.value(ByteData.sublistView(file.readAsBytesSync())),
        );
      }
    }
    await loader.load();
  });

  late _FakeJwcServer server;
  late NjustSession session;
  late TeachingEvaluationService service;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.junjie.jjyylesson/system_integration'),
      (call) async => null,
    );
    server = _FakeJwcServer();
    session = NjustSession(client: MockClient(server.handle));
    service = TeachingEvaluationService(session);
  });

  Future<(EvaluationTask, EvaluationForm)> open([int index = 0]) async {
    final task = (await service.fetchOverview()).tasks[index];
    return (task, await service.fetchForm(task));
  }

  group('parsing', () {
    test('lists every course with its status', () async {
      server.courses[1].saved = true;
      server.courses[2]
        ..saved = true
        ..submitted = true;

      final overview = await service.fetchOverview();

      expect(overview.startDate, '2026-12-21');
      expect(overview.endDate, '2027-02-26');
      expect(overview.incomplete, isFalse);
      expect(overview.tasks.map((t) => t.courseName),
          ['测试课程甲', '测试课程乙', '测试课程丙']);
      expect(overview.tasks.map((t) => t.status), [
        EvaluationStatus.pending,
        EvaluationStatus.saved,
        EvaluationStatus.submitted,
      ]);
      expect(overview.tasks.first.categoryName, '理论课评教');
      expect(overview.tasks.first.teacher, '教师甲');
    });

    test('loads categories at the same time and keeps their order', () async {
      server.secondCategory = true;
      final overview = await service.fetchOverview();

      expect(server.maxListsInFlight, 2);
      expect(overview.tasks.map((t) => t.categoryName), [
        ...List.filled(3, '理论课评教'),
        ...List.filled(3, '理论课评课'),
      ]);
    });

    test('refreshes only the lists that changed', () async {
      server.secondCategory = true;
      final overview = await service.fetchOverview();
      server.listRequests.clear();
      server.courses.first.submitted = true;
      final fresh =
          await service.refreshLists(overview, [overview.tasks.first]);

      expect(server.listRequests, ['C1']);
      expect(fresh.tasks.map((t) => t.id), overview.tasks.map((t) => t.id));
      expect(fresh.tasks[0].status, EvaluationStatus.submitted);
      expect(fresh.tasks[3].status, EvaluationStatus.pending);
      expect(fresh.startDate, '2026-12-21');
      expect(fresh.incomplete, isFalse);

      server.pageCount = 2;
      final longer =
          await service.refreshLists(overview, [overview.tasks.first]);
      expect(longer.incomplete, isTrue);
    });

    test('reads questions, options and scores', () async {
      final (_, form) = await open();

      expect(form.questions.map((q) => q.title), ['题目1', '题目2', '题目3']);
      expect(form.questions.first.options.map((o) => o.label),
          ['很符合', '较符合', '一般']);
      expect(form.questions.first.options.map((o) => o.score), [10, 8, 6]);
      expect(form.questions.first.selected, isNull);
      expect(_answer(form).totalScore, 28);
    });

    test('expired session surfaces as IdsLoginException', () async {
      server.expired = true;
      await expectLater(
        service.fetchOverview(),
        throwsA(isA<IdsLoginException>()),
      );
    });

    test('the error page of the school is not a missing list', () async {
      server.errorPages = 1;
      await expectLater(
        service.fetchOverview(),
        throwsA(isA<JwcServerErrorException>()),
      );
    });

    for (final control in [
      '<textarea name="py"></textarea>',
      '<input type="text" name="yzm">',
      '<select name="x"><option>1</option></select>',
      '<input type="checkbox" name="c">',
      '<input type="radio" name="other" value="1">',
    ]) {
      test('refuses a form with an unknown control: $control', () async {
        server.extraControl = control;
        await expectLater(open(), throwsA(isA<FormatException>()));
      });
    }
  });

  test('refuses a form that does not identify its course', () async {
    server.dropField = 'jx02id';
    await expectLater(open(), throwsA(isA<FormatException>()));
  });

  test('sheets sharing a row get their own status', () async {
    server
      ..shareRow = true
      ..courses.first.submitted = true;
    final tasks = (await service.fetchOverview()).tasks;

    expect(tasks[0].status, EvaluationStatus.submitted);
    expect(tasks[1].status, EvaluationStatus.pending);
    expect(tasks[1].sharesRow, isTrue);
  });

  group('rules', () {
    test('requires every answer and rejects one identical column', () async {
      final (_, form) = await open();

      expect(form.problem, EvaluationProblem.unanswered);
      expect(form.fillAll(0).problem, EvaluationProblem.sameColumn);
      expect(_answer(form).problem, isNull);
    });

    test('never posts an invalid form', () async {
      final (task, form) = await open();
      await expectLater(
        service.send(task, form.fillAll(0), submit: true),
        throwsStateError,
      );
      expect(server.posts, isEmpty);
    });
  });

  group('sending', () {
    test('posts exactly what the browser form would', () async {
      final (task, form) = await open();
      final result = await service.send(task, _answer(form), submit: false);

      expect(result.state, EvaluationSendState.confirmed);
      expect(
        server.posts.single,
        'issubmit=0&pj09id=P001&pj01id=C1&jx0404id=T001&jg0101id=J001'
        '&jx02id=X001&pj0502id=B1&xsflid=&xnxq01id=2026-2027-1&pj02id=D1'
        '&pj06xh=1&pj0601id_1=Q10&pj0601fz_1_Q10=10.0&pj0601fz_1_Q11=8.0&pj0601fz_1_Q12=6.0'
        '&pj06xh=2&pj0601id_2=Q20&pj0601fz_2_Q20=10.0&pj0601fz_2_Q21=8.0&pj0601fz_2_Q22=6.0'
        '&pj06xh=3&pj0601fz_3_Q30=10.0&pj0601id_3=Q31&pj0601fz_3_Q31=8.0&pj0601fz_3_Q32=6.0',
      );
      expect(server.courses.first.submitted, isFalse);
    });

    test('submitting is confirmed by the course list', () async {
      final (task, form) = await open();
      final result = await service.send(task, _answer(form), submit: true);

      expect(result.state, EvaluationSendState.confirmed);
      expect(server.posts.single, startsWith('issubmit=1&'));
    });

    test('reports the reason when JWC refuses', () async {
      server
        ..ignoreSave = true
        ..saveAlert = '评教时间已过';
      final (task, form) = await open();
      final result = await service.send(task, _answer(form), submit: true);

      expect(result.state, EvaluationSendState.rejected);
      expect(result.message, '评教时间已过');
    });

    test('a lost response is resolved from the list, never re-posted',
        () async {
      final (task, form) = await open();
      server.dropResponse = true;
      final result = await service.send(task, _answer(form), submit: true);

      expect(result.state, EvaluationSendState.confirmed);
      expect(server.posts, hasLength(1));
    });

    test('a server error after saving never re-sends the form', () async {
      server.errorAfterSave = true;
      final (task, form) = await open();
      final result = await service.send(task, _answer(form), submit: true);

      expect(server.posts, hasLength(1));
      expect(result.state, EvaluationSendState.confirmed);
    });

    test('a 307 redirect never re-sends the form', () async {
      final (task, form) = await open();
      server.redirectSave = true;
      final result = await service.send(task, _answer(form), submit: true);

      expect(server.posts, hasLength(1));
      expect(result.state, EvaluationSendState.uncertain);
    });

    test('is uncertain when neither the response nor the list is available',
        () async {
      final (task, form) = await open();
      server
        ..dropResponse = true
        ..listDown = true;
      final result = await service.send(task, _answer(form), submit: true);

      expect(result.state, EvaluationSendState.uncertain);
      expect(server.posts, hasLength(1));
    });

    test('is uncertain when overwriting a draft did not stick', () async {
      server.courses.first
        ..saved = true
        ..answers = {'pj0601id_1': 'Q12', 'pj0601id_2': 'Q10', 'pj0601id_3': 'Q10'};
      final (task, form) = await open();
      server.ignoreSave = true;
      final result = await service.send(task, _answer(form), submit: false);

      expect(result.state, EvaluationSendState.uncertain);
    });
  });

  group('batch', () {
    void saveDraft(_Course c) => c
      ..saved = true
      ..answers = {'pj0601id_1': 'Q10', 'pj0601id_2': 'Q20', 'pj0601id_3': 'Q31'};

    test('submits saved drafts one by one', () async {
      server.courses.take(2).forEach(saveDraft);
      final drafts = (await service.fetchOverview()).drafts;
      final results = await service.submitDrafts(drafts);

      expect(results.map((r) => r.state),
          everyElement(EvaluationSendState.confirmed));
      expect(server.courses.map((c) => c.submitted), [true, true, false]);
    });

    test('stops at the first result that is not confirmed', () async {
      server.courses.forEach(saveDraft);
      final drafts = (await service.fetchOverview()).drafts;
      server.ignoreSave = true;
      final results = await service.submitDrafts(drafts);

      expect(results, hasLength(1));
      expect(server.posts, hasLength(1));
    });

    test('keeps earlier results when a later draft cannot be read', () async {
      server.courses.forEach(saveDraft);
      final drafts = (await service.fetchOverview()).drafts;
      server.brokenEdit = 'T002';
      final results = await service.submitDrafts(drafts);

      expect(results.map((r) => r.state), [
        EvaluationSendState.confirmed,
        EvaluationSendState.rejected,
      ]);
      expect(server.posts, hasLength(1));
    });

    test('does not submit a draft whose answers are incomplete', () async {
      server.courses.first.saved = true;
      final drafts = (await service.fetchOverview()).drafts;
      final results = await service.submitDrafts(drafts);

      expect(results.single.state, EvaluationSendState.rejected);
      expect(server.posts, isEmpty);
    });
  });

  group('filling everything', () {
    test('saves drafts with the second option first, then all first options',
        () async {
      final result = await service.saveDefaultDrafts(await service.fetchOverview());

      expect(result.state, EvaluationSendState.confirmed);
      expect(server.posts, hasLength(3));
      expect(server.posts, everyElement(startsWith('issubmit=0&')));
      for (final c in server.courses) {
        expect(c.submitted, isFalse);
        expect(c.answers, {
          'pj0601id_1': 'Q11',
          'pj0601id_2': 'Q20',
          'pj0601id_3': 'Q30',
        });
      }
    });

    test('never overwrites answers saved in the meantime', () async {
      final overview = await service.fetchOverview();
      const mine = {'pj0601id_1': 'Q12', 'pj0601id_2': 'Q22', 'pj0601id_3': 'Q31'};
      server.courses.first
        ..saved = true
        ..answers = mine;
      await service.saveDefaultDrafts(overview);

      expect(server.courses.first.answers, mine);
      expect(server.posts, hasLength(2));
    });

    test('never overwrites a draft whose answers JWC does not show', () async {
      final overview = await service.fetchOverview();
      const mine = {'pj0601id_1': 'Q12', 'pj0601id_2': 'Q22', 'pj0601id_3': 'Q31'};
      server
        ..hideAnswers = true
        ..courses.first.saved = true
        ..courses.first.answers = mine;
      await service.saveDefaultDrafts(overview);

      expect(server.courses.first.answers, mine);
    });

    test('stops after one draft when its answers do not come back', () async {
      server.hideAnswers = true;
      final result =
          await service.saveDefaultDrafts(await service.fetchOverview());

      expect(result.isLocal, isTrue);
      expect(result.message, contains('没有带回'));
      expect(server.posts, hasLength(1));
    });

    test('sends nothing when the list cannot be refreshed', () async {
      final overview = await service.fetchOverview();
      server.listDown = true;
      final result = await service.saveDefaultDrafts(overview);

      expect(result.isLocal, isTrue);
      expect(server.posts, isEmpty);
    });

    test('stops after the first sheet when JWC does not store it', () async {
      server
        ..ignoreSave = true
        ..saveAlert = '评教时间已过';
      final result = await service.saveDefaultDrafts(await service.fetchOverview());

      expect(result.message, '评教时间已过');
      expect(server.posts, hasLength(1));
    });

    test('stops when a sheet cannot be read', () async {
      final overview = await service.fetchOverview();
      server.brokenEdit = 'T002';
      final result = await service.saveDefaultDrafts(overview);

      expect(result.state, EvaluationSendState.rejected);
      expect(server.posts, hasLength(1));
    });

    test('stops when a later save gets no answer', () async {
      final overview = await service.fetchOverview();
      final result = await service.saveDefaultDrafts(
        overview,
        onProgress: (index, _) => server.dropResponse = index == 1,
      );

      expect(result.state, EvaluationSendState.uncertain);
      expect(server.posts, hasLength(2));
    });
  });

  group('pages', () {
    Future<AppController> pump(WidgetTester tester, Widget home) async {
      await tester.binding.setSurfaceSize(const Size(390, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final controller =
          await AppController.create(loadAssets: false, session: session);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        AppScope(controller: controller, child: MaterialApp(home: home)),
      );
      await tester.pumpAndSettle();
      return controller;
    }

    testWidgets('fill, adjust and submit one course', (tester) async {
      server.secondCategory = true;
      await pump(tester, const TeachingEvaluationPage());
      server.listRequests.clear();
      await tester.tap(find.text('测试课程甲').first);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('eval_fill_0')));
      await tester.pumpAndSettle();
      expect(server.posts, isEmpty);
      final submit = find.byKey(const ValueKey('eval_submit_btn'));
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);

      await tester.tap(find.byKey(const ValueKey('eval_option_3_1')));
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(server.posts, isEmpty, reason: 'must ask before submitting');

      await tester.tap(find.byKey(const ValueKey('eval_confirm_btn')));
      await tester.pumpAndSettle();
      expect(server.posts, hasLength(1));
      expect(server.courses.first.submitted, isTrue);
      expect(find.text('已提交 1/6'), findsOneWidget);
      // One read to confirm the submission, one to update the list.
      expect(server.listRequests, ['C1', 'C1']);
    });

    group('fill everything', () {
      Future<void> fillAll(WidgetTester tester) async {
        await pump(tester, const TeachingEvaluationPage());
        await tester.tap(find.byKey(const ValueKey('eval_fill_all_btn')));
        await tester.pumpAndSettle();
        expect(server.posts, isEmpty, reason: 'must ask before saving');
        await tester
            .tap(find.byKey(const ValueKey('eval_fill_all_confirm_btn')));
        await tester.pumpAndSettle();
      }

      testWidgets('saves drafts and offers submitting them', (tester) async {
        await fillAll(tester);
        expect(server.posts, hasLength(3));
        expect(server.courses.any((c) => c.submitted), isFalse);
        expect(find.textContaining('已保存 3 份草稿'), findsOneWidget);
        expect(find.byKey(const ValueKey('eval_fill_all_btn')), findsNothing);
        expect(find.byKey(const ValueKey('eval_batch_btn')), findsOneWidget);
      });

      testWidgets('reports what JWC really stored', (tester) async {
        server
          ..acceptedSaves = 1
          ..saveAlert = '评教时间已过';
        await fillAll(tester);
        expect(
          find.text('已保存 1/3 份草稿：教务未接受：评教时间已过'),
          findsOneWidget,
        );
      });

      testWidgets('claims no count when a shared row hides the truth',
          (tester) async {
        server
          ..shareRow = true
          ..brokenEdit = 'other';
        await fillAll(tester);
        expect(server.posts, hasLength(1));
        expect(find.textContaining('份草稿'), findsNothing);
        expect(find.text('有一份评价表读取失败，已停止'), findsOneWidget);
      });
    });

    testWidgets('default fill of one sheet can be sent right away',
        (tester) async {
      await pump(tester, const TeachingEvaluationPage());
      await tester.tap(find.text('测试课程甲'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('eval_fill_default')));
      await tester.pumpAndSettle();
      expect(server.posts, isEmpty);
      await tester.tap(find.byKey(const ValueKey('eval_save_btn')));
      await tester.pumpAndSettle();
      expect(server.courses.first.answers['pj0601id_1'], 'Q11');
      expect(server.courses.first.answers['pj0601id_2'], 'Q20');
    });

    group('batch submission', () {
      Future<void> submitAll(WidgetTester tester) async {
        for (final c in server.courses) {
          c
            ..saved = true
            ..answers = {
              'pj0601id_1': 'Q10',
              'pj0601id_2': 'Q20',
              'pj0601id_3': 'Q31',
            };
        }
        await pump(tester, const TeachingEvaluationPage());
        await tester.tap(find.byKey(const ValueKey('eval_batch_btn')));
        await tester.pumpAndSettle();
        expect(server.posts, isEmpty, reason: 'must ask before submitting');
        await tester.tap(find.byKey(const ValueKey('eval_batch_confirm_btn')));
        await tester.pumpAndSettle();
      }

      testWidgets('submits every draft after one confirmation', (tester) async {
        await submitAll(tester);
        expect(server.posts, hasLength(3));
        expect(find.text('已提交 3/3'), findsOneWidget);
        expect(find.text('已提交 3 份评价'), findsOneWidget);
      });

      testWidgets('says how many went through before it stopped',
          (tester) async {
        server.brokenEdit = 'T002';
        await submitAll(tester);
        expect(server.posts, hasLength(1));
        expect(find.textContaining('已提交 1 份，停在「测试课程乙」'), findsOneWidget);
        expect(find.text('已提交 1/3'), findsOneWidget);
      });
    });

    testWidgets('recovers by itself from a passing server error',
        (tester) async {
      server.errorPages = 1;
      await pump(tester, const TeachingEvaluationPage());
      expect(find.text('测试课程甲'), findsOneWidget);
      expect(find.textContaining('加载失败'), findsNothing);
    });

    testWidgets('a lasting server error is named as such', (tester) async {
      server.errorPages = 1000;
      await pump(tester, const TeachingEvaluationPage());
      expect(find.text('加载失败：教务系统暂时出错，请稍后重试'), findsOneWidget);

      server.errorPages = 0;
      await tester.tap(find.text('重试'));
      await tester.pumpAndSettle();
      expect(find.text('测试课程甲'), findsOneWidget);
    });

    testWidgets('an expired session offers signing in', (tester) async {
      server.expired = true;
      await pump(tester, const TeachingEvaluationPage());
      expect(find.text('去登录'), findsOneWidget);
    });

    testWidgets('an uncertain submit keeps the answers and is checked first',
        (tester) async {
      await pump(tester, const TeachingEvaluationPage());
      await tester.tap(find.text('测试课程甲'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('eval_fill_0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('eval_option_3_1')));
      await tester.pumpAndSettle();
      server
        ..dropResponse = true
        ..listDown = true;
      final submit = find.byKey(const ValueKey('eval_submit_btn'));
      await tester.tap(submit);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('eval_confirm_btn')));
      await tester.pumpAndSettle();
      expect(submit, findsOneWidget);

      server.listDown = false;
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(server.posts, hasLength(1));
      expect(find.text('已提交 1/3'), findsOneWidget);
    });

    for (final locale in const [Locale('zh', 'CN'), Locale('en', 'US')]) {
      testWidgets('semester header fits 360dp with huge fonts ($locale)',
          (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 4000));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final controller =
            await AppController.create(loadAssets: false, session: session);
        addTearDown(controller.dispose);
        await controller.scoresViewModel.setScores([
          for (var i = 0; i < 12; i++)
            ScoreEntry(
              id: '$i',
              semester: '2026-2027-1',
              courseCode: '$i',
              courseName: 'C$i',
              scoreText: i == 0 ? '请评教' : '92',
              credit: 1,
            ),
        ]);
        final overflows = <String>[];
        final previous = FlutterError.onError;
        FlutterError.onError = (d) => overflows.add(d.toString());
        await tester.pumpWidget(
          AppScope(
            controller: controller,
            child: MaterialApp(
              theme: ThemeData(fontFamily: 'Roboto'),
              locale: locale,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
              home: const ScoresPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        FlutterError.onError = previous;
        final button =
            find.byKey(const ValueKey('scores_evaluate_2026-2027-1'));
        final row = find.ancestor(of: button, matching: find.byType(Row)).first;
        expect(button, findsOneWidget);
        expect(
          tester.renderObject(row).toStringShort(),
          isNot(contains('OVERFLOWING')),
          reason: overflows.join('\n'),
        );
      });
    }

    testWidgets('leaving with unsaved answers asks first', (tester) async {
      await pump(tester, const TeachingEvaluationPage());
      await tester.tap(find.text('测试课程甲'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('eval_fill_0')));
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('放弃未保存的修改？'), findsOneWidget);
      expect(server.posts, isEmpty);
    });

    testWidgets('tapping a locked grade opens the evaluations of that course',
        (tester) async {
      final controller = await pump(tester, const ScoresPage());
      await controller.scoresViewModel.setScores(const [
        ScoreEntry(
          id: 's1',
          semester: '2026-2027-1',
          courseCode: '002',
          courseName: '测试课程乙',
          scoreText: '请评教',
          credit: 1,
        ),
      ]);
      controller.scoresViewModel.toggleSemesterCollapsed('2026-2027-1');
      await tester.pumpAndSettle();
      await tester.tap(find.text('请评教'));
      await tester.pumpAndSettle();

      expect(find.byType(TeachingEvaluationPage), findsOneWidget);
      expect(find.text('教师乙'), findsOneWidget);
      expect(find.text('教师甲'), findsNothing);
    });

    testWidgets('semester headers show the credits', (tester) async {
      final controller = await pump(tester, const ScoresPage());
      await tester.binding.setSurfaceSize(const Size(375, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await controller.scoresViewModel.setScores([
        for (final (semester, text) in [
          ('2026-2027-1', '请评教'),
          ('2026-2027-1', '92'),
          ('2025-2026-2', '92'),
        ])
          ScoreEntry(
            id: '$semester$text',
            semester: semester,
            courseCode: '$semester$text',
            courseName: '课程',
            scoreText: text,
            credit: 12.5,
          ),
      ]);
      await tester.pumpAndSettle();
      final headers = find.textContaining(RegExp(r'^GPA .*学分$'));
      expect(headers, findsNWidgets(2));
      for (final header in tester.renderObjectList<RenderParagraph>(headers)) {
        expect(header.didExceedMaxLines, isFalse);
      }
    });

    testWidgets('semester header links to evaluation only while one is due',
        (tester) async {
      final controller = await pump(tester, const ScoresPage());
      ScoreEntry score(String id, String semester, String text) => ScoreEntry(
            id: id,
            semester: semester,
            courseCode: id,
            courseName: '课程$id',
            scoreText: text,
            credit: 1,
          );
      await controller.scoresViewModel.setScores([
        score('1', '2026-2027-1', '请评教'),
        score('2', '2025-2026-2', '92'),
      ]);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('scores_evaluate_2025-2026-2')),
        findsNothing,
      );
      await tester
          .tap(find.byKey(const ValueKey('scores_evaluate_2026-2027-1')));
      await tester.pumpAndSettle();
      expect(find.text('教师甲'), findsOneWidget);
      expect(find.text('教师丙'), findsOneWidget);
    });

    testWidgets('demo mode never touches the network', (tester) async {
      final controller = await pump(tester, const SizedBox());
      await controller.loginViewModel.enterDemoMode();
      server.expired = true;
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(home: TeachingEvaluationPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('已提交 0/'), findsOneWidget);
    });
  });
}
