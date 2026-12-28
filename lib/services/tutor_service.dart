import 'dart:convert';

import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../models/site_option.dart';
import '../models/tutor.dart';
import 'njust_session.dart';
import 'school_site_client.dart';

typedef TutorList = ({int total, SitePage<Tutor> page});

/// Reads the public site of the teachers' personal pages. Nothing of the
/// user's sign-in is sent there.
class TutorService {
  TutorService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static final _query = Tutor.site.replace(
    path: '/_wp3services/generalQuery',
    queryParameters: {'queryObj': 'teacherHome'},
  );
  static const _pageSize = 20;

  /// Asking for everybody at once takes the server too long.
  static const _statsPageSize = 300;
  static const _timeout = Duration(seconds: 20);

  /// What to ask for: colleges, or teachers.
  static const _collegeType = 0;
  static const _teacherType = 1;

  /// Now and then the server answers with the fields of another request.
  static const _attempts = 6;

  /// Without birthplace, party, phone and the like, which it also has.
  static const _fields = [
    'title',
    'cnUrl',
    'career',
    'department',
    'headerPic',
    'exField5',
    'exField6',
    'exField7',
  ];

  /// Whom somebody supervises is written in one of two free fields.
  static const _guidanceFields = ['exField6', 'exField7'];
  static const _guidanceWords = ['导师', '博导', '硕导', '博士生', '硕士生'];
  static const _careerBranches = ['自然科学', '社会科学', '高校'];
  static const _searchFields = [
    'title',
    'department',
    'career',
    'exField5',
    // What they work on; it can be searched but is never returned.
    'exAttribute1',
  ];

  Future<List<SiteOption>>? _colleges;
  Future<TutorStats>? _counting;

  /// The counts, for as long as the app runs.
  static TutorStats? _stats;

  void close() => _client.close();

  Future<List<SiteOption>> loadColleges() async {
    try {
      return await (_colleges ??= _askColleges());
    } catch (_) {
      _colleges = null;
      rethrow;
    }
  }

  Future<List<SiteOption>> _askColleges() async => [
        for (final college in (await _ask(
          type: _collegeType,
          fields: const ['collegeId', 'fullDepartName', 'count'],
          conditions: const [],
          rows: 100,
        ))
            .rows)
          if (college
              case {
                'collegeId': final Object id,
                'fullDepartName': final Object name,
              })
            SiteOption('$id', '$name'),
      ];

  Future<TutorList> load(TutorFilter filter, {int page = 1}) =>
      _load(filter, page, _pageSize);

  Future<TutorList> _load(TutorFilter filter, int page, int size) async {
    final answer = await _ask(
      type: _teacherType,
      fields: _fields,
      conditions: _conditionsOf(filter),
      rows: size,
      page: page,
    );
    return (
      total: answer.total,
      page: SitePage(
        [for (final row in answer.rows) ?Tutor.fromJson(row)],
        next: answer.rows.isEmpty || page * size >= answer.total
            ? null
            : () async => (await _load(filter, page + 1, size)).page,
      ),
    );
  }

  /// Counts all supervisors, which takes several requests the first time.
  Future<TutorStats> loadStats({bool renew = false}) async {
    if (!renew) {
      if (_stats case final stats?) return stats;
    }
    // Whoever left and came back waits for the same answer.
    return _counting ??= _count().whenComplete(() => _counting = null);
  }

  Future<TutorStats> _count() async {
    final colleges = await loadColleges();
    final first = await _load(
      (kind: TutorKind.tutors, collegeId: '', career: '', search: ''),
      1,
      _statsPageSize,
    );
    final tutors = [...first.page.items];
    for (var next = first.page.next; next != null;) {
      final page = await next();
      tutors.addAll(page.items);
      next = page.next;
    }
    return _stats = TutorStats.of(tutors, {
      for (final college in colleges) college.value: college.label,
    });
  }

  Future<TutorProfile> loadProfile(Tutor tutor) async {
    final page = tutor.page;
    if (page == null) return const TutorProfile();
    final answer = await _client.get(page, headers: _headers).timeout(_timeout);
    SchoolSiteClient.checkStatus(answer.statusCode);
    return parseProfile(utf8.decode(answer.bodyBytes, allowMalformed: true));
  }

