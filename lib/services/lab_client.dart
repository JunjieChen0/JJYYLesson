import 'package:flutter/foundation.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../l10n/l10n.dart';
import '../models/lab_action_models.dart';
import '../models/lab_models.dart';
import '../models/site_option.dart';
import 'lab_action_pages.dart';
import 'njust_session.dart';
import 'school_site.dart';
import 'school_site_client.dart';

/// Reads the lab course system. It is made of ASP.NET pages: choosing
/// something sends the whole form of the page back.
class LabClient extends SchoolSiteClient {
  LabClient(NjustSession session) : super(session, SchoolSite.lab);

  static const String _tasksPath = 'student/xkkebiao.aspx';
  static const String _gradesPath = 'student/cjlook.aspx';
  static const String _roomsPath = 'gzc_index/List_kfyy2.aspx';

  static const String _termField = 'ddlxq';
  static const String _courseField = 'ddlkc';
  static const String _targetField = '__EVENTTARGET';

  /// The answer to an expired sign-in is a small script that leaves the page.
  static final _leaving = RegExp(
    r'''location(\.href)?\s*=\s*['"][./]*(index|login)\.aspx''',
    caseSensitive: false,
  );

  @override
  bool isSignedOut(HttpFetchResult result) =>
      site.needsSignIn(result.finalUri) ||
      (result.response.body.length < 1000 &&
          _leaving.hasMatch(result.response.body));

  /// The first page's address carries what the others ask for.
  Uri _pageUri(Uri home, String path) => site.root.resolve(path).replace(
        queryParameters: {
          for (final name in ['sid', 'screen'])
            name: ?home.queryParameters[name],
        },
      );

  Future<LabTable<LabTask>> loadTasks({
    LabTable<LabTask>? from,
    String? term,
    String? course,
  }) =>
      _loadTable(_tasksPath, parseTasks, from, term, course);

  /// Every course of the current term.
  Future<List<LabTable<LabTask>>> loadAllTasks() async {
    final first = await loadTasks();
    var tables = [first];
    for (final option in first.courses) {
      if (option.value == first.course) continue;
      final table = await loadTasks(from: tables.last, course: option.value);
      tables = [...tables, table];
    }
    return tables;
  }

  Future<LabTable<LabGrade>> loadGrades({
    LabTable<LabGrade>? from,
    String? term,
    String? course,
  }) =>
      _loadTable(_gradesPath, parseGrades, from, term, course);

  /// Starts at [from] when given, which saves a request, else at a new page.
  Future<LabTable<T>> _loadTable<T>(
    String path,
    LabTable<T> Function(String html) parse,
    LabTable<T>? from,
    String? term,
    String? course,
  ) async {
    Future<LabTable<T>> choose(
      LabTable<T> table,
      String field,
      String value,
    ) async =>
        parse(
          await fetch(
            (home) => _pageUri(home, path),
            form: {...table.form, field: value, _targetField: field},
          ),
        );

    var table = from ?? parse(await fetch((home) => _pageUri(home, path)));
    if (term != null && term != table.term) {
      table = await choose(table, _termField, term);
    }
    if (course != null &&
        course != table.course &&
        table.courses.any((option) => option.value == course)) {
      table = await choose(table, _courseField, course);
    }
    return table;
  }

  Future<SitePage<LabRoom>> loadRooms() => _loadRooms(null);

  Future<SitePage<LabRoom>> _loadRooms(Map<String, String>? form) async {
    final document = html_parser.parse(
      await fetch((_) => site.root.resolve(_roomsPath), form: form),
    );
    final fields = SchoolSiteClient.formOf(document);
    final pager = document.querySelector(r'select[id$="ddlCurrentPage"]');
    final pagerName = pager?.attributes['name'];
    final page = int.tryParse(fields[pagerName] ?? '') ?? 1;
    final pages = pager?.querySelectorAll('option').length ?? 1;
    return SitePage(
      parseRooms(document),
      next: pagerName == null || page >= pages
          ? null
          : () => _loadRooms({
                ...fields,
                pagerName: '${page + 1}',
                _targetField: pagerName,
              }),
    );
  }

