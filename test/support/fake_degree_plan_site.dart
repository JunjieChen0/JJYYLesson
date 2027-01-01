import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

typedef PlanRow = ({String code, String name, String nature, String attribute});

PlanRow planRow(
  String code,
  String name, {
  required String nature,
  String attribute = '必修',
}) =>
    (code: code, name: name, nature: nature, attribute: attribute);

/// JWC's plan pages with made-up contents, laid out like the real ones.
class FakeDegreePlanSite {
  static const _pageSize = 20;

  List<PlanRow> courses = [planRow('A1', '甲', nature: '专业教育课')];
  bool isSignedIn = true;
  int auditStatus = 200;
  int listStatus = 200;
  String? listHtml;

  /// The fields of each query for the list.
  final queries = <Map<String, String>>[];

  late final http.Client client = MockClient((request) async {
    final path = request.url.path;
    if (!isSignedIn) return _html('<form id="pwdFromId"></form>');
    if (path.endsWith('/zxjh_query_find')) return _html(_form());
    if (path.endsWith('/pyfa_query')) {
      queries.add(request.bodyFields);
      return _html(listHtml ?? _list(request.bodyFields), listStatus);
    }
    if (path.endsWith('/zxsc.do')) {
      return _html(auditStatus == 200 ? _audit : 'error', auditStatus);
    }
    return _html('not found', 404);
  });

  static http.Response _html(String body, [int status = 200]) => http.Response(
        body,
        status,
        headers: {'content-type': 'text/html;charset=utf-8'},
      );

  List<String> get _natures =>
      {for (final c in courses) if (c.nature.isNotEmpty) c.nature, '进阶课程'}
          .toList();

  String _form() => '''
<html><body><form id="ksapQueryForm" method="post">
<select name="xnxq"><option value="">--请选择--</option></select>
<input type="hidden" id="kctxs" name="kctxs">
<select name="kctx"><option value="">--请选择--</option>
${[for (final (i, n) in _natures.indexed) '<option value="$i">$n</option>'].join()}
</select></form></body></html>''';

  /// Like the real page, this goes by `kctxs`, in quotes, and finds nothing
  /// for an empty pair of quotes.
  String _list(Map<String, String> query) {
    final id = query['kctxs']!;
    final found = id.isEmpty
        ? courses
        : [
            for (final c in courses)
              if (c.nature.isNotEmpty && "'${_natures.indexOf(c.nature)}'" == id)
                c,
          ];
    final page = int.parse(query['pageIndex'] ?? '1');
    final pages = (found.length / _pageSize).ceil().clamp(1, 99);
    return '''
<html><body><table id="dataList"><tr><th>序号</th><th>开课学期</th>
<th>课程编号</th><th>课程名称</th><th>开课单位</th><th>学分</th><th>总学时</th>
<th>考核方式</th><th>课程属性</th><th>是否考试</th><th>操作列</th></tr>
${[
      for (final c in found.skip((page - 1) * _pageSize).take(_pageSize))
        '<tr><td>1</td><td>2025-2026-1</td><td align="left"> ${c.code}</td>'
            '<td>${c.name}</td><td>学院</td><td>2.5</td><td>40</td><td>考试</td>'
            '<td>${c.attribute}</td><td>是</td><td> </td></tr>',
    ].join()}</table><div>共$pages页&nbsp;${found.length}条</div></body></html>''';
  }

  static const _audit = '''
<html><body><table id="tab1">
<tr><td>学号</td><td>student1</td><td>姓名</td><td>测试学生</td></tr>
<tr><td colspan="5">已获专业教育课学分</td><td colspan="4">27.0</td></tr>
<tr><td colspan="5">目前已修的学位课程的平均学分绩点</td><td colspan="4">3.61</td></tr>
<tr><td colspan="5">已获课程总学分</td><td colspan="4">113.1</td></tr>
<tr><td colspan="5">是否有记过以上处分</td><td colspan="4">否</td></tr>
</table></body></html>''';
}
