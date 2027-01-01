import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

import '../models/degree_plan.dart';
import 'njust_jwc_service.dart';
import 'njust_session.dart';

/// Reads the degree plan that JWC keeps for the signed-in student.
///
/// The list does not say which nature (课程体系) a course has, but it can be
/// filtered by it. Natures differ between majors and years, so they are taken
/// from the page each time.
class DegreePlanService {
  const DegreePlanService(this.session);

  final NjustSession session;

  static final Uri _formUri =
      Uri.parse('https://bkjw.njust.edu.cn/njlgdx/pyfa/zxjh_query_find');
  static final Uri _listUri = _formUri.resolve('pyfa_query');
  static final Uri _auditUri = _formUri.resolve('../xsxj/zxsc.do');

  static const _pageLabel = '培养方案';
  static const _maxPages = 20;

  /// JWC is slow; more requests at once would only make it slower.
  static const _parallel = 3;

  Future<DegreePlan> fetch() async {
    final natures = _parseNatures(
      await _checked(session.getHtml(_formUri, headers: _from(NjustJwcService.xsMainUri))),
    );
    final first = await _page('', 1);
    final courses = <String, PlanCourse>{};
    void add(Iterable<PlanCourse> found) {
      for (final course in found) {
        courses.putIfAbsent(
          '${course.term} ${course.code} ${course.name}',
          () => course,
        );
      }
    }

    for (var i = 0; i < natures.length; i += _parallel) {
      final lists = await Future.wait([
        for (final (:id, :name) in natures.skip(i).take(_parallel))
          _all(id, nature: name),
      ]);
      lists.forEach(add);
    }
    if (courses.length < first.total) add(await _all('', first: first));

    final audit = await _fetchAudit();
    return DegreePlan(
      courses: courses.values.toList()
        ..sort((a, b) => a.term.compareTo(b.term)),
      earnedCredits: audit?.credits,
      degreeGpa: audit?.gpa ?? '',
    );
  }

  Future<List<PlanCourse>> _all(
    String natureId, {
    String nature = '',
    _Page? first,
  }) async {
    final start = first ?? await _page(natureId, 1, nature: nature);
    return [
      ...start.courses,
      for (var page = 2; page <= start.pages && page <= _maxPages; page++)
        ...(await _page(natureId, page, nature: nature)).courses,
    ];
  }

  /// All courses if [natureId] is empty.
  Future<_Page> _page(String natureId, int page, {String nature = ''}) async {
    final html = await _checked(session.postFormHtml(
      _listUri,
      {
        'xnxq': '',
        // The page's own script sends the choice in quotes.
        'kctxs': natureId.isEmpty ? '' : "'$natureId'",
        'kctx': natureId,
        'kcsx': '',
        'pageIndex': '$page',
      },
      headers: _from(_formUri),
    ));
    return _parsePage(html, nature);
  }

  /// JWC's own sums. Nothing else of that page is kept.
  Future<({double? credits, String gpa})?> _fetchAudit() async {
    try {
      final html =
          await _checked(session.getHtml(_auditUri, headers: _from(NjustJwcService.xsMainUri)));
      final values = {
        for (final row in html_parser.parse(html).querySelectorAll('#tab1 tr'))
          if (row.children case [final label, final value])
            _text(label): _text(value),
      };
      return (
        credits: double.tryParse(values['已获课程总学分'] ?? ''),
        gpa: values['目前已修的学位课程的平均学分绩点'] ?? '',
      );
    } on IdsLoginException {
      rethrow;
    } catch (e) {
      session.log.warn('JWC', '学业审查读取失败: ${e.runtimeType}');
      return null;
    }
  }

  Future<String> _checked(Future<String> response) async {
    final html = await response;
    NjustJwcService.assertValidJwcPage(html, pageLabel: _pageLabel);
    return html;
  }

  Map<String, String> _from(Uri uri) =>
      {'Referer': session.resolveTargetUri(uri).toString()};

  static List<({String id, String name})> _parseNatures(String html) {
    final select = html_parser.parse(html).querySelector('select[name="kctx"]');
    if (select == null) throw const FormatException('no list of natures');
    return [
      for (final option in select.querySelectorAll('option'))
        if (option.attributes['value'] case final id? when id.isNotEmpty)
          (id: id, name: _text(option)),
    ];
  }

  static _Page _parsePage(String html, String nature) {
    final document = html_parser.parse(html);
    final [header, ...rows] =
        document.querySelector('#dataList')?.querySelectorAll('tr') ??
            (throw const FormatException('no list of courses'));
    final names = [for (final cell in header.children) _text(cell)];
    int column(String name) {
      final index = names.indexOf(name);
      return index < 0 ? throw FormatException('no column $name') : index;
    }

    final term = column('开课学期');
    final code = column('课程编号');
    final name = column('课程名称');
    final credits = column('学分');
    final attribute = column('课程属性');
    final courses = [
      for (final row in rows)
        if (row.children.length == names.length)
          PlanCourse(
            term: _text(row.children[term]),
            code: _text(row.children[code]),
            name: _text(row.children[name]),
            credits: double.tryParse(_text(row.children[credits])) ?? 0,
            attribute: _text(row.children[attribute]),
            nature: nature,
          ),
    ];
    final count = RegExp(r'共\s*(\d+)\s*页\s*(\d+)\s*条')
        .firstMatch(document.body?.text ?? '');
    return (
      courses: courses,
      pages: int.parse(count?.group(1) ?? '1'),
      total: int.parse(count?.group(2) ?? '${courses.length}'),
    );
  }

  static String _text(Element element) =>
      element.text.replaceAll(RegExp(r'\s+'), ' ').trim();
}

typedef _Page = ({List<PlanCourse> courses, int pages, int total});