  /// The address of the page behind [action], a button in [table].
  Future<Uri> findActionPage(
    LabTable<LabTask> table,
    LabAction action,
  ) async =>
      (await _press(table, action)).finalUri;

  Future<HttpFetchResult> _press(
    LabTable<LabTask> table,
    LabAction action,
  ) async {
    final result = await fetchResult(
      (home) => _pageUri(home, _tasksPath),
      form: {...table.form, ...action.fields},
    );
    // The button did nothing.
    if (isTasksPage(result.finalUri)) throw SchoolSiteException.pageChanged();
    return result;
  }

  Future<LabReport> loadReport(
    LabTable<LabTask> table,
    LabAction action,
  ) async {
    final result = await _press(table, action);
    return LabActionPages.parseReport(result.response.body, result.finalUri);
  }

  Future<LabMessages> loadMessages(
    LabTable<LabTask> table,
    LabAction action,
  ) async {
    final result = await _press(table, action);
    return LabActionPages.parseMessages(result.response.body, result.finalUri);
  }

  Future<LabRating> loadRating(
    LabTable<LabTask> table,
    LabAction action,
  ) async {
    final result = await _press(table, action);
    return LabActionPages.parseRating(result.response.body, result.finalUri);
  }

  /// Sends [rating] with what the student chose, by field.
  Future<void> submitRating(
    LabRating rating,
    Map<String, String> choices,
  ) async {
    final answer = await fetchResult(
      (_) => rating.uri,
      form: {...rating.form, ...choices},
    );
    // Another page has message boxes of its own.
    if (answer.finalUri.path.toLowerCase() == rating.uri.path.toLowerCase()) {
      final body = answer.response.body;
      final messages = LabActionPages.alertsOf(body);
      // Those of the page itself only come with its form.
      if (html_parser.parse(body).querySelector('form') != null) {
        rating.alerts.forEach(messages.remove);
      }
      for (final message in messages) {
        if (!LabActionPages.meansSuccess(message)) {
          throw SchoolSiteException(message);
        }
      }
      if (messages.isNotEmpty) return;
    }
    if (mapEquals(rating.choices, choices) ||
        !await _hasKept(rating.uri, choices)) {
      throw SchoolSiteException(appL10n.labRatingUnconfirmed);
    }
  }

  /// Whether the page now shows everything that was sent.
  Future<bool> _hasKept(Uri uri, Map<String, String> choices) async {
    try {
      final kept = LabActionPages.parseRating(await fetch((_) => uri), uri);
      return mapEquals(kept.choices, choices);
    } catch (_) {
      // The rating was sent, so this must not look like a failed connection.
      return false;
    }
  }

  /// Files are plain addresses on the site.
  Future<http.Request> createDownload(Uri uri) async =>
      http.Request('GET', uri)
        ..headers['Cookie'] = session.cookieJar.cookieHeaderFor(uri);

  bool isTasksPage(Uri uri) =>
      uri.path.toLowerCase() == site.root.resolve(_tasksPath).path;

  Uri get roomsUri => site.root.resolve(_roomsPath);

  static LabTable<T> _parseTable<T>(
    String html,
    T Function(List<Element> cells) parseRow,
    int minCells,
  ) {
    final document = html_parser.parse(html);
    final terms = document.querySelector('select[name="$_termField"]');
    final courses = document.querySelector('select[name="$_courseField"]');
    if (terms == null || courses == null) {
      throw SchoolSiteException.pageChanged();
    }
    List<SiteOption> optionsOf(Element select) => [
          for (final option in select.querySelectorAll('option'))
            SiteOption(
              option.attributes['value'] ?? option.text,
              SchoolSiteClient.textOf(option),
            ),
        ];
    final form = SchoolSiteClient.formOf(document);
    return LabTable(
      terms: optionsOf(terms),
      term: form[_termField] ?? '',
      courses: optionsOf(courses),
      course: form[_courseField] ?? '',
      rows: [
        for (final row in document.querySelectorAll('#gvUser tr').skip(1))
          if (row.children.length >= minCells) parseRow(row.children),
      ],
      form: form,
    );
  }

