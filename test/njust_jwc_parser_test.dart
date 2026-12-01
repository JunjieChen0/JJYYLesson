import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:njust_schedule/services/njust_jwc_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/session_cookie_jar.dart';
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

  group('IDS CAS form, cookies, and session flow', () {
    String buildIdsHtml({
      String execution = 'e1s1',
      bool hideCaptcha = true,
      String errorTip = '',
    }) {
      final captchaClass = hideCaptcha ? 'captcha item hide' : 'captcha item';
      return '''
      <html>
        <head><script>var needCaptcha = "${hideCaptcha ? '' : 'true'}";</script></head>
        <body>
          <form method="post" id="qrLoginForm" action="/authserver/login">
            <input type="hidden" name="cllt" value="qrLogin" />
            <input type="hidden" name="dllt" value="generalLogin" />
            <input type="hidden" name="execution" value="qr_exec_ignored" />
            <input type="hidden" name="_eventId" value="submit" />
          </form>
          <form class="loginFromClass" method="post" id="pwdFromId" action="/authserver/login">
            <span id="showErrorTip" class="form-error">$errorTip</span>
            <input type="text" id="username" name="username" />
            <input type="password" id="password" name="passwordText" />
            <input type="hidden" id="saltPassword" name="password" />
            <div class="$captchaClass" id="captchaDiv">
              <input type="text" id="captcha" name="captcha" />
              <img id="captchaImg" src="/authserver/getCaptcha.htl" />
            </div>
            <input type="hidden" name="_eventId" value="submit" />
            <input type="hidden" name="cllt" value="userNameLogin" />
            <input type="hidden" name="dllt" value="generalLogin" />
            <input type="hidden" name="lt" value="" />
            <input type="hidden" id="pwdEncryptSalt" value="AbCdEfGhIjKlMnOp" />
            <input type="hidden" name="execution" value="$execution" />
          </form>
        </body>
      </html>
      ''';
    }

    test('parseIdsForm picks #pwdFromId over #qrLoginForm and preserves ?service', () {
      final pageUri = Uri.parse(
        'https://ids.njust.edu.cn/authserver/login?service=https%3A%2F%2Fbkjw.njust.edu.cn%2Fnjlgdx%2Findexsso.jsp',
      );

      final hiddenForm = NjustSession.parseIdsForm(
        buildIdsHtml(hideCaptcha: true),
        pageUri,
      );
      expect(hiddenForm.actionUri, pageUri);
      expect(hiddenForm.hiddenFields['cllt'], 'userNameLogin');
      expect(hiddenForm.hiddenFields['dllt'], 'generalLogin');
      expect(hiddenForm.hiddenFields['execution'], 'e1s1');
      expect(hiddenForm.salt, 'AbCdEfGhIjKlMnOp');
      expect(hiddenForm.captchaVisible, isFalse);
      expect(hiddenForm.captchaFieldName, 'captcha');

      final visibleForm = NjustSession.parseIdsForm(
        buildIdsHtml(hideCaptcha: false),
        pageUri,
      );
      expect(visibleForm.captchaVisible, isTrue);
    });

    test('SessionCookieJar parses comma-joined Set-Cookie headers for /authserver', () {
      final jar = SessionCookieJar();
      jar.saveFromResponse(
        Uri.parse('https://ids.njust.edu.cn/authserver/login'),
        const {
          'set-cookie':
              'route=abc123; Path=/authserver, JSESSIONID=xyz789; Path=/authserver; HttpOnly',
        },
      );

      final authHeader = jar.cookieHeaderFor(
        Uri.parse('https://ids.njust.edu.cn/authserver/getCaptcha.htl'),
      );
      expect(authHeader, contains('route=abc123'));
      expect(authHeader, contains('JSESSIONID=xyz789'));

      final outsideHeader = jar.cookieHeaderFor(
        Uri.parse('https://ids.njust.edu.cn/other'),
      );
      expect(outsideHeader, isEmpty);
    });

    test('NjustSession reuses pending execution & submits captcha without re-GETting login', () async {
      final requests = <String>[];
      var getLoginCount = 0;
      Map<String, String>? secondPostFields;

      final mockClient = MockClient((req) async {
        requests.add('${req.method} ${req.url.path}');

        if (req.method == 'GET' && req.url.path == '/authserver/login') {
          getLoginCount++;
          return http.Response(
            buildIdsHtml(execution: 'e1s1', hideCaptcha: true),
            200,
            headers: {
              'content-type': 'text/html; charset=utf-8',
              'set-cookie':
                  'route=r1; Path=/authserver, JSESSIONID=s1; Path=/authserver; HttpOnly',
            },
          );
        }

        if (req.method == 'GET' &&
            req.url.path == '/authserver/checkNeedCaptcha.htl') {
          return http.Response('{"isNeed":false}', 200);
        }

        if (req.method == 'GET' && req.url.path == '/authserver/getCaptcha.htl') {
          expect(req.headers['cookie'], contains('JSESSIONID=s1'));
          return http.Response.bytes([137, 80, 78, 71], 200);
        }

        if (req.method == 'POST' && req.url.path == '/authserver/login') {
          final fields = Uri.splitQueryString(req.body);
          expect(req.headers['cookie'], contains('JSESSIONID=s1'));
          expect(req.url.queryParameters['service'], isNotNull);
          expect(fields['cllt'], 'userNameLogin');
          expect(fields['dllt'], 'generalLogin');

          if (fields['execution'] == 'e1s1') {
            return http.Response(
              buildIdsHtml(
                execution: 'e1s2',
                hideCaptcha: false,
                errorTip: '验证码错误',
              ),
              200,
              headers: {'content-type': 'text/html; charset=utf-8'},
            );
          }

          secondPostFields = fields;
          return http.Response(
            '<table id="kbtable"></table>',
            200,
            headers: {'content-type': 'text/html; charset=utf-8'},
          );
        }

        return http.Response('Not Found', 404);
      });

      final session = NjustSession(client: mockClient);

      await expectLater(
        () => session.login(username: '123456', password: 'secret'),
        throwsA(
          isA<IdsLoginException>()
              .having((e) => e.needsCaptcha, 'needsCaptcha', isTrue)
              .having((e) => e.message, 'message', '验证码错误'),
        ),
      );

      final captchaImg = await session.fetchCaptcha();
      expect(captchaImg, isNotNull);

      await session.login(
        username: '123456',
        password: 'secret',
        captcha: 'abcd',
      );

      expect(getLoginCount, 1);
      expect(secondPostFields, isNotNull);
      expect(secondPostFields!['execution'], 'e1s2');
      expect(secondPostFields!['captcha'], 'abcd');
      expect(secondPostFields!.containsKey('captchaResponse'), isFalse);
      expect(session.currentStudentId, '123456');
    });
  });
}
