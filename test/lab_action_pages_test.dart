import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/models/lab_action_models.dart';
import 'package:njust_schedule/models/lab_models.dart';
import 'package:njust_schedule/services/lab_action_pages.dart';
import 'package:njust_schedule/services/lab_client.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/school_site_client.dart';
import 'package:njust_schedule/utils/html_text.dart';

import 'school_site_fake_server.dart';
import 'school_site_pages_html.dart';

final _page = Uri.parse('https://syjx.njust.edu.cn/student/sybg.aspx?id=1');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('reports', () {
    test('a preparation has its requirement and files', () {
      final report = LabActionPages.parseReport(labPreviewHtml, _page);
      expect(htmlToText(report.requirement), '先看 示例指南');
      expect(
        report.teacherFiles.map((file) => file.name),
        ['示例指南(第一版).pdf', '示例代码.zip'],
      );
      expect(report.teacherFiles.map((file) => file.isPdf), [true, false]);
      expect(report.teacherFiles.first.uri.path, startsWith('/upfiles/sybgs/'));
      expect(report.reports, isEmpty);
      expect(report.score, isEmpty);
      expect(report.isEmpty, isFalse);
    });

    test('a report has what was handed in and its state', () {
      final report = LabActionPages.parseReport(labReportHtml(), _page);
      expect(report.requirement, '<p>写清步骤</p>');
      expect(report.body, '第一行<br>第二行');
      expect(report.reports.single.name, '示例实验报告.pdf');
      expect(report.otherFiles.single.name, '数据.xlsx');
      expect(report.state, '待评阅');
    });

    test('a score shows only once the school shows it', () {
      expect(LabActionPages.parseReport(labReportHtml(), _page).score, '');
      final graded =
          LabActionPages.parseReport(labReportHtml(isGraded: true), _page);
      expect((graded.score, graded.totalScore), ('91', '88'));
    });

    test('formulas and code are not taken for formatting', () {
      String requirement(String text) => htmlToText(
            LabActionPages.parseReport(
              '<textarea id="txtYq">$text</textarea>',
              _page,
            ).requirement,
          );
      expect(
        requirement('当 x&lt;y 时记录\n#include &lt;stdio.h&gt;\n后文 a&amp;b'),
        '当 x<y 时记录\n#include <stdio.h>\n后文 a&b',
      );
      for (final text in [
        '当a<b时，令c=1\n当a>b时，令c=2',
        'if (a<b && b>c)',
        'if (x<i+1 && j>0)',
        '当0<u时，输出I>0',
        '条件：0<u\nI = U/R > 0',
        '条件：0<u\n> 提示：记录电压',
        '条件：0<u I\n= U/R > 0',
      ]) {
        expect(requirement(text.replaceAll('<', '&lt;')), text);
      }
      expect(requirement('&lt;p&gt;x &amp;lt; y&lt;/p&gt;'), 'x < y');
      expect(
        requirement(
          '甲&lt;br /&gt;&lt;span style="color:red; font-size:9pt"&gt;'
          '乙&lt;/span&gt;',
        ),
        '甲\n乙',
      );
      expect(
        requirement('&lt;img src="/upfiles/1.png" _src="/upfiles/1.png" /&gt;'),
        isEmpty,
      );
    });

    test('files in the requirement come from the teacher', () {
      final report = LabActionPages.parseReport(
        '<table><tr><td>预习要求</td><td><span id="lblxm">'
        '<a href="../upfiles/示例.pdf">见附件</a>'
        '<a href="../upfiles/">目录</a></span></td></tr></table>',
        _page,
      );
      expect(report.teacherFiles.single.name, '示例.pdf');
      expect(report.reports, isEmpty);
    });

    test('a file name in the old Chinese encoding is read', () {
      final report = LabActionPages.parseReport(
        '<table><tr><td id="lblxm">'
        '<a href="../upfiles/%CA%B5%D1%E9.pdf">附件</a></td></tr></table>',
        Uri.parse('https://syjx.njust.edu.cn/student/lbyx.aspx'),
      );
      final file = report.teacherFiles.single;
      expect(file.name, '实验.pdf');
      expect(file.uri.path, '/upfiles/%CA%B5%D1%E9.pdf');
    });

    test('nothing at all means not arranged yet', () {
      expect(LabActionPages.parseReport(' \n', _page).isEmpty, isTrue);
    });

    test('another page is an error', () {
      for (final parse in [
        LabActionPages.parseReport,
        LabActionPages.parseMessages,
        LabActionPages.parseRating,
      ]) {
        expect(
          () => parse('<html><p>维护中</p></html>', _page),
          throwsA(isA<SchoolSiteException>()),
        );
      }
    });
  });

  test('messages are read by their headings', () {
    final messages = LabActionPages.parseMessages(labMessagesHtml(), _page);
    expect(messages.items.single, [
      (label: '主题', value: '示例消息'),
      (label: '发件人', value: '王老师'),
      (label: '时间', value: '2026-12-28'),
    ]);
    final none =
        LabActionPages.parseMessages(labMessagesHtml(isEmpty: true), _page);
    expect(none.items, isEmpty);
  });

  test('a rating form is read with what is chosen', () {
    final rating = LabActionPages.parseRating(labRatingHtml(), _page);
    expect(rating.items.map((item) => item.label), ['总体评价', '讲解清晰']);
    expect(rating.items.first.values, ['v1', 'v2', 'v3', 'v4', 'v5']);
    expect(rating.items.first.stars, 0);
    expect(rating.groupSize, '1');
    expect(rating.bookOptions.map((option) => option.label), ['有', '无']);
    expect(rating.book, isNull);
    expect(rating.texts.single.label, '对实验项目的评价');
    expect(rating.canSubmit, isTrue);
    final done = LabActionPages.parseRating(
      labRatingHtml(chosen: 4, isOpen: false),
      _page,
    );
    expect(done.items.first.stars, 4);
    expect(done.canSubmit, isFalse);
  });

  test('a rating without stars is a changed page', () {
    expect(
      () => LabActionPages.parseRating(
        labRatingHtml().replaceAll('☆', '分'),
        _page,
      ),
      throwsA(isA<SchoolSiteException>()),
    );
  });

  test('only known buttons have a page in the app', () {
    LabActionKind? kindOf(Map<String, String> fields) =>
        LabAction(label: '', fields: fields).kind;
    expect(
      kindOf({'__EVENTTARGET': r'gvUser$ctl02$lbbg'}),
      LabActionKind.report,
    );
    expect(kindOf({r'gvUser$ctl02$btnpj': '实验评价'}), LabActionKind.rating);
    expect(kindOf({r'gvUser$ctl02$btnxk': '进入选课'}), isNull);
  });

  group('submitting a rating', () {
    const path = '/student/btnpj.aspx';
    late FakeSchoolSites server;
    late LabClient client;
    late LabRating rating;

    setUp(() async {
      server = FakeSchoolSites();
      server.pages['/student/xkkebiao.aspx'] =
          (r) => labTasksHtml(r.method == 'POST' ? r.bodyFields : {});
      server.pages[path] = (_) => labRatingHtml();
      final session = NjustSession(client: server.client);
      client = LabClient(session);
      final table = await client.loadTasks();
      rating = await client.loadRating(table, table.rows.first.actions.last);
    });

    Map<String, String> choices() => {
          for (final item in rating.items) item.field: 'v5',
          'tbrs': '2',
          'rbl1': '1',
          'tbpjtext': '很好',
        };

    /// Answers the form with [answer] and shows [after] from then on.
    void respond(String answer, String after) => server.pages[path] =
        (r) => r.method == 'POST' ? answer : after;

    Matcher failsWith(String message) => throwsA(
          isA<SchoolSiteException>()
              .having((e) => e.message, 'message', contains(message)),
        );

    test('sends the whole form once', () async {
      // The page itself also has a message box in its scripts.
      respond("${labRatingHtml()}<script>alert('提交成功！')</script>", '');
      await client.submitRating(rating, choices());
      final sent =
          server.requestsTo(path).where((r) => r.method == 'POST').single;
      expect(sent.bodyFields, {
        '__VIEWSTATE': 'rate',
        r'Repeater1$ctl01$hid': '7',
        ...choices(),
        'btnSubmit': '提 交',
      });
    });

    test('counts when the page has kept everything', () async {
      respond('', labRatingHtml(chosen: 5, size: '2', book: '1', text: '很好'));
      await client.submitRating(rating, choices());
    });

    test('plain words of success count', () async {
      for (final message in ['提交成功！', '保存成功', '您的评价已提交成功。']) {
        respond("<script>alert('$message');</script>", '');
        await client.submitRating(rating, choices());
      }
    });

    test('success counts on a page that hides the filled in form', () async {
      respond(
        "<script>function check() { alert('请选择总体评价'); }</script>"
        "<form id='form1'></form><script>alert('提交成功！');</script>",
        '',
      );
      await client.submitRating(rating, choices());
    });

    test('what the page had before proves nothing', () async {
      final kept = labRatingHtml(chosen: 5, size: '2', book: '1', text: '很好');
      rating = LabActionPages.parseRating(kept, rating.uri);
      respond('', kept);
      await expectLater(
        client.submitRating(rating, choices()),
        failsWith('没能确认'),
      );
    });

    test('the same stars alone do not prove it', () async {
      respond('', labRatingHtml(chosen: 5, size: '2', book: '1', text: '旧的'));
      await expectLater(
        client.submitRating(rating, choices()),
        failsWith('没能确认'),
      );
    });

    test('a refusal is passed on whatever the page shows', () async {
      final kept = labRatingHtml(chosen: 5, size: '2', book: '1', text: '很好');
      for (final message in [
        '评价时间已过',
        '提交不成功',
        '未能提交成功',
        '保存失败',
        '无法提交成功',
        '不能在截止时间后提交成功',
        '您已评价成功，请勿重复提交',
        '请先提交实验报告才能评价成功',
      ]) {
        respond('<script>alert("$message");</script>', kept);
        await expectLater(
          client.submitRating(rating, choices()),
          failsWith(message),
        );
      }
    });

    test('one refusal among several messages counts', () async {
      respond("<script>alert('保存失败');alert('操作成功');</script>", '');
      await expectLater(
        client.submitRating(rating, choices()),
        failsWith('保存失败'),
      );
    });

    test('a refusal in the words of the page itself is noticed', () async {
      final kept = labRatingHtml(chosen: 5, size: '2', book: '1', text: '很好');
      const refusal = "<script>alert('请选择总体评价');</script>";
      // With the page around it, and without.
      for (final answer in ['$kept$refusal', refusal]) {
        respond(answer, kept);
        await expectLater(
          client.submitRating(rating, choices()),
          failsWith('请选择总体评价'),
        );
      }
    });

    test('messages of another page do not count', () async {
      const other = "<script>function f() { alert('退选成功'); }</script>";
      server.pages['/student/other.aspx'] = (_) => other;
      server.redirects[path] = '/student/other.aspx';
      await expectLater(
        client.submitRating(rating, choices()),
        failsWith('没能确认'),
      );
      server.pages[path] =
          (_) => labRatingHtml(chosen: 5, size: '2', book: '1', text: '很好');
      await client.submitRating(rating, choices());
    });

    test('the same page in other letters is still the same page', () async {
      const other = '/Student/BtnPj.aspx';
      server.pages[other] = (_) => "<script>alert('评价时间已过');</script>";
      server.redirects[path] = other;
      await expectLater(
        client.submitRating(rating, choices()),
        failsWith('评价时间已过'),
      );
    });

    test('without any sign it is not called done', () async {
      respond('', '');
      await expectLater(
        client.submitRating(rating, choices()),
        failsWith('没能确认'),
      );
    });
  });
}
