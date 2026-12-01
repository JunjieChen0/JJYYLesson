import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/services/njust_jwc_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/webvpn_service.dart';

void main() {
  group('NjustJwcService HTML parsers', () {
    test('parses schedule kbtable + dataList with multi-course cell', () {
      const html = '''
      <html><body>
        <select id="xnxq01id">
          <option value="2025-2026-1">2025-2026-1</option>
          <option value="2025-2026-2" selected="selected">2025-2026-2</option>
        </select>
        <table id="kbtable">
          <tr>
            <th></th><th>星期一</th><th>星期二</th><th>星期三</th>
            <th>星期四</th><th>星期五</th><th>星期六</th><th>星期日</th>
          </tr>
          <tr>
            <th>第一大节</th>
            <td><div class="kbcontent">高等数学（下）<br/><font title="老师">张明</font><br/><font title="周次(节次)">1-16(周)[01-02节]</font><br/><font title="教室">第四教学楼 A201</font><br/>---------------------<br/>线性代数实验<br/><font title="分组名">A组</font><br/><font title="老师">李华</font><br/><font title="周次(节次)">3-9周(单)</font><br/><font title="教室">基础实验楼 301</font></div></td>
            <td><div class="kbcontent">&nbsp;</div></td>
            <td><div class="kbcontent">&nbsp;</div></td>
            <td><div class="kbcontent">&nbsp;</div></td>
            <td><div class="kbcontent">&nbsp;</div></td>
            <td><div class="kbcontent">&nbsp;</div></td>
            <td><div class="kbcontent">&nbsp;</div></td>
          </tr>
        </table>
        <table id="dataList">
          <tr><th>序号</th><th>课程号</th><th>课程名称</th><th>学分</th></tr>
          <tr><td>1</td><td>10020102</td><td>高等数学（下）</td><td>5.0</td></tr>
        </table>
      </body></html>
      ''';

      final res = NjustJwcService.parseScheduleHtml(html);
      expect(res.semester, '2025-2026-2');
      expect(res.availableSemesters, ['2025-2026-1', '2025-2026-2']);
      expect(res.courses, hasLength(2));

      expect(res.courses[0].name, '高等数学（下）');
      expect(res.courses[0].courseCode, '10020102');
      expect(res.courses[0].credits, 5.0);
      expect(res.courses[0].weekday, 1);
      expect(res.courses[0].startSection, 1);
      expect(res.courses[0].endSection, 2);
      expect(res.courses[0].classroom, '第四教学楼 A201');

      expect(res.courses[1].name, '线性代数实验');
      expect(res.courses[1].groupName, 'A组');
      expect(res.courses[1].weekSpec.weeks, {3, 5, 7, 9});
    });

    test('parses scores and exams HTML tables', () {
      const scoreHtml = '''
      <table id="dataList">
        <tr><th>开课学期</th><th>课程编号</th><th>课程名称</th><th>成绩</th><th>学分</th><th>绩点</th><th>课程属性</th></tr>
        <tr><td>2025-2026-1</td><td>10020101</td><td>高等数学（上）</td><td>92</td><td>5</td><td>4.2</td><td>必修</td></tr>
        <tr><td>2025-2026-1</td><td>03050001</td><td>中国近现代史纲要</td><td>良</td><td>3</td><td>3.5</td><td>必修</td></tr>
      </table>
      ''';
      final scores = NjustJwcService.parseScoresHtml(scoreHtml);
      expect(scores, hasLength(2));
      expect(scores[0].courseName, '高等数学（上）');
      expect(scores[0].numericScore, 92);
      expect(scores[1].scoreText, '良');

      const examHtml = '''
      <table id="dataList">
        <tr><th>课程编号</th><th>课程名称</th><th>考试时间</th><th>考场</th><th>座位号</th><th>校区</th></tr>
        <tr><td>10020102</td><td>高等数学（下）</td><td>2026-06-20 09:00-11:00</td><td>第四教学楼 A201</td><td>18</td><td>南京校区</td></tr>
      </table>
      ''';
      final exams = NjustJwcService.parseExamsHtml(examHtml);
      expect(exams, hasLength(1));
      expect(exams[0].startDateTime, DateTime(2026, 6, 20, 9, 0));
      expect(exams[0].endDateTime, DateTime(2026, 6, 20, 11, 0));
      expect(exams[0].seat, '18');
    });
  });

  group('WebVPN & IDS Crypto', () {
    test('WrdVPN AES-128-CFB round-trip matches default IV prefix', () {
      final uri = Uri.parse('https://bkjw.njust.edu.cn/njlgdx/xskb/xskb_list.do?a=1');
      final vpnUri = WebVpnService.toWebVpnUri(uri);
      expect(vpnUri.host, 'webvpn.njust.edu.cn');
      expect(vpnUri.pathSegments.first, 'https');
      final encodedHost = vpnUri.pathSegments[1];
      expect(encodedHost.startsWith('77726476706e69737468656265737421'), isTrue);
      expect(WebVpnService.decryptHost(encodedHost), 'bkjw.njust.edu.cn');
    });

    test('IDS AES-128-CBC password encryption produces valid base64', () {
      final enc = NjustSession.encryptIdsPassword(
        'mySecretPass123',
        'AbCdEfGhIjKlMnOp',
        random: Random(42),
      );
      final bytes = base64Decode(enc);
      expect(bytes.length, greaterThanOrEqualTo(80));
    });
  });
}