  static TutorProfile parseProfile(String html) {
    final document = html_parser.parse(html);
    final fields = <({String label, String value})>[];
    for (final item in document.querySelectorAll('li.news')) {
      final title = item.querySelector('span.title')?..remove();
      final label = SchoolSiteClient.textOf(title)
          .replaceAll(RegExp(r'\s*[：:]$'), '');
      final value = SchoolSiteClient.textOf(item);
      if (label.isNotEmpty && value.isNotEmpty) {
        fields.add((label: label, value: value));
      }
    }
    final sections = <({String title, String html})>[];
    for (final heading in document.querySelectorAll('h3.tit')) {
      final content = heading.parent?.parent?.querySelector('.con');
      final title = SchoolSiteClient.textOf(heading.querySelector('.title'));
      if (content == null || title.isEmpty) continue;
      if (SchoolSiteClient.textOf(content).isEmpty) continue;
      sections.add((title: title, html: content.innerHtml));
    }
    return TutorProfile(fields: fields, sections: sections);
  }

  static Map<String, Object> _is(String field, String value) =>
      {'field': field, 'value': value, 'judge': '='};

  static Map<String, Object> _has(String field, String text) =>
      {'field': field, 'value': '%$text%', 'judge': 'like'};

  static List<Map<String, Object>> _conditionsOf(TutorFilter filter) {
    // A percent sign or an underscore would stand for any text.
    final search = filter.search.replaceAll(RegExp('[%_]'), '').trim();
    final words = switch (filter.kind) {
      TutorKind.tutors => _guidanceWords,
      TutorKind.doctoral => const ['博'],
      TutorKind.everyone => const <String>[],
    };
    return [
      _is('language', '1'),
      _is('published', '1'),
      if (words.isNotEmpty)
        {
          'orConditions': [
            for (final field in _guidanceFields)
              for (final word in words) _has(field, word),
          ],
        },
      if (filter.collegeId.isNotEmpty) _is('ownDepartment', filter.collegeId),
      if (filter.career.isNotEmpty)
        {
          'orConditions': [
            _is('career', filter.career),
            // “like” would find a “副研究员” as well.
            for (final branch in _careerBranches)
              _is('career', '${filter.career}（$branch）'),
          ],
        },
      if (search.isNotEmpty)
        {
          'orConditions': [
            for (final field in _searchFields) _has(field, search),
          ],
        },
    ];
  }

  static const _headers = {'User-Agent': NjustSession.desktopUserAgent};

  Future<({int total, List<Map<dynamic, dynamic>> rows})> _ask({
    required int type,
    required List<String> fields,
    required List<Map<String, Object>> conditions,
    required int rows,
    int page = 1,
  }) async {
    for (var attempt = 1; attempt <= _attempts; attempt++) {
      final answer = await _client.post(
        _query,
        headers: _headers,
        body: {
          'siteId': '3',
          'pageIndex': '$page',
          'rows': '$rows',
          'conditions': jsonEncode(conditions),
          if (type == _teacherType)
            'orders': jsonEncode([
              {'field': 'letter', 'type': 'asc'},
            ]),
          'returnInfos': jsonEncode([
            for (final field in fields) {'field': field, 'name': field},
          ]),
          'articleType': '$type',
          'level': '0',
        },
      ).timeout(_timeout);
      SchoolSiteClient.checkStatus(answer.statusCode);
      final Object? json;
      try {
        json = jsonDecode(utf8.decode(answer.bodyBytes));
      } on FormatException {
        throw SchoolSiteException.pageChanged();
      }
      if (json case {'total': final Object count, 'data': final List<dynamic> data}) {
        final total = int.tryParse('$count');
        if (total == null) break;
        final found = data.whereType<Map<dynamic, dynamic>>().toList();
        final isAnswerToThis = data.isEmpty
            ? type != _collegeType
            : fields.every(
                (field) =>
                    // Not everybody has a page.
                    field == 'cnUrl' ||
                    found.any((row) => row.containsKey(field)),
              );
        if (isAnswerToThis) return (total: total, rows: found);
        continue;
      }
      break;
    }
    throw SchoolSiteException.pageChanged();
  }
}
