import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:charset/charset.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:njust_schedule/data/schedule_time_format.dart';
import 'package:njust_schedule/models/cet_score_entry.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/repositories/schedule_repository.dart';
import 'package:njust_schedule/services/calendar_export_service.dart';
import 'package:njust_schedule/services/njust_jwc_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/schedule_xls_parser.dart';
import 'package:njust_schedule/services/session_cookie_jar.dart';
import 'package:njust_schedule/services/webvpn_service.dart';
import 'package:njust_schedule/viewmodels/schedule_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

    test('NjustSession discovers CAS service via indexsso, reuses execution, and establishes bkjw session', () async {
      final requests = <String>[];
      var getIndexSsoCount = 0;
      var getLoginCount = 0;
      Map<String, String>? secondPostFields;

      final mockClient = MockClient((req) async {
        requests.add('${req.method} ${req.url.host}${req.url.path}');

        if (req.method == 'GET' &&
            req.url.host == 'bkjw.njust.edu.cn' &&
            req.url.path == '/njlgdx/indexsso.jsp') {
          if (req.url.queryParameters['ticket'] == 'ST-1' &&
              req.url.scheme == 'http') {
            return http.Response(
              '',
              302,
              headers: {
                'location': 'https://bkjw.njust.edu.cn/njlgdx/indexsso.jsp?ticket=ST-1',
              },
            );
          }
          if (req.url.queryParameters['ticket'] == 'ST-1' &&
              req.url.scheme == 'https') {
            return http.Response(
              '',
              302,
              headers: {
                'set-cookie':
                    'MOD_AUTH_CAS=mod1; Path=/; HttpOnly, JSESSIONID=jwc1; Path=/njlgdx',
                'location': 'https://bkjw.njust.edu.cn/njlgdx/framework/xsMain.jsp',
              },
            );
          }
          getIndexSsoCount++;
          return http.Response(
            '',
            302,
            headers: {
              'location':
                  'https://ids.njust.edu.cn:443/authserver/login?service=http%3A%2F%2Fbkjw.njust.edu.cn%2Fnjlgdx%2Findexsso.jsp',
            },
          );
        }

        if (req.method == 'GET' &&
            req.url.host == 'bkjw.njust.edu.cn' &&
            req.url.path == '/njlgdx/framework/xsMain.jsp') {
          expect(req.headers['cookie'], contains('MOD_AUTH_CAS=mod1'));
          expect(req.headers['cookie'], contains('JSESSIONID=jwc1'));
          return http.Response.bytes(
            gbk.encode('<title>学生个人中心</title><div>学生首页</div>'),
            200,
            headers: {'content-type': 'text/html;charset=GBK'},
          );
        }

        if (req.method == 'GET' && req.url.path == '/authserver/login') {
          getLoginCount++;
          expect(
            req.url.queryParameters['service'],
            'http://bkjw.njust.edu.cn/njlgdx/indexsso.jsp',
          );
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
          expect(
            req.url.queryParameters['service'],
            'http://bkjw.njust.edu.cn/njlgdx/indexsso.jsp',
          );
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
            '',
            302,
            headers: {
              'location': 'http://bkjw.njust.edu.cn/njlgdx/indexsso.jsp?ticket=ST-1',
            },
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

      expect(getIndexSsoCount, 1);
      expect(getLoginCount, 1);
      expect(secondPostFields, isNotNull);
      expect(secondPostFields!['execution'], 'e1s2');
      expect(secondPostFields!['captcha'], 'abcd');
      expect(secondPostFields!.containsKey('captchaResponse'), isFalse);
      expect(session.currentStudentId, '123456');
    });

    test('decodeResponseBytes handles GBK, mislabeled UTF-8 BOM, and UTF-8', () {
      const sample = '课程名称：高等数学（下） - 成绩：92';
      final gbkBytes = Uint8List.fromList(gbk.encode(sample));
      expect(
        NjustSession.decodeResponseBytes(
          gbkBytes,
          contentType: 'text/html;charset=GBK',
        ),
        sample,
      );

      final bomUtf8Bytes = Uint8List.fromList([
        0xEF,
        0xBB,
        0xBF,
        ...utf8.encode(sample),
      ]);
      expect(
        NjustSession.decodeResponseBytes(
          bomUtf8Bytes,
          contentType: 'text/html;charset=GBK',
        ),
        sample,
      );

      expect(
        NjustSession.decodeResponseBytes(
          Uint8List.fromList(utf8.encode(sample)),
        ),
        sample,
      );
    });

    test('SessionCookieJar handles Max-Age=0 deletion, domain scoping, and path boundaries', () {
      final jar = SessionCookieJar();
      jar.saveFromResponse(
        Uri.parse('https://bkjw.njust.edu.cn/njlgdx/framework/xsMain.jsp'),
        const {},
        rawSetCookieHeaders: [
          'MOD_AUTH_CAS=valid123; Path=/; HttpOnly',
          'JSESSIONID=jwc999; Path=/njlgdx/',
          'SSO_TAG=tag1; Domain=.njust.edu.cn; Path=/',
        ],
      );

      final jwcUri = Uri.parse('https://bkjw.njust.edu.cn/njlgdx/kscj/cjcx_list');
      expect(
        jar.cookieNamesFor(jwcUri),
        containsAll(['MOD_AUTH_CAS', 'JSESSIONID', 'SSO_TAG']),
      );

      final similarPathUri = Uri.parse('https://bkjw.njust.edu.cn/njlgdx2/other');
      expect(jar.cookieHeaderFor(similarPathUri), isNot(contains('JSESSIONID=jwc999')));

      jar.saveFromResponse(
        Uri.parse('https://bkjw.njust.edu.cn/njlgdx/indexsso.jsp'),
        const {},
        rawSetCookieHeaders: ['MOD_AUTH_CAS=;Max-Age=0; path=/; Httponly'],
      );
      expect(jar.cookieNamesFor(jwcUri), isNot(contains('MOD_AUTH_CAS')));
      expect(jar.cookieNamesFor(jwcUri), contains('JSESSIONID'));
    });

    test('NjustSession submits single-session confirmation and rewrites WebVPN hops', () async {
      final visited = <String>[];
      var confirmedSingleSession = false;

      final mockClient = MockClient((req) async {
        visited.add('${req.method} ${req.url.host}${req.url.path}');

        if (req.method == 'GET' &&
            req.url.host == 'webvpn.njust.edu.cn' &&
            req.url.path == '/login' &&
            req.url.queryParameters['cas_login'] == 'true' &&
            !req.url.queryParameters.containsKey('ticket')) {
          return http.Response(
            '',
            302,
            headers: {
              'set-cookie':
                  'wengine_vpn_ticketwebvpn_njust_edu_cn=vpn1; Path=/; Domain=webvpn.njust.edu.cn; HttpOnly',
              'location':
                  'http://ids.njust.edu.cn/authserver/login?service=https%3A%2F%2Fwebvpn.njust.edu.cn%2Flogin%3Fcas_login%3Dtrue',
            },
          );
        }

        if (req.method == 'GET' &&
            req.url.host == 'ids.njust.edu.cn' &&
            req.url.path == '/authserver/login') {
          expect(req.url.scheme, 'https');
          return http.Response(
            buildIdsHtml(execution: 'e1s1', hideCaptcha: true),
            200,
            headers: {'set-cookie': 'JSESSIONID=ids1; Path=/authserver'},
          );
        }

        if (req.method == 'GET' &&
            req.url.path == '/authserver/checkNeedCaptcha.htl') {
          return http.Response('{"isNeed":false}', 200);
        }

        if (req.method == 'POST' && req.url.path == '/authserver/login') {
          final fields = Uri.splitQueryString(req.body);
          if (fields['execution'] == 'e1s1') {
            return http.Response(
              '''
              <html><body>
                <form method="post" action="/authserver/login">
                  <p>您的账号已在其他地方登录，是否继续登录（单处登录）？</p>
                  <input type="hidden" name="execution" value="e1s2" />
                  <input type="hidden" name="_eventId" value="submit" />
                  <input type="submit" name="continue" value="继续登录" />
                </form>
              </body></html>
              ''',
              200,
              headers: {'content-type': 'text/html; charset=utf-8'},
            );
          }

          confirmedSingleSession = fields['execution'] == 'e1s2';
          return http.Response(
            '',
            302,
            headers: {
              'location': 'https://webvpn.njust.edu.cn/login?ticket=ST-vpn',
            },
          );
        }

        if (req.method == 'GET' &&
            req.url.host == 'webvpn.njust.edu.cn' &&
            req.url.queryParameters['ticket'] == 'ST-vpn') {
          return http.Response('<html><title>WebVPN</title></html>', 200);
        }

        if (req.method == 'GET' &&
            req.url.host == 'webvpn.njust.edu.cn' &&
            req.url.path.endsWith('/njlgdx/indexsso.jsp')) {
          return http.Response(
            '',
            302,
            headers: {
              'location': 'http://bkjw.njust.edu.cn/njlgdx/framework/xsMain.jsp',
            },
          );
        }

        if (req.method == 'GET' &&
            req.url.host == 'webvpn.njust.edu.cn' &&
            req.url.path.endsWith('/njlgdx/framework/xsMain.jsp')) {
          return http.Response.bytes(
            gbk.encode('<title>学生个人中心</title>'),
            200,
            headers: {'content-type': 'text/html;charset=GBK'},
          );
        }

        return http.Response('Not Found', 404);
      });

      final session = NjustSession(client: mockClient)..useWebVpn = true;
      await session.login(username: '123456', password: 'secret');

      expect(confirmedSingleSession, isTrue);
      expect(
        visited,
        anyElement(
          allOf(
            startsWith('GET webvpn.njust.edu.cn/http/'),
            endsWith('/njlgdx/framework/xsMain.jsp'),
          ),
        ),
      );
    });

    test('NjustJwcService decodes GBK schedule & POSTs scores, rejecting Verifyservlet login HTML', () async {
      const scheduleHtml = '''
      <html><head><title>学期理论课表</title></head><body>
        <select name="xnxq01id">
          <option value="2025-2026-2" selected="selected">2025-2026-2</option>
        </select>
        <table id="kbtable">
          <tr><th></th><th>星期一</th><th>星期二</th><th>星期三</th><th>星期四</th><th>星期五</th><th>星期六</th><th>星期日</th></tr>
          <tr>
            <th>第一大节</th>
            <td>
              <div class="kbcontent">&nbsp;</div>
              <div class="kbcontent1">概率论与数理统计<br/><font title="老师">王教授</font><br/><font title="周次(节次)">1-16(周)[01-02节]</font><br/><font title="教室">第四教学楼 B102</font></div>
            </td>
            <td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
        </table>
      </body></html>
      ''';
      const scoresHtml = '''
      <html><head><title>学生个人成绩</title></head><body>
        <table id="dataList">
          <tr><th>序号</th><th>开课学期</th><th>课程编号</th><th>课程名称</th><th>总成绩</th><th>学分</th><th>绩点</th></tr>
          <tr><td>1</td><td>2025-2026-1</td><td>10020301</td><td>概率论与数理统计</td><td>90</td><td>3.0</td><td>4.0</td></tr>
        </table>
      </body></html>
      ''';
      const unauthLoginHtml = '''
      <html><head><title>强智科技教务系统概念版</title></head><body>
        <form action="/njlgdx/xk/Verifyservlet" method="post">
          <input name="USERNAME" />
          <input name="PASSWORD" />
          <input name="RANDOMCODE" />
        </form>
      </body></html>
      ''';

      Map<String, String>? scorePostFields;
      var returnUnauth = false;

      final mockClient = MockClient((req) async {
        if (returnUnauth) {
          return http.Response.bytes(
            gbk.encode(unauthLoginHtml),
            200,
            headers: {'content-type': 'text/html;charset=GBK'},
          );
        }
        if (req.url.path == '/njlgdx/xskb/xskb_list.do') {
          return http.Response.bytes(
            gbk.encode(scheduleHtml),
            200,
            headers: {'content-type': 'text/html;charset=GBK'},
          );
        }
        if (req.method == 'POST' && req.url.path == '/njlgdx/kscj/cjcx_list') {
          scorePostFields = Uri.splitQueryString(req.body);
          return http.Response.bytes(
            gbk.encode(scoresHtml),
            200,
            headers: {'content-type': 'text/html;charset=GBK'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final session = NjustSession(client: mockClient);
      final jwc = NjustJwcService(session);

      final schedule = await jwc.fetchSchedule();
      expect(schedule.semester, '2025-2026-2');
      expect(schedule.courses, hasLength(1));
      expect(schedule.courses.first.name, '概率论与数理统计');
      expect(schedule.courses.first.teacher, '王教授');
      expect(schedule.courses.first.classroom, '第四教学楼 B102');

      final scores = await jwc.fetchScores();
      expect(scorePostFields, {
        'kksj': '',
        'kcxz': '',
        'kcmc': '',
        'xsfs': 'all',
      });
      expect(scores, hasLength(1));
      expect(scores.first.courseName, '概率论与数理统计');
      expect(scores.first.scoreText, '90');

      returnUnauth = true;
      await expectLater(
        () => jwc.fetchScores(),
        throwsA(isA<IdsLoginException>()),
      );
    });

    test('WebVpnService.tryFromWebVpnUri unwraps live proxied ids.njust.edu.cn URL', () {
      final wrapped = Uri.parse(
        'https://webvpn.njust.edu.cn/https-443/77726476706e69737468656265737421f9f352d2293a7d436a468ca88d1b203b/authserver/login?service=http%3A%2F%2Fbkjw.njust.edu.cn%2Fnjlgdx%2Findexsso.jsp',
      );
      final unwrapped = WebVpnService.tryFromWebVpnUri(wrapped);
      expect(
        unwrapped,
        Uri.parse(
          'https://ids.njust.edu.cn/authserver/login?service=http%3A%2F%2Fbkjw.njust.edu.cn%2Fnjlgdx%2Findexsso.jsp',
        ),
      );
      expect(
        WebVpnService.tryFromWebVpnUri(Uri.parse('https://bkjw.njust.edu.cn/')),
        isNull,
      );
    });

    test('isUnauthenticatedBkjwHtml does not flag authenticated QiangZhi pages', () {
      expect(
        NjustSession.isUnauthenticatedBkjwHtml(
          '<html><head><title>强智科技教务系统</title></head><body><div>学生主页</div></body></html>',
        ),
        isFalse,
      );
      expect(
        NjustSession.isUnauthenticatedBkjwHtml(
          '<form action="/njlgdx/xk/Verifyservlet"><input name="USERNAME"><input name="PASSWORD"><input name="RANDOMCODE"></form>',
        ),
        isTrue,
      );
    });

    test('NjustSession unwraps WebVPN proxied ids redirect so CASTGC issues bkjw ticket', () async {
      final visited = <String>[];
      var unwrappedIdsSawCasTgc = false;

      final mockClient = MockClient((req) async {
        visited.add('${req.method} ${req.url.host}${req.url.path}');

        if (req.method == 'GET' &&
            req.url.host == 'webvpn.njust.edu.cn' &&
            req.url.path == '/login' &&
            req.url.queryParameters['cas_login'] == 'true' &&
            !req.url.queryParameters.containsKey('ticket')) {
          return http.Response(
            '',
            302,
            headers: {
              'set-cookie':
                  'wengine_vpn_ticketwebvpn_njust_edu_cn=vpn1; Path=/; Domain=webvpn.njust.edu.cn; HttpOnly',
              'location':
                  'https://ids.njust.edu.cn/authserver/login?service=https%3A%2F%2Fwebvpn.njust.edu.cn%2Flogin%3Fcas_login%3Dtrue',
            },
          );
        }

        if (req.method == 'GET' &&
            req.url.host == 'ids.njust.edu.cn' &&
            req.url.path == '/authserver/login') {
          final service = req.url.queryParameters['service'] ?? '';
          if (service.contains('webvpn.njust.edu.cn')) {
            return http.Response(
              buildIdsHtml(execution: 'e1s1', hideCaptcha: true),
              200,
              headers: {'set-cookie': 'JSESSIONID=ids1; Path=/authserver'},
            );
          }
          if (service == 'http://bkjw.njust.edu.cn/njlgdx/indexsso.jsp') {
            unwrappedIdsSawCasTgc =
                (req.headers['cookie'] ?? '').contains('CASTGC=tgt-valid');
            return http.Response(
              '',
              302,
              headers: {
                'location':
                    'http://bkjw.njust.edu.cn/njlgdx/indexsso.jsp?ticket=ST-jwc',
              },
            );
          }
        }

        if (req.method == 'GET' &&
            req.url.path == '/authserver/checkNeedCaptcha.htl') {
          return http.Response('{"isNeed":false}', 200);
        }

        if (req.method == 'POST' && req.url.path == '/authserver/login') {
          return http.Response(
            '',
            302,
            headers: {
              'set-cookie': 'CASTGC=tgt-valid; Path=/authserver; Secure; HttpOnly',
              'location':
                  'https://webvpn.njust.edu.cn/login?cas_login=true&ticket=ST-vpn',
            },
          );
        }

        if (req.method == 'GET' &&
            req.url.host == 'webvpn.njust.edu.cn' &&
            req.url.queryParameters['ticket'] == 'ST-vpn') {
          return http.Response(
            '',
            302,
            headers: {'location': 'https://webvpn.njust.edu.cn/'},
          );
        }

        if (req.method == 'GET' &&
            req.url.host == 'webvpn.njust.edu.cn' &&
            req.url.path == '/') {
          return http.Response('<html><title>WebVPN</title></html>', 200);
        }

        if (req.method == 'GET' &&
            req.url.host == 'webvpn.njust.edu.cn' &&
            req.url.path.endsWith('/njlgdx/indexsso.jsp')) {
          if (req.url.queryParameters['ticket'] == 'ST-jwc') {
            return http.Response(
              '',
              302,
              headers: {
                'set-cookie':
                    'MOD_AUTH_CAS=mod1; Path=/; HttpOnly, JSESSIONID=jwc1; Path=/njlgdx',
                'location':
                    'http://bkjw.njust.edu.cn/njlgdx/framework/main.jsp',
              },
            );
          }
          // Live behavior: WebVPN proxies ids.njust.edu.cn redirect inside /https-443/<enc>/
          return http.Response(
            '',
            302,
            headers: {
              'location':
                  'https://webvpn.njust.edu.cn/https-443/77726476706e69737468656265737421f9f352d2293a7d436a468ca88d1b203b/authserver/login?service=http%3A%2F%2Fbkjw.njust.edu.cn%2Fnjlgdx%2Findexsso.jsp',
            },
          );
        }

        if (req.method == 'GET' &&
            req.url.host == 'webvpn.njust.edu.cn' &&
            req.url.path.endsWith('/njlgdx/framework/main.jsp')) {
          return http.Response.bytes(
            gbk.encode('<title>强智科技教务系统</title><div>个人主页</div>'),
            200,
            headers: {'content-type': 'text/html;charset=GBK'},
          );
        }

        return http.Response('Not Found ${req.url}', 404);
      });

      final session = NjustSession(client: mockClient)..useWebVpn = true;
      await session.login(username: '123456', password: 'secret');

      expect(unwrappedIdsSawCasTgc, isTrue);
      expect(
        visited,
        isNot(contains('GET webvpn.njust.edu.cn/https-443/77726476706e69737468656265737421f9f352d2293a7d436a468ca88d1b203b/authserver/login')),
      );
      expect(
        visited,
        anyElement(endsWith('/njlgdx/framework/main.jsp')),
      );
      expect(session.currentStudentId, '123456');
    });
  });

  group('Semester dates, jxzl parser, and day-view navigation', () {
    test('ScheduleResult computes NJUST week and calendar dates round-trip', () {
      const schedule = ScheduleResult(
        semester: '2026-2027-1',
        courses: [],
      );

      final start = schedule.effectiveSemesterStart();
      expect(start, DateTime(2026, 8, 24));
      expect(ScheduleResult.snapToMonday(DateTime(2026, 12, 1)), DateTime(2026, 11, 30));

      final mapped = schedule.weekAndDayForDate(DateTime(2026, 12, 1));
      expect(mapped.week, 15);
      expect(mapped.weekday, DateTime.tuesday);
      expect(schedule.dateForWeekAndDay(15, 2), DateTime(2026, 12, 1));
    });

    test('NjustJwcService.parseJxzlFirstWeekStartDate extracts valid start and ignores stray dates', () {
      const html = '''
      <html><body>
        <div class="footer">版权所有 2014-09-01</div>
        <table id="kbtable">
          <tr><th>第1周</th><td title="2026年08月24日">24</td><td title="2026年08月25日">25</td></tr>
          <tr><th>旧记录</th><td title="2014-09-01">1</td></tr>
        </table>
      </body></html>
      ''';

      final start = NjustJwcService.parseJxzlFirstWeekStartDate(
        html,
        semester: '2026-2027-1',
      );
      expect(start, DateTime(2026, 8, 24));
    });

    test('ScheduleViewModel defaults to week view and navigates across weeks smoothly', () async {
      SharedPreferences.setMockInitialValues({});
      final vm = ScheduleViewModel(repository: ScheduleRepository());
      addTearDown(vm.dispose);

      expect(vm.isWeekView, isTrue);

      await vm.setSchedule(
        const ScheduleResult(semester: '2026-2027-1', courses: []),
        now: DateTime(2026, 12, 6), // Sunday of Week 15
      );
      expect(vm.selectedWeek, 15);
      expect(vm.selectedWeekday, DateTime.sunday);

      vm.stepDay(1, totalWeeks: 20);
      expect(vm.selectedWeek, 16);
      expect(vm.selectedWeekday, DateTime.monday);

      vm.stepDay(-1, totalWeeks: 20);
      expect(vm.selectedWeek, 15);
      expect(vm.selectedWeekday, DateTime.sunday);

      vm.selectDate(DateTime(2026, 9, 10), totalWeeks: 20);
      expect(vm.selectedWeek, 3);
      expect(vm.selectedWeekday, DateTime.thursday);

      vm.jumpToToday(totalWeeks: 20, now: DateTime(2026, 12, 1));
      expect(vm.selectedWeek, 15);
      expect(vm.selectedWeekday, DateTime.tuesday);
    });

    test('ScheduleTimeFormat.sectionRangeForClock and ICS export include scheduled exams', () {
      expect(
        ScheduleTimeFormat.sectionRangeForClock(
          DateTime(2026, 12, 1, 9, 0),
          DateTime(2026, 12, 1, 11, 0),
        ),
        (2, 4),
      );
      expect(
        ScheduleTimeFormat.sectionRangeForClock(
          DateTime(2026, 12, 1, 14, 0),
          DateTime(2026, 12, 1, 16, 0),
        ),
        (6, 8),
      );
      expect(
        ScheduleTimeFormat.sectionRangeForClock(
          DateTime(2026, 12, 1, 19, 0),
          DateTime(2026, 12, 1, 21, 0),
        ),
        (11, 13),
      );

      final ics = CalendarExportService.generateIcs(
        baseCourses: const [],
        adjustments: const [],
        semesterStartDate: DateTime(2026, 8, 24),
        exams: [
          ExamEntry(
            id: 'e1',
            courseName: '计算机网络',
            startDateTime: DateTime(2026, 12, 1, 9, 0),
            endDateTime: DateTime(2026, 12, 1, 11, 0),
            room: '第四教学楼 A101',
            seat: '12',
          ),
        ],
      );
      expect(ics, contains('SUMMARY:[考试] 计算机网络'));
      expect(ics, contains('LOCATION:第四教学楼 A101 12座'));
      expect(ics, contains('DTSTART;TZID=Asia/Shanghai:20261201T090000'));
    });
  });

  group('CET-4 / CET-6 & level exam parser and fetch', () {
    test('parseCetScoresHtml parses Variant A1 2-row merged headers and sorts descending', () {
      const html = '''
      <table id="dataList">
        <tr>
          <th rowspan="2">序号</th>
          <th rowspan="2">考级课程</th>
          <th colspan="3">预计成绩</th>
          <th colspan="3">折算成绩</th>
          <th rowspan="2">考试日期</th>
        </tr>
        <tr>
          <th>笔试成绩</th>
          <th>机试成绩</th>
          <th>总成绩</th>
          <th>笔试等级</th>
          <th>机试等级</th>
          <th>总等级</th>
        </tr>
        <tr><td>1</td><td>大学英语四级</td><td>410</td><td>0</td><td>410</td><td></td><td></td><td></td><td>2024-06-15</td></tr>
        <tr><td>2</td><td>大学英语四级</td><td>568</td><td>0</td><td>568</td><td></td><td></td><td></td><td>2024-12-14</td></tr>
        <tr><td>3</td><td>全国计算机等级考试二级C语言</td><td>-</td><td>-</td><td>-</td><td>-</td><td>-</td><td>合格</td><td>2025-03-29</td></tr>
        <tr><td>4</td><td>大学英语六级</td><td>492</td><td>0</td><td>492</td><td></td><td></td><td></td><td>2025-06-14</td></tr>
      </table>
      ''';

      final entries = NjustJwcService.parseCetScoresHtml(html);
      expect(entries, hasLength(4));
      // Sorted newest-first by examDate.
      expect(entries[0].examName, '大学英语六级');
      expect(entries[0].scoreText, '492');
      expect(entries[0].isCet6, isTrue);
      expect(entries[0].isPassed, isTrue);

      expect(entries[1].examName, '全国计算机等级考试二级C语言');
      expect(entries[1].scoreText, '合格');
      expect(entries[1].badgeLabel, '考级');
      expect(entries[1].isPassed, isTrue);

      expect(entries[2].examName, '大学英语四级');
      expect(entries[2].scoreText, '568');
      expect(entries[2].isCet4, isTrue);
      expect(entries[2].isPassed, isTrue);

      expect(entries[3].examName, '大学英语四级');
      expect(entries[3].scoreText, '410');
      expect(entries[3].isPassed, isFalse);

      final summary = CetScoreSummary.compute(entries);
      expect(summary.totalCount, 4);
      expect(summary.bestCet4?.scoreText, '568');
      expect(summary.bestCet6?.scoreText, '492');
    });

    test('parseCetScoresHtml parses Variant A2 & Variant B headers and skips empty placeholder rows', () {
      const variantA2 = '''
      <table id="dataList">
        <tr>
          <th rowspan="2">序号</th>
          <th rowspan="2">考级课程</th>
          <th colspan="2">笔试成绩</th>
          <th colspan="2">机试成绩</th>
          <th colspan="2">总成绩</th>
          <th rowspan="2">考试日期</th>
        </tr>
        <tr>
          <th>成绩</th><th>等级</th>
          <th>成绩</th><th>等级</th>
          <th>成绩</th><th>等级</th>
        </tr>
        <tr><td>1</td><td>大学英语四级口语</td><td></td><td></td><td></td><td>B</td><td></td><td>B</td><td>2025-05-24</td></tr>
      </table>
      ''';
      final a2 = NjustJwcService.parseCetScoresHtml(variantA2);
      expect(a2, hasLength(1));
      expect(a2.first.badgeLabel, 'CET-4口');
      expect(a2.first.scoreText, 'B');
      expect(a2.first.isPassed, isTrue);

      const variantB = '''
      <table id="dataList">
        <tr><th>序号</th><th>准考证号</th><th>考试名称</th><th>笔试成绩</th><th>机试成绩</th><th>总成绩</th><th>等级</th><th>考试日期</th></tr>
        <tr><td colspan="8">未查询到数据</td></tr>
        <tr><td>1</td><td>320010251100001</td><td>全国大学英语六级(CET-6)</td><td>515</td><td>0</td><td>515</td><td>合格</td><td>2025-12-13</td></tr>
      </table>
      ''';
      final b = NjustJwcService.parseCetScoresHtml(variantB);
      expect(b, hasLength(1));
      expect(b.first.ticketNumber, '320010251100001');
      expect(b.first.totalScore, '515');
      expect(b.first.isCet6, isTrue);
      expect(b.first.isPassed, isTrue);
    });

    test('fetchCetScores decodes GBK GET and falls back to POST when GET lacks score table', () async {
      const cetHtml = '''
      <html><head><title>等级考试成绩</title></head><body>
        <table id="dataList">
          <tr><th>序号</th><th>考级课程</th><th>总成绩</th><th>考试日期</th></tr>
          <tr><td>1</td><td>大学英语四级</td><td>535</td><td>2025-06-14</td></tr>
        </table>
      </body></html>
      ''';

      var postCalled = false;
      final mockClient = MockClient((req) async {
        if (req.url.path == '/njlgdx/kscj/djkscj_list' && req.method == 'GET') {
          return http.Response.bytes(
            gbk.encode('<html><head><title>等级考试</title></head><body><div>loading</div></body></html>'),
            200,
            headers: {'content-type': 'text/html;charset=GBK'},
          );
        }
        if (req.url.path == '/njlgdx/kscj/djkscj_list' && req.method == 'POST') {
          postCalled = true;
          return http.Response.bytes(
            gbk.encode(cetHtml),
            200,
            headers: {'content-type': 'text/html;charset=GBK'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final session = NjustSession(client: mockClient);
      final jwc = NjustJwcService(session);
      final entries = await jwc.fetchCetScores();
      expect(postCalled, isTrue);
      expect(entries, hasLength(1));
      expect(entries.first.examName, '大学英语四级');
      expect(entries.first.scoreText, '535');
    });
  });

  group('NJUST 5-big-section rules and Beijing Time (UTC+8)', () {
    test('ScheduleTimeFormat enforces exact 13 periods, 5 big sections, and break bands', () {
      expect(ScheduleTimeFormat.totalSections, 13);
      expect(ScheduleTimeFormat.bigSectionRange(1), (1, 3));
      expect(ScheduleTimeFormat.bigSectionRange(2), (4, 5));
      expect(ScheduleTimeFormat.bigSectionRange(3), (6, 7));
      expect(ScheduleTimeFormat.bigSectionRange(4), (8, 10));
      expect(ScheduleTimeFormat.bigSectionRange(5), (11, 13));

      expect(ScheduleTimeFormat.timeRangeFor(1, 3), '08:00-10:25');
      expect(ScheduleTimeFormat.timeRangeFor(4, 5), '10:40-12:15');
      expect(ScheduleTimeFormat.timeRangeFor(6, 7), '14:00-15:35');
      expect(ScheduleTimeFormat.timeRangeFor(8, 10), '15:50-18:15');
      expect(ScheduleTimeFormat.timeRangeFor(11, 13), '19:00-21:25');

      expect(ScheduleTimeFormat.sectionAt(1).start, '08:00');
      expect(ScheduleTimeFormat.sectionAt(1).end, '08:45');
      expect(ScheduleTimeFormat.sectionAt(2).start, '08:50');
      expect(ScheduleTimeFormat.sectionAt(2).end, '09:35');
      expect(ScheduleTimeFormat.sectionAt(3).start, '09:40');
      expect(ScheduleTimeFormat.sectionAt(3).end, '10:25');
      expect(ScheduleTimeFormat.sectionAt(4).start, '10:40');
      expect(ScheduleTimeFormat.sectionAt(4).end, '11:25');
      expect(ScheduleTimeFormat.sectionAt(5).start, '11:30');
      expect(ScheduleTimeFormat.sectionAt(5).end, '12:15');
      expect(ScheduleTimeFormat.sectionAt(6).start, '14:00');
      expect(ScheduleTimeFormat.sectionAt(6).end, '14:45');
      expect(ScheduleTimeFormat.sectionAt(7).start, '14:50');
      expect(ScheduleTimeFormat.sectionAt(7).end, '15:35');
      expect(ScheduleTimeFormat.sectionAt(8).start, '15:50');
      expect(ScheduleTimeFormat.sectionAt(8).end, '16:35');
      expect(ScheduleTimeFormat.sectionAt(9).start, '16:40');
      expect(ScheduleTimeFormat.sectionAt(9).end, '17:25');
      expect(ScheduleTimeFormat.sectionAt(10).start, '17:30');
      expect(ScheduleTimeFormat.sectionAt(10).end, '18:15');
      expect(ScheduleTimeFormat.sectionAt(11).start, '19:00');
      expect(ScheduleTimeFormat.sectionAt(11).end, '19:45');
      expect(ScheduleTimeFormat.sectionAt(12).start, '19:50');
      expect(ScheduleTimeFormat.sectionAt(12).end, '20:35');
      expect(ScheduleTimeFormat.sectionAt(13).start, '20:40');
      expect(ScheduleTimeFormat.sectionAt(13).end, '21:25');

      expect(ScheduleTimeFormat.breakBands.first.afterSection, 5);
      expect(ScheduleTimeFormat.breakBands.first.label, '中午');
      expect(ScheduleTimeFormat.breakBands.first.timeRange, '12:15 - 14:00');

      expect(ScheduleTimeFormat.formatSectionSummary(1, 3), '第一大节 第1-3节');
      expect(ScheduleTimeFormat.formatSectionSummary(4, 5), '第二大节 第4-5节');
      expect(ScheduleTimeFormat.formatSectionSummary(6, 7), '第三大节 第6-7节');
      expect(ScheduleTimeFormat.formatSectionSummary(8, 10), '第四大节 第8-10节');
      expect(ScheduleTimeFormat.formatSectionSummary(11, 13), '第五大节 第11-13节');
    });

    test('parseScheduleHtml preserves 3-period brackets and 5 big-section row defaults', () {
      const html = '''
      <table id="kbtable">
        <tr><th></th><th>星期一</th><th>星期二</th><th>星期三</th><th>星期四</th><th>星期五</th><th>星期六</th><th>星期日</th></tr>
        <tr>
          <th>第一大节 08:00-10:25</th>
          <td><div class="kbcontent">高等数学<br/><font title="周次(节次)">1-16(周)[01-02-03节]</font></div></td>
          <td><div class="kbcontent">大学物理<br/><font title="周次(节次)">1-16(周)</font></div></td>
          <td></td><td></td><td></td><td></td><td></td>
        </tr>
        <tr>
          <th>第二大节 10:40-12:15</th>
          <td><div class="kbcontent">C语言<br/><font title="周次(节次)">1-16(周)</font></div></td>
          <td><div class="kbcontent">体育<br/><font title="周次(节次)">1-16(周)[04-05节]</font></div></td>
          <td></td><td></td><td></td><td></td><td></td>
        </tr>
        <tr>
          <th>第三大节</th>
          <td><div class="kbcontent">电路基础<br/><font title="周次(节次)">1-16(周)[06-07节]</font></div></td>
          <td></td><td></td><td></td><td></td><td></td><td></td>
        </tr>
        <tr>
          <th>第四大节</th>
          <td><div class="kbcontent">数字逻辑<br/><font title="周次(节次)">1-16(周)[08-09-10节]</font></div></td>
          <td></td><td></td><td></td><td></td><td></td><td></td>
        </tr>
        <tr>
          <th>第五大节</th>
          <td><div class="kbcontent">机器学习导论<br/><font title="周次(节次)">1-16(周)[11-12-13节]</font></div></td>
          <td></td><td></td><td></td><td></td><td></td><td></td>
        </tr>
      </table>
      ''';

      final parsed = NjustJwcService.parseScheduleHtml(html);
      expect(parsed.courses, hasLength(7));

      expect(parsed.courses[0].name, '高等数学');
      expect((parsed.courses[0].startSection, parsed.courses[0].endSection), (1, 3));
      expect(parsed.courses[1].name, '大学物理');
      expect((parsed.courses[1].startSection, parsed.courses[1].endSection), (1, 3));
      expect(parsed.courses[2].name, 'C语言');
      expect((parsed.courses[2].startSection, parsed.courses[2].endSection), (4, 5));
      expect(parsed.courses[3].name, '体育');
      expect((parsed.courses[3].startSection, parsed.courses[3].endSection), (4, 5));
      expect(parsed.courses[4].name, '电路基础');
      expect((parsed.courses[4].startSection, parsed.courses[4].endSection), (6, 7));
      expect(parsed.courses[5].name, '数字逻辑');
      expect((parsed.courses[5].startSection, parsed.courses[5].endSection), (8, 10));
      expect(parsed.courses[6].name, '机器学习导论');
      expect((parsed.courses[6].startSection, parsed.courses[6].endSection), (11, 13));
    });

    test('ScheduleTimeFormat.nowBeijing converts UTC to UTC+8 accurately', () {
      // 2026-12-01 18:30:00Z -> 2026-12-02 02:30:00 Beijing Time (UTC+8).
      final beijing = ScheduleTimeFormat.nowBeijing(
        DateTime.utc(2026, 12, 1, 18, 30),
      );
      expect(beijing.year, 2026);
      expect(beijing.month, 12);
      expect(beijing.day, 2);
      expect(beijing.hour, 2);
      expect(beijing.minute, 30);

      final diff = ScheduleTimeFormat.beijingDifference(
        DateTime(2026, 12, 2, 8, 0),
        DateTime(2026, 12, 2, 7, 15),
      );
      expect(diff.inMinutes, 45);
    });
  });

  group('Small-section resolution via dataList, bracket variants, and xskb_print.do', () {
    test('extractExplicitSectionRange parses varied NJUST section formats without matching weeks', () {
      expect(NjustJwcService.extractExplicitSectionRange('1-16(周)[01-02节]'), (1, 2));
      expect(NjustJwcService.extractExplicitSectionRange('1-16(周)[01-02-03节]'), (1, 3));
      expect(NjustJwcService.extractExplicitSectionRange('1-16(周)[02-03]'), (2, 3));
      expect(NjustJwcService.extractExplicitSectionRange('1-16周（1-2节）'), (1, 2));
      expect(NjustJwcService.extractExplicitSectionRange('第8-9节'), (8, 9));
      expect(NjustJwcService.extractExplicitSectionRange('1-16(周)'), isNull);
    });

    test('parseScheduleHtml refines unconfirmed big-section courses using #dataList 上课时间', () {
      const html = '''
      <table id="kbtable">
        <tr><th></th><th>星期一</th><th>星期二</th><th>星期三</th><th>星期四</th><th>星期五</th><th>星期六</th><th>星期日</th></tr>
        <tr>
          <th>第一大节</th>
          <td><div class="kbcontent">高等数学<br/><font title="老师">张明</font><br/><font title="周次(节次)">1-16(周)</font><br/><font title="教室">第四教学楼 A201</font></div></td>
          <td><div class="kbcontent">英语听说<br/><font title="老师">王丽</font><br/><font title="周次(节次)">1-16(周)</font><br/><font title="教室">外语楼 203</font></div></td>
          <td><div class="kbcontent">工程制图<br/><font title="老师">赵刚</font><br/><font title="周次(节次)">1-16(周)</font><br/><font title="教室">二教 105</font></div></td>
          <td></td><td></td><td></td><td></td>
        </tr>
        <tr>
          <th>第四大节</th>
          <td></td><td></td><td></td>
          <td><div class="kbcontent">大学物理实验<br/><font title="老师">刘强</font><br/><font title="周次(节次)">3-12(周)</font></div></td>
          <td></td><td></td><td></td>
        </tr>
      </table>
      <table id="dataList">
        <tr><th>序号</th><th>课程号</th><th>课程名称</th><th>教师</th><th>学分</th><th>上课时间</th></tr>
        <tr><td>1</td><td>1001</td><td>高等数学</td><td>张明</td><td>5.0</td><td>星期一(1-2)</td></tr>
        <tr><td>2</td><td>1002</td><td>英语听说</td><td>王丽</td><td>2.0</td><td>星期二（02-03节）</td></tr>
        <tr><td>3</td><td>1003</td><td>工程制图</td><td>赵刚</td><td>3.0</td><td>星期三(1-3)</td></tr>
        <tr><td>4</td><td>1004</td><td>大学物理实验</td><td>刘强</td><td>1.5</td><td>周四 第8-9节</td></tr>
      </table>
      ''';

      final res = NjustJwcService.parseScheduleHtml(html);
      expect(res.courses, hasLength(4));

      // Mon Row 1 narrowed to 1-2 (08:00-09:35) instead of 1-3!
      expect(res.courses[0].name, '高等数学');
      expect((res.courses[0].startSection, res.courses[0].endSection), (1, 2));
      expect(res.courses[0].courseCode, '1001');

      // Tue Row 1 narrowed to 2-3 (08:50-10:25).
      expect(res.courses[1].name, '英语听说');
      expect((res.courses[1].startSection, res.courses[1].endSection), (2, 3));

      // Wed Row 1 keeps 1-3 (08:00-10:25).
      expect(res.courses[2].name, '工程制图');
      expect((res.courses[2].startSection, res.courses[2].endSection), (1, 3));

      // Thu Row 4 narrowed to 8-9.
      expect(res.courses[3].name, '大学物理实验');
      expect((res.courses[3].startSection, res.courses[3].endSection), (8, 9));
    });

    test('fetchSchedule cross-validates and refines unconfirmed sections with xskb_print.do', () async {
      const listHtml = '''
      <html><head><title>个人课表</title></head><body>
        <select id="xnxq01id"><option value="2026-2027-1" selected="selected">2026-2027-1</option></select>
        <table id="kbtable">
          <tr><th></th><th>星期一</th><th>星期二</th><th>星期三</th><th>星期四</th><th>星期五</th><th>星期六</th><th>星期日</th></tr>
          <tr>
            <th>第一大节</th>
            <td><div class="kbcontent">线性代数<br/><font title="老师">陈老师</font><br/><font title="周次(节次)">1-16(周)</font></div></td>
            <td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
        </table>
        <table id="dataList">
          <tr><th>序号</th><th>课程号</th><th>课程名称</th><th>学分</th></tr>
          <tr><td>1</td><td>1008</td><td>线性代数</td><td>3.0</td></tr>
        </table>
      </body></html>
      ''';

      const printHtml = '''
      <html><body>
        <table>
          <tr><th>节次</th><th>星期一</th><th>星期二</th><th>星期三</th><th>星期四</th><th>星期五</th><th>星期六</th><th>星期日</th></tr>
          <tr>
            <th>第一大节</th>
            <td>线性代数<br/>陈老师<br/>1-16(周)[01-02节]<br/>致远楼 101</td>
            <td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
        </table>
      </body></html>
      ''';

      final client = MockClient((req) async {
        if (req.url.path == '/njlgdx/xskb/xskb_list.do') {
          return http.Response.bytes(
            gbk.encode(listHtml),
            200,
            headers: {'content-type': 'text/html;charset=GBK'},
          );
        }
        if (req.url.path == '/njlgdx/xskb/xskb_print.do') {
          return http.Response.bytes(
            gbk.encode(printHtml),
            200,
            headers: {'content-type': 'text/html;charset=GBK'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final session = NjustSession(client: client);
      final jwc = NjustJwcService(session);
      final schedule = await jwc.fetchSchedule();
      expect(schedule.courses, hasLength(1));
      expect(schedule.courses.first.name, '线性代数');
      expect(schedule.courses.first.courseCode, '1008');
      expect(schedule.courses.first.credits, 3.0);
      expect(
        (schedule.courses.first.startSection, schedule.courses.first.endSection),
        (1, 2),
      );
      expect(schedule.courses.first.classroom, '致远楼 101');
    });

    test('ScheduleXlsParser.parseGridTextCell handles single and multi-course Excel cell text', () {
      const single = '微积分\n张教授\n1-16(周)[01-02节]\n第四教学楼 A102';
      final sParsed = ScheduleXlsParser.parseGridTextCell(
        single,
        weekday: DateTime.monday,
        defaultStart: 1,
        defaultEnd: 3,
      );
      expect(sParsed, hasLength(1));
      expect(sParsed.first.name, '微积分');
      expect((sParsed.first.startSection, sParsed.first.endSection), (1, 2));
      expect(sParsed.first.classroom, '第四教学楼 A102');

      const multi = '''
数据结构
李教授
1-8(周)[01-02节]
二教 201
---------------------
算法实验
王教授
9-16(周)[01-02-03节]
实验楼 305
''';
      final mParsed = ScheduleXlsParser.parseGridTextCell(
        multi,
        weekday: DateTime.wednesday,
        defaultStart: 1,
        defaultEnd: 3,
      );
      expect(mParsed, hasLength(2));
      expect((mParsed[0].startSection, mParsed[0].endSection), (1, 2));
      expect((mParsed[1].startSection, mParsed[1].endSection), (1, 3));
    });

    test('ScheduleXlsParser.parseBiffRows handles 2-column headers, N学时, total hours, and teacher surname 周', () {
      final rows = <List<String>>[
        ['南京理工大学 2026-2027-1 学期课表', '', '', '', '', '', '', '', ''],
        ['时段', '节次', '星期一', '星期二', '星期三', '星期四', '星期五', '星期六', '星期日'],
        [
          '上午',
          '第一大节',
          '大学英语\n周明\n1-16(周) 2学时\n外语楼 201',
          '高等数学\n张老师\n1-16(周)\n3学时\n二教 105\n---------------------\n线性代数\n李老师\n1-16(周)\n(2学时)\n48学时\n三教 302',
          '',
          '',
          '',
          '',
          '',
        ],
        [
          '下午',
          '第四大节',
          '',
          '',
          '',
          '电路实验\n王老师\n1-8(周) 2学时\n实验楼 102',
          '',
          '',
          '',
        ],
      ];

      final res = ScheduleXlsParser.parseBiffRows(rows);
      expect(res.semester, '2026-2027-1');
      expect(res.courses, hasLength(4));

      // Course 0: 大学英语 -> 2学时 => 1-2, teacher 周明 preserved, week 1..16 not polluted by 2学时.
      final eng = res.courses[0];
      expect(eng.name, '大学英语');
      expect(eng.teacher, '周明');
      expect(eng.classroom, '外语楼 201');
      expect((eng.startSection, eng.endSection), (1, 2));
      expect(eng.weekSpec.weeks, {for (var i = 1; i <= 16; i++) i});

      // Course 1: 高等数学 -> 3学时 => 1-3.
      final math = res.courses[1];
      expect(math.name, '高等数学');
      expect((math.startSection, math.endSection), (1, 3));
      expect(math.classroom, '二教 105');

      // Course 2: 线性代数 -> (2学时) => 1-2; ignores total hours 48学时.
      final linalg = res.courses[2];
      expect(linalg.name, '线性代数');
      expect((linalg.startSection, linalg.endSection), (1, 2));
      expect(linalg.teacher, '李老师');
      expect(linalg.classroom, '三教 302');

      // Course 3: 电路实验 in 第四大节 (8-10) -> 2学时 => 8-9.
      final lab = res.courses[3];
      expect(lab.name, '电路实验');
      expect((lab.startSection, lab.endSection), (8, 9));
    });

    test('parseSectionRanges and #dataList support compact 0102/010203, 小节, and kcsj codes', () {
      expect(NjustJwcService.parseSectionRanges('0102'), [(1, 2)]);
      expect(NjustJwcService.parseSectionRanges('010203'), [(1, 3)]);
      expect(NjustJwcService.parseSectionRanges('080910节'), [(8, 10)]);
      expect(NjustJwcService.parseSectionRanges('1-2小节'), [(1, 2)]);
      expect(NjustJwcService.extractExplicitSectionRange('1-16(周)[0102]'), (1, 2));
      expect(NjustJwcService.extractExplicitSectionRange('1-16(周)（1-2小节）'), (1, 2));

      const html = '''
      <table id="kbtable">
        <tr><th></th><th>星期一</th><th>星期二</th><th>星期三</th><th>星期四</th><th>星期五</th><th>星期六</th><th>星期日</th></tr>
        <tr>
          <th>第一大节</th>
          <td><div class="kbcontent">信号与系统<br/><font title="老师">周明</font><br/><font title="周次(节次)">1-16(周)</font></div></td>
          <td><div class="kbcontent">离散数学<br/><font title="老师">李华</font><br/><font title="周次(节次)">1-16(周)</font></div></td>
          <td></td><td></td>
          <td><div class="kbcontent">体育专项<br/><font title="老师">张教练</font><br/><font title="周次(节次)">1-16(周)</font></div></td>
          <td></td><td></td>
        </tr>
        <tr>
          <th>第四大节</th>
          <td></td><td></td>
          <td><div class="kbcontent">数字电路<br/><font title="老师">陈强</font><br/><font title="周次(节次)">1-16(周)</font></div></td>
          <td><div class="kbcontent">模拟电子<br/><font title="老师">孙敏</font><br/><font title="周次(节次)">1-16(周)</font></div></td>
          <td></td><td></td><td></td>
        </tr>
      </table>
      <table>
        <tr><th>序号</th><th>课程号</th><th>课程名称</th><th>教师</th><th>上课时间</th></tr>
        <tr><td>1</td><td>2001</td><td>信号与系统</td><td>周明</td><td>星期一(0102)</td></tr>
        <tr><td>2</td><td>2002</td><td>离散数学</td><td>李华</td><td>星期二(010203)</td></tr>
        <tr><td>3</td><td>2003</td><td>模拟电子</td><td>孙敏</td><td>星期四(0809)</td></tr>
        <tr><td>4</td><td>2004</td><td>体育专项</td><td>张教练</td><td>星期五(1-2小节)</td></tr>
        <tr><td>5</td><td>2005</td><td>数字电路</td><td>陈强</td><td>3080910</td></tr>
      </table>
      ''';

      final res = NjustJwcService.parseScheduleHtml(html);
      expect(res.courses, hasLength(5));
      expect((res.courses[0].startSection, res.courses[0].endSection), (1, 2));
      expect((res.courses[1].startSection, res.courses[1].endSection), (1, 3));
      expect((res.courses[2].startSection, res.courses[2].endSection), (1, 2));
      expect((res.courses[3].startSection, res.courses[3].endSection), (8, 10));
      expect((res.courses[4].startSection, res.courses[4].endSection), (8, 9));
    });

    test('fetchSchedule merges xskb_print.do 学时 onto #kbtable without brackets and marks bkjw+print', () async {
      const listHtml = '''
      <html><head><title>个人课表</title></head><body>
        <form action="/njlgdx/xskb/xskb_list.do" method="post">
          <input type="hidden" name="cj0701id" value="" />
          <select name="xnxq01id"><option value="2026-2027-1" selected="selected">2026-2027-1</option></select>
        </form>
        <table id="kbtable">
          <tr><th></th><th>星期一</th><th>星期二</th><th>星期三</th><th>星期四</th><th>星期五</th><th>星期六</th><th>星期日</th></tr>
          <tr>
            <th>第一大节</th>
            <td><div class="kbcontent">概率论<br/><font title="老师">王教授</font><br/><font title="周次(节次)">1-16(周)</font></div></td>
            <td><div class="kbcontent">高等数学<br/><font title="老师">张教授</font><br/><font title="周次(节次)">1-16(周)</font></div></td>
            <td></td><td></td><td></td><td></td><td></td>
          </tr>
        </table>
      </body></html>
      ''';

      const printHtml = '''
      <html><body>
        <table>
          <tr><th>时段</th><th>大节</th><th>星期一</th><th>星期二</th><th>星期三</th><th>星期四</th><th>星期五</th><th>星期六</th><th>星期日</th></tr>
          <tr>
            <th>上午</th>
            <th>第一大节</th>
            <td>概率论<br/>王教授<br/>1-16(周) 2学时<br/>四教 B201</td>
            <td>高等数学<br/>张教授<br/>1-16(周) 3学时<br/>二教 A101</td>
            <td></td><td></td><td></td><td></td><td></td>
          </tr>
        </table>
      </body></html>
      ''';

      Map<String, String>? capturedPrintForm;
      final client = MockClient((req) async {
        if (req.url.path == '/njlgdx/xskb/xskb_list.do') {
          return http.Response.bytes(
            gbk.encode(listHtml),
            200,
            headers: {'content-type': 'text/html;charset=GBK'},
          );
        }
        if (req.url.path == '/njlgdx/xskb/xskb_print.do') {
          if (req.method == 'POST') {
            capturedPrintForm = Uri.splitQueryString(req.body);
          }
          return http.Response.bytes(
            gbk.encode(printHtml),
            200,
            headers: {'content-type': 'text/html;charset=GBK'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final session = NjustSession(client: client);
      final jwc = NjustJwcService(session);
      final merged = await jwc.fetchSchedule();

      expect(merged.source, 'bkjw+print');
      expect(capturedPrintForm?['xnxq01id'], '2026-2027-1');
      expect(capturedPrintForm?['cj0701id'], '');
      expect(merged.courses, hasLength(2));

      final prob = merged.courses[0];
      expect(prob.name, '概率论');
      expect((prob.startSection, prob.endSection), (1, 2));
      expect(ScheduleTimeFormat.timeRangeFor(prob.startSection, prob.endSection), '08:00-09:35');
      expect(prob.classroom, '四教 B201');

      final calc = merged.courses[1];
      expect(calc.name, '高等数学');
      expect((calc.startSection, calc.endSection), (1, 3));
      expect(ScheduleTimeFormat.timeRangeFor(calc.startSection, calc.endSection), '08:00-10:25');
    });

    test('parses real NJUST 2026-2027-1 xskb_list.do HTML with 02-03小节, 08-09小节, and Row 6 中午(14-14小节)', () {
      const realLikeHtml = '''
      <html><body>
        <form name="Form1" id="Form1" method="post">
          <select name="xnxq01id" id="xnxq01id">
            <option value="2026-2027-1" selected="selected">2026-2027-1</option>
          </select>
          <table id="kbtable">
            <tr><th>&nbsp;</th><th>星期一</th><th>星期二</th><th>星期三</th><th>星期四</th><th>星期五</th><th>星期六</th><th>星期日</th></tr>
            <tr>
              <th>第一大节&nbsp;</th>
              <td><div class="kbcontent1">软件课程设计（Ⅰ）<br><font title="周次(节次)">1(周)</font><br></div><div style="display: none;" class="kbcontent">软件课程设计（Ⅰ）<br><font title="老师">周涛</font><br><font title="周次(节次)">1(周)</font><br><font title="教室">Ⅳ-B406</font><br></div></td>
              <td><div class="kbcontent1">软件工程<br><font title="周次(节次)">11-18(周)</font><br></div><div style="display: none;" class="kbcontent">软件工程<br><font title="老师">宋巍</font><br><font title="周次(节次)">11-18(周)</font><br><font title="教室">Ⅳ-A303</font><br></div></td>
              <td><div class="kbcontent1">移动互联网业务平台及应用<br><font title="周次(节次)">12,14-16(周)</font><br></div><div style="display: none;" class="kbcontent">移动互联网业务平台及应用<br><font title="老师">徐雷</font><br><font title="周次(节次)">12,14-16(周)</font><br><font title="教室">Ⅳ-A307</font><br></div></td>
              <td><div class="kbcontent1">人机交互技术<br><font title="周次(节次)">2-5,7-10(周)</font><br>----------------------<br>机器学习<br><font title="周次(节次)">11-18(周)</font><br></div><div style="display: none;" class="kbcontent">人机交互技术<br><font title="老师">马勇</font><br><font title="周次(节次)">2-5,7-10(周)</font><br><font title="教室">Ⅳ-A203</font><br>---------------------<br>机器学习<br><font title="老师">王慧慧</font><br><font title="周次(节次)">11-18(周)</font><br><font title="教室">Ⅳ-A301</font><br></div></td>
              <td><div class="kbcontent1">计算机组成原理<br><font title="周次(节次)">2-5,7-18(周)</font><br></div><div style="display: none;" class="kbcontent">计算机组成原理<br><font title="老师">王晓峰</font><br><font title="周次(节次)">2-5,7-18(周)</font><br><font title="教室">Ⅳ-C105</font><br></div></td>
              <td><div class="kbcontent">&nbsp;</div></td>
              <td><div class="kbcontent">&nbsp;</div></td>
            </tr>
            <tr>
              <th>第二大节&nbsp;</th>
              <td><div class="kbcontent">编译原理<br><font title="老师">王永利</font><br><font title="周次(节次)">1-6,8-11(周)</font><br><font title="教室">Ⅳ-A303</font></div></td>
              <td><div class="kbcontent">体育（Ⅴ）<br><font title="分组名">游泳</font><br><font title="老师">童绍刚</font><br><font title="周次(节次)">4-6,8-19(周)</font><br><font title="教室">二运篮球场</font></div></td>
              <td><div class="kbcontent">移动互联网业务平台及应用<br><font title="老师">徐雷</font><br><font title="周次(节次)">14(周)</font><br><font title="教室">Ⅳ-A310</font><br>---------------------<br>编译原理<br><font title="老师">王永利</font><br><font title="周次(节次)">1-6,8-11(周)</font><br><font title="教室">Ⅳ-A303</font></div></td>
              <td><div class="kbcontent">信息技术前沿与综合素养<br><font title="老师">赵林</font><br><font title="周次(节次)">2-5,7-8(周)</font><br><font title="教室">I-206</font></div></td>
              <td><div class="kbcontent">移动互联网业务平台及应用<br><font title="老师">徐雷</font><br><font title="周次(节次)">13(周)</font><br><font title="教室">Ⅳ-A311</font></div></td>
              <td><div class="kbcontent">&nbsp;</div></td>
              <td><div class="kbcontent">&nbsp;</div></td>
            </tr>
            <tr>
              <th>第三大节&nbsp;</th>
              <td><div class="kbcontent">人机交互技术<br><font title="老师">马勇</font><br><font title="周次(节次)">2-3,5-6,8-10(周)</font><br><font title="教室">Ⅳ-A203</font></div></td>
              <td><div class="kbcontent">计算机组成原理<br><font title="老师">王晓峰</font><br><font title="周次(节次)">2-6,8-18(周)</font><br><font title="教室">Ⅳ-C105</font></div></td>
              <td><div class="kbcontent">&nbsp;</div></td>
              <td><div class="kbcontent">软件工程<br><font title="老师">宋巍</font><br><font title="周次(节次)">11-18(周)</font><br><font title="教室">Ⅳ-A303</font></div></td>
              <td><div class="kbcontent">移动互联网业务平台及应用<br><font title="老师">徐雷</font><br><font title="周次(节次)">12-13,15-16(周)</font><br><font title="教室">Ⅳ-A307</font></div></td>
              <td><div class="kbcontent">&nbsp;</div></td>
              <td><div class="kbcontent">&nbsp;</div></td>
            </tr>
            <tr>
              <th>第四大节&nbsp;</th>
              <td><div class="kbcontent">人机交互技术<br><font title="老师">马勇</font><br><font title="周次(节次)">10(周)</font><br><font title="教室">Ⅳ-A502</font></div></td>
              <td><div class="kbcontent">信息技术前沿与综合素养<br><font title="老师">赵林</font><br><font title="周次(节次)">2-6,8(周)</font><br><font title="教室">I-206</font><br>---------------------<br>机器学习<br><font title="老师">王慧慧</font><br><font title="周次(节次)">11-18(周)</font><br><font title="教室">Ⅳ-A301</font></div></td>
              <td><div class="kbcontent">&nbsp;</div></td>
              <td><div class="kbcontent">&nbsp;</div></td>
              <td><div class="kbcontent">毛泽东思想和中国特色社会主义理论体系概论<br><font title="老师">吴佳佳</font><br><font title="周次(节次)">4,7-18(周)</font><br><font title="教室">Ⅳ-A206</font></div></td>
              <td><div class="kbcontent">&nbsp;</div></td>
              <td><div class="kbcontent">中国音乐的历史与鉴赏<br><font title="老师">朱苏华</font><br><font title="周次(节次)">4-5,7-15(周)</font><br><font title="教室">Ⅳ-A109</font></div></td>
            </tr>
            <tr>
              <th>第五大节&nbsp;</th>
              <td><div class="kbcontent">&nbsp;</div></td>
              <td><div class="kbcontent">中国美术的历史与鉴赏<br><font title="老师">富珺仪</font><br><font title="周次(节次)">4-6,8-15(周)</font><br><font title="教室">Ⅳ-B312</font></div></td>
              <td><div class="kbcontent">&nbsp;</div></td>
              <td><div class="kbcontent">&nbsp;</div></td>
              <td><div class="kbcontent">毛泽东思想和中国特色社会主义理论体系概论<br><font title="老师">吴佳佳</font><br><font title="周次(节次)">7(周)</font><br><font title="教室">Ⅳ-A206</font></div></td>
              <td><div class="kbcontent">&nbsp;</div></td>
              <td><div class="kbcontent">&nbsp;</div></td>
            </tr>
            <tr>
              <th>中午&nbsp;</th>
              <td><div class="kbcontent">&nbsp;</div></td>
              <td><div class="kbcontent">形势与政策（Ⅴ）<br><font title="老师">张娜</font><br><font title="周次(节次)">13-16(周)</font><br><font title="教室">线上</font></div></td>
              <td><div class="kbcontent">&nbsp;</div></td>
              <td><div class="kbcontent">&nbsp;</div></td>
              <td><div class="kbcontent">&nbsp;</div></td>
              <td><div class="kbcontent">&nbsp;</div></td>
              <td><div class="kbcontent">&nbsp;</div></td>
            </tr>
          </table>
          <table id="dataList">
            <tr><th>序号</th><th>课程号</th><th>课序号</th><th>课程名称</th><th>教师</th><th>时间</th><th>学分</th><th>地点</th><th>课程属性</th><th>选课阶段</th></tr>
            <tr><td>1</td><td>06125403</td><td>0</td><td>软件课程设计（Ⅰ）</td><td>周涛</td><td>星期一(02-03小节)</td><td>1</td><td>Ⅳ-B406</td><td>必修</td><td>预置</td></tr>
            <tr><td>2</td><td>06035901</td><td>0</td><td>软件工程</td><td>宋巍</td><td>星期二(02-03小节)<br>星期四(06-07小节)</td><td>2</td><td>Ⅳ-A303,Ⅳ-A303</td><td>必修</td><td>预置</td></tr>
            <tr><td>3</td><td>06033201</td><td>0</td><td>移动互联网业务平台及应用</td><td>徐雷</td><td>星期三(01-03小节)<br>星期三(04-05小节)<br>星期五(04-05小节)<br>星期五(06-07小节)</td><td>2</td><td>Ⅳ-A307,Ⅳ-A307,Ⅳ-A310,Ⅳ-A311</td><td>任选</td><td>一选</td></tr>
            <tr><td>4</td><td>06029202</td><td>0</td><td>人机交互技术</td><td>马勇</td><td>星期一(06-07小节)<br>星期一(08-10小节)<br>星期四(02-03小节)</td><td>3</td><td>Ⅳ-A203,Ⅳ-A203,Ⅳ-A502</td><td>必修</td><td>预置</td></tr>
            <tr><td>5</td><td>06021904</td><td>0</td><td>编译原理</td><td>王永利</td><td>星期一(04-05小节)<br>星期三(04-05小节)</td><td>2.5</td><td>Ⅳ-A303,Ⅳ-A303</td><td>必修</td><td>预置</td></tr>
            <tr><td>6</td><td>06020802</td><td>0</td><td>计算机组成原理</td><td>王晓峰</td><td>星期二(06-07小节)<br>星期五(02-03小节)</td><td>4.5</td><td>Ⅳ-C105,Ⅳ-C105</td><td>必修</td><td>预置</td></tr>
            <tr><td>7</td><td>06040801</td><td>1</td><td>信息技术前沿与综合素养</td><td>赵林</td><td>星期二(08-10小节)<br>星期四(04-05小节)</td><td>2</td><td>I-206,I-206</td><td>任选</td><td>一选</td></tr>
            <tr><td>8</td><td>15045305</td><td>18</td><td>毛泽东思想和中国特色社会主义理论体系概论</td><td>吴佳佳</td><td>星期五(08-10小节)<br>星期五(11-13小节)</td><td>3</td><td>Ⅳ-A206,Ⅳ-A206</td><td>必修</td><td>预置</td></tr>
            <tr><td>9</td><td>06035801</td><td>2</td><td>机器学习</td><td>王慧慧</td><td>星期二(08-09小节)<br>星期四(02-03小节)</td><td>2</td><td>Ⅳ-A301,Ⅳ-A301</td><td>必修</td><td>预置</td></tr>
            <tr><td>10</td><td>36500002</td><td>12</td><td>形势与政策（Ⅴ）</td><td>张娜</td><td>星期二(14-14小节)</td><td>0.2</td><td>线上</td><td>必修</td><td>预置</td></tr>
            <tr><td>11</td><td>00000594</td><td>2</td><td>中国美术的历史与鉴赏</td><td>富珺仪</td><td>星期二(11-13小节)</td><td>1</td><td>Ⅳ-B312</td><td>公选</td><td>一选</td></tr>
            <tr><td>12</td><td>00000468</td><td>0</td><td>中国音乐的历史与鉴赏</td><td>朱苏华</td><td>星期日(08-10小节)</td><td>1</td><td>Ⅳ-A109</td><td>公选</td><td>补退选</td></tr>
            <tr><td>13</td><td>21520102</td><td>2230</td><td>体育（Ⅴ）</td><td>童绍刚</td><td>星期二(04-05小节)</td><td>0.5</td><td>二运篮球场</td><td>必修</td><td>一选</td></tr>
          </table>
          <div id="PagingControl1_divOuterClass"><span> 共1页&nbsp;13条</span></div>
        </form>
      </body></html>
      ''';

      final res = NjustJwcService.parseScheduleHtml(realLikeHtml);
      CourseBlockData findCourse(String name, int weekday, [int? startSec]) =>
          res.courses.firstWhere(
            (c) =>
                c.name == name &&
                c.weekday == weekday &&
                (startSec == null || c.startSection == startSec),
          );

      // Morning Row 1 exact small sections:
      final seDesign = findCourse('软件课程设计（Ⅰ）', 1);
      expect((seDesign.startSection, seDesign.endSection), (2, 3));
      expect(ScheduleTimeFormat.timeRangeFor(2, 3), '08:50-10:25');

      final seTue = findCourse('软件工程', 2);
      expect((seTue.startSection, seTue.endSection), (2, 3));
      expect(findCourse('软件工程', 4).startSection, 6);

      final mobileWed1 = findCourse('移动互联网业务平台及应用', 3, 1);
      expect((mobileWed1.startSection, mobileWed1.endSection), (1, 3));
      expect(findCourse('移动互联网业务平台及应用', 3, 4).endSection, 5);
      expect(findCourse('移动互联网业务平台及应用', 5, 4).endSection, 5);
      expect(findCourse('移动互联网业务平台及应用', 5, 6).endSection, 7);

      final hciThu = findCourse('人机交互技术', 4);
      expect((hciThu.startSection, hciThu.endSection), (2, 3));
      expect((findCourse('人机交互技术', 1, 6).startSection, findCourse('人机交互技术', 1, 6).endSection), (6, 7));
      expect((findCourse('人机交互技术', 1, 8).startSection, findCourse('人机交互技术', 1, 8).endSection), (8, 10));

      final compFri = findCourse('计算机组成原理', 5);
      expect((compFri.startSection, compFri.endSection), (2, 3));
      expect((findCourse('计算机组成原理', 2).startSection, findCourse('计算机组成原理', 2).endSection), (6, 7));

      // Afternoon Row 4: 机器学习 Tue 08-09 vs 信息技术前沿 Tue 08-10:
      final mlTue = findCourse('机器学习', 2);
      expect((mlTue.startSection, mlTue.endSection), (8, 9));
      final mlThu = findCourse('机器学习', 4);
      expect((mlThu.startSection, mlThu.endSection), (2, 3));
      final itTue = findCourse('信息技术前沿与综合素养', 2);
      expect((itTue.startSection, itTue.endSection), (8, 10));

      // Physical Ed groupName & noon/evening separation:
      final pe = findCourse('体育（Ⅴ）', 2);
      expect((pe.startSection, pe.endSection), (4, 5));
      expect(pe.groupName, '游泳');

      final xingshi = findCourse('形势与政策（Ⅴ）', 2);
      expect((xingshi.startSection, xingshi.endSection), (14, 14));
      expect(ScheduleTimeFormat.timeRangeFor(14, 14), '12:15-14:00');
      expect(ScheduleTimeFormat.formatSectionSummary(14, 14), '中午 第14节');
      expect(xingshi.classroom, '线上');
      expect(xingshi.weekSpec.weeks, {13, 14, 15, 16});

      final meishu = findCourse('中国美术的历史与鉴赏', 2);
      expect((meishu.startSection, meishu.endSection), (11, 13));
      expect(xingshi.overlapsWith(meishu), isFalse);

      // Verify JSON round-trip preserves section 14 without clamping to 13:
      final roundTrip = CourseBlockData.fromJson(xingshi.toJson());
      expect((roundTrip.startSection, roundTrip.endSection), (14, 14));

      // Verify Sunday course & Mao Zedong courses:
      expect((findCourse('中国音乐的历史与鉴赏', 7).startSection, findCourse('中国音乐的历史与鉴赏', 7).endSection), (8, 10));
      expect((findCourse('毛泽东思想和中国特色社会主义理论体系概论', 5, 8).startSection, findCourse('毛泽东思想和中国特色社会主义理论体系概论', 5, 8).endSection), (8, 10));
      expect((findCourse('毛泽东思想和中国特色社会主义理论体系概论', 5, 11).startSection, findCourse('毛泽东思想和中国特色社会主义理论体系概论', 5, 11).endSection), (11, 13));

      // Merging an xskb_print.do result without small sections must NOT widen 02-03 to 01-03 or overwrite 14-14:
      final fakePrint = ScheduleResult(
        semester: '2026-2027-1',
        courses: [
          CourseBlockData(
            id: 'p1',
            name: '软件工程',
            weekday: 2,
            startSection: 1,
            endSection: 3,
            weekSpec: WeekSpec.parse('11-18[周]'),
          ),
          CourseBlockData(
            id: 'p2',
            name: '形势与政策（Ⅴ）',
            weekday: 2,
            startSection: 11,
            endSection: 12,
            weekSpec: WeekSpec.parse('13-16[周]'),
          ),
        ],
      );
      final afterMerge = NjustJwcService.mergeScheduleSources(
        htmlResult: res,
        printResult: fakePrint,
      );
      final seAfter = afterMerge.courses.firstWhere((c) => c.name == '软件工程' && c.weekday == 2);
      expect((seAfter.startSection, seAfter.endSection), (2, 3));
      final xsAfter = afterMerge.courses.firstWhere((c) => c.name == '形势与政策（Ⅴ）');
      expect((xsAfter.startSection, xsAfter.endSection), (14, 14));
    });

    test('fetchSchedule fetches additional #dataList pages when PagingControl reports 共2页', () async {
      const page1Html = '''
      <html><head><title>学期理论课表</title></head><body>
        <form id="Form1" action="/njlgdx/xskb/xskb_list.do" method="post">
          <select name="xnxq01id" id="xnxq01id"><option value="2026-2027-1" selected="selected">2026-2027-1</option></select>
          <table id="kbtable">
            <tr><th></th><th>星期一</th><th>星期二</th><th>星期三</th><th>星期四</th><th>星期五</th><th>星期六</th><th>星期日</th></tr>
            <tr>
              <th>第一大节</th>
              <td><div class="kbcontent">编译原理<br/><font title="老师">王老师</font><br/><font title="周次(节次)">1-16(周)</font></div></td>
              <td></td><td></td><td></td><td></td><td></td><td></td>
            </tr>
          </table>
          <table id="dataList">
            <tr><th>序号</th><th>课程号</th><th>课程名称</th><th>教师</th><th>时间</th><th>学分</th></tr>
            <tr><td>1</td><td>1001</td><td>高等数学</td><td>张老师</td><td>星期二(01-02小节)</td><td>5</td></tr>
          </table>
          <div id="PagingControl1_divOuterClass">
            <input name="pageIndex" type="text" value="1" />
            <span> 共2页&nbsp;11条</span>
          </div>
        </form>
      </body></html>
      ''';

      const page2Html = '''
      <html><head><title>学期理论课表</title></head><body>
        <table id="dataList">
          <tr><th>序号</th><th>课程号</th><th>课程名称</th><th>教师</th><th>时间</th><th>学分</th></tr>
          <tr><td>11</td><td>1011</td><td>编译原理</td><td>王老师</td><td>星期一(02-03小节)</td><td>3.5</td></tr>
        </table>
      </body></html>
      ''';

      String? capturedPageIndex;
      final client = MockClient((req) async {
        if (req.url.path == '/njlgdx/xskb/xskb_list.do') {
          if (req.method == 'POST') {
            final fields = Uri.splitQueryString(req.body);
            capturedPageIndex = fields['pageIndex'];
            if (capturedPageIndex == '2') {
              return http.Response(
                page2Html,
                200,
                headers: {'content-type': 'text/html; charset=utf-8'},
              );
            }
          }
          return http.Response(
            page1Html,
            200,
            headers: {'content-type': 'text/html; charset=utf-8'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final session = NjustSession(client: client);
      final jwc = NjustJwcService(session);
      final res = await jwc.fetchSchedule();
      expect(capturedPageIndex, '2');
      expect(res.courses, hasLength(1));
      expect(res.courses.first.courseCode, '1011');
      expect(res.courses.first.credits, 3.5);
      expect((res.courses.first.startSection, res.courses.first.endSection), (2, 3));
    });

    test('ScheduleXlsParser.parseBiffRows parses NJUST xskb_print.do cells with [周], 讲师, and 球场', () {
      final rows = <List<String>>[
        ['南京理工大学 2026-2027-1 学期课表', '', '', '', '', '', '', ''],
        ['节次', '星期一', '星期二', '星期三', '星期四', '星期五', '星期六', '星期日'],
        [
          '第一大节',
          '软件课程设计\n周涛(教授)\n1[周]\nⅣ-B406',
          '软件工程\n宋巍(教授)\n11-18[周]\nⅣ-A303',
          '移动互联网业务平台及应用\n徐雷(教授)\n12,14-16[周]\nⅣ-A307',
          '',
          '计算机组成原理\n王晓峰(副教授)\n2-5,7-18[周]\nⅣ-C105',
          '',
          '',
        ],
        [
          '第二大节',
          '',
          '体育（Ⅴ）\n童绍刚(副教授)\n4-6,8-19[周]\n二运篮球场',
          '',
          '',
          '',
          '',
          '',
        ],
        [
          '第四大节',
          '',
          '',
          '',
          '',
          '',
          '',
          '中国音乐的历史与鉴赏\n朱苏华(讲师)\n4-5,7-15[周]\nⅣ-A109',
        ],
      ];

      final res = ScheduleXlsParser.parseBiffRows(rows);
      expect(res.semester, '2026-2027-1');
      expect(res.courses, hasLength(6));
      expect(res.courses[0].weekSpec.weeks, {1});
      expect(res.courses[1].weekSpec.weeks, {11, 12, 13, 14, 15, 16, 17, 18});
      expect(res.courses[2].weekSpec.weeks, {12, 14, 15, 16});
      expect(res.courses[4].teacher, '童绍刚(副教授)');
      expect(res.courses[4].classroom, '二运篮球场');
      expect(res.courses[5].teacher, '朱苏华(讲师)');
      expect(res.courses[5].classroom, 'Ⅳ-A109');
    });
  });
}