  @visibleForTesting
  static LabTable<LabTask> parseTasks(String html) =>
      _parseTable(html, _parseTask, 8);

  static LabTask _parseTask(List<Element> cells) {
    String part(Element cell, String id) =>
        SchoolSiteClient.textOf(cell.querySelector('[id\$="$id"]'));
    final due = part(cells[4], '_lbrq');
    String dueOf(String label) =>
        RegExp('$label[:：]\\s*([\\d-]+)').firstMatch(due)?.group(1) ?? '';
    return LabTask(
      name: SchoolSiteClient.textOf(cells[1]),
      hours: SchoolSiteClient.textOf(cells[2]),
      teacher: SchoolSiteClient.textOf(cells[3]),
      time: _linesOf(cells[4].querySelector(r'[id$="_lblsj"]')),
      place: SchoolSiteClient.textOf(cells[5]),
      state: part(cells[6], '_blzt'),
      previewDue: dueOf('预习'),
      reportDue: dueOf('实验'),
      // The reports come first; they are what is needed most.
      actions: [
        for (final cell in [cells[7], cells[6]])
          for (final control in cell.querySelectorAll('input[type="submit"], a'))
            ?_actionOf(control),
      ],
    );
  }

  static LabAction? _actionOf(Element control) {
    if (control.attributes.containsKey('disabled')) return null;
    if (control.localName == 'a') {
      final target = RegExp(r"__doPostBack\('([^']+)'")
          .firstMatch(control.attributes['href'] ?? '')
          ?.group(1);
      return target == null
          ? null
          : LabAction(
              label: SchoolSiteClient.textOf(control),
              fields: {_targetField: target},
            );
    }
    final name = control.attributes['name'];
    final value = control.attributes['value'] ?? '';
    return name == null
        ? null
        : LabAction(label: value.trim(), fields: {name: value});
  }

  /// Text broken by `<br>`, on one line.
  static String _linesOf(Element? element) => [
        for (final node in element?.nodes ?? const <Node>[])
          SchoolSiteClient.textOf(node),
      ].where((text) => text.isNotEmpty).join(' ');

  @visibleForTesting
  static LabTable<LabGrade> parseGrades(String html) =>
      _parseTable(html, _parseGrade, 5);

  static LabGrade _parseGrade(List<Element> cells) {
    // The course name in front spans all rows, so only the first has it.
    final texts = [
      for (final cell in cells.skip(cells.length - 5))
        SchoolSiteClient.textOf(cell),
    ];
    return LabGrade(
      name: texts[0],
      kind: texts[1],
      hours: texts[2],
      teacher: texts[3],
      score: texts[4],
    );
  }

  @visibleForTesting
  static List<LabRoom> parseRooms(Document document) {
    final table = document.querySelector('table.List_T');
    if (table == null) throw SchoolSiteException.pageChanged();
    return [
      for (final row in table.querySelectorAll('tr').skip(1))
        if (row.children.length == 6) _parseRoom(row.children),
    ];
  }

  static LabRoom _parseRoom(List<Element> cells) {
    final link = cells[5].querySelector('a');
    return LabRoom(
      lab: SchoolSiteClient.textOf(cells[1]),
      name: SchoolSiteClient.textOf(cells[2]),
      devices: SchoolSiteClient.textOf(cells[3]),
      until: SchoolSiteClient.textOf(cells[4]),
      state: SchoolSiteClient.textOf(cells[5]),
      isOpen: link != null && !link.attributes.containsKey('disabled'),
    );
  }
}
