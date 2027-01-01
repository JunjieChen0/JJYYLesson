import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Answers like CAS and the two school systems, with made-up contents.
class FakeSchoolSites {
  bool casSignedIn = true;

  /// The school's gateway sends everything to its own error page.
  bool isDown = false;
  bool labOpen = false;

  /// Whether the buttons of a lab lead to their pages.
  bool buttonsWork = true;
  bool innovationPassedCas = false;
  bool innovationSawLoginPage = false;
  bool innovationOpen = false;

  /// How often the second step of the innovation sign-in fails first.
  int failingSteps = 0;
  int signIns = 0;
  final requests = <http.Request>[];

  /// Pages by path; anything else is empty.
  final pages = <String, String Function(http.Request request)>{};

  /// Where the site goes after a form was sent to a path.
  final redirects = <String, String>{};

  late final http.Client client = MockClient(_answer);

  Iterable<http.Request> requestsTo(String path) =>
      requests.where((request) => request.url.path == path);

  http.Response _html(String body) => http.Response.bytes(
        utf8.encode(body),
        200,
        headers: {'content-type': 'text/html; charset=utf-8'},
      );

  http.Response _go(String location, {String? cookie}) =>
      http.Response('', 302, headers: {
        'location': location,
        'set-cookie': ?cookie,
      });

  /// Lets a test keep an answer back.
  Future<void> Function(http.Request request)? hold;

  Future<http.Response> _answer(http.Request request) async {
    final response = await _respond(request);
    await hold?.call(request);
    return response;
  }

  Future<http.Response> _respond(http.Request request) async {
    requests.add(request);
    final url = request.url;
    if (url.scheme != 'https') return http.Response('', 400);
    if (url.host == 'error.njust.edu.cn') return _html('<title>出错啦</title>');
    if (isDown && url.host != 'ids.njust.edu.cn') {
      return _go('https://error.njust.edu.cn/errorpage/errorTips502.html');
    }
    return switch (url.host) {
      'ids.njust.edu.cn' => _answerCas(url),
      'syjx.njust.edu.cn' => _answerLab(request),
      'bqw.njust.edu.cn' => _answerInnovation(request),
      _ => http.Response('', 404),
    };
  }

  http.Response _answerCas(Uri url) {
    if (!casSignedIn) return _html('<form id="pwdFromId"></form>');
    signIns++;
    return _go('${url.queryParameters['service']}?ticket=ST-1');
  }

  http.Response _answerLab(http.Request request) {
    final url = request.url;
    if (url.path == '/casLogin.aspx') {
      labOpen = true;
      return _go(
        '/student/xsDefault.aspx?sid=S1&screen=C1&roles=R1',
        cookie: 'ASP.NET_SessionId=lab1; path=/; HttpOnly',
      );
    }
    if (url.path == '/student/xsDefault.aspx') return _html('<html></html>');
    if (!labOpen) {
      return _html(
        "<script language=javascript>alert('请重新登陆');"
        "top.location.href='../../index.aspx';</script>",
      );
    }
    if (url.path == '/student/xkkebiao.aspx' && request.method == 'POST') {
      final form = request.bodyFields;
      final button = [form['__EVENTTARGET'] ?? '', ...form.keys]
          .where((name) => name.startsWith(r'gvUser$'))
          .firstOrNull;
      if (button != null && buttonsWork) {
        return _go('${button.split(r'$').last}.aspx?id=1&sid=S1');
      }
    }
    if (redirects[url.path] case final target? when request.method == 'POST') {
      return _go(target);
    }
    return _html(pages[url.path]?.call(request) ?? '');
  }

  http.Response _answerInnovation(http.Request request) {
    const root = 'http://bqw.njust.edu.cn:81';
    final path = request.url.path;
    if (path == '/About/UnifiedAuthenticationLogin') {
      if (request.method == 'POST') {
        if (!innovationPassedCas ||
            !innovationSawLoginPage ||
            failingSteps-- > 0) {
          return http.Response(jsonEncode({'Success': false}), 200);
        }
        innovationOpen = true;
        return http.Response(
          jsonEncode({
            'Success': true,
            'Data': {'Url': '/System/Home/Index'},
          }),
          200,
        );
      }
      if (request.url.queryParameters['ticket'] != null) {
        innovationPassedCas = true;
        return _go(
          '$root$path',
          cookie: 'ASP.NET_SessionId=bqw1; path=/; HttpOnly',
        );
      }
      return _go('/UnifiedAuthentication.html');
    }
    if (path == '/UnifiedAuthentication.html') return _html('<html></html>');
    if (path == '/CXCY/NJUST') {
      innovationSawLoginPage = true;
      if (innovationOpen) return _go('$root/System/Home/Index');
    }
    if (path.startsWith('/CXCY')) return _html(pages[path]?.call(request) ?? '');
    if (!innovationOpen) return _go('$root/CXCY/');
    return _html(pages[path]?.call(request) ?? '<html></html>');
  }
}
