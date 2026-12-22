import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import '../l10n/l10n.dart';
import '../models/teaching_evaluation.dart';
import 'njust_jwc_service.dart';
import 'njust_session.dart';

/// Runs a read-only request, optionally signing in again when it expired.
typedef EvaluationReader = Future<T> Function<T>(Future<T> Function() action);

Future<T> _readOnce<T>(Future<T> Function() action) => action();

/// Client for the QiangZhi teaching evaluation pages (`xspj_*`).
///
/// Submitting is irreversible, so a POST is sent exactly once and its outcome
/// is always read back from the course list; only reads go through [_read].
class TeachingEvaluationService {
  TeachingEvaluationService(this.session, {this._read = _readOnce});

  final NjustSession session;
  final EvaluationReader _read;

  static final Uri _base = Uri.parse('https://bkjw.njust.edu.cn/njlgdx/xspj/');
  static final Uri findUri = _base.resolve('xspj_find.do');
  static final Uri saveUri = _base.resolve('xspj_save.do');

  static const String _pageLabel = '教学评价';

  static const List<String> _requiredFields = [
    'issubmit',
    'pj09id',
    'pj0502id',
    'xnxq01id',
    'pj02id',
  ];

  Future<EvaluationOverview> fetchOverview() async {
    final doc = await _fetch(findUri, NjustJwcService.xsMainUri);
    final table = _tableWithHeaders(doc, const ['评价分类', '操作']);
    final lists = <({Uri uri, String category})>[];
    var startDate = '';
    var endDate = '';
    for (final cells in table.rows) {
      final links = cells[table.column('操作')].querySelectorAll('a');
      for (final link in links) {
        final listUri = _extractUri(link, 'xspj_list.do');
        if (listUri == null) continue;
        if (startDate.isEmpty) {
          startDate = _cell(table, cells, '开始时间');
          endDate = _cell(table, cells, '结束时间');
        }
        lists.add((uri: listUri, category: _clean(link.text)));
      }
    }
    final pages = await Future.wait([
      for (final list in lists) _fetchTasks(list.uri, list.category),
    ]);
    return EvaluationOverview(
      tasks: [for (final page in pages) ...page.tasks],
      startDate: startDate,
      endDate: endDate,
      incomplete: pages.any((page) => page.incomplete),
    );
  }

  /// Re-reads only the lists that contain [changed].
  Future<EvaluationOverview> refreshLists(
    EvaluationOverview overview,
    List<EvaluationTask> changed,
  ) async {
    final categories = {for (final t in changed) t.listUri: t.categoryName};
    final fresh = Map.fromIterables(
      categories.keys,
      await Future.wait([
        for (final MapEntry(:key, :value) in categories.entries)
          _fetchTasks(key, value),
      ]),
    );
    return overview.withTasks(
      [
        for (final uri in {for (final t in overview.tasks) t.listUri})
          ...fresh[uri]?.tasks ?? overview.tasks.where((t) => t.listUri == uri),
      ],
      incomplete:
          overview.incomplete || fresh.values.any((page) => page.incomplete),
    );
  }

  Future<EvaluationForm> fetchForm(EvaluationTask task) async =>
      _parseForm(await _fetch(task.editUri, task.listUri), task);

  /// Saves (or submits) [form] once and reports what JWC then shows.
  Future<EvaluationSendResult> send(
    EvaluationTask task,
    EvaluationForm form, {
    required bool submit,
  }) async {
    if (form.problem != null) {
      throw StateError('Refusing to send an invalid evaluation form');
    }
    final (:answered, :message) = await _post(task, form, submit: submit);

    try {
      final now = await refreshTask(task);
      if (now == null) {
        return EvaluationSendResult(
          EvaluationSendState.uncertain,
          message: message,
        );
      }
      if (now.status == EvaluationStatus.submitted && submit) {
        return const EvaluationSendResult(EvaluationSendState.confirmed);
      }
      if (!submit && now.status == EvaluationStatus.saved) {
        // The status alone proves nothing when a draft already existed.
        final stored = (task.status == EvaluationStatus.pending &&
                !now.sharesRow) ||
            (await fetchForm(now)).hasSameAnswers(form);
        return EvaluationSendResult(
          stored ? EvaluationSendState.confirmed : EvaluationSendState.uncertain,
          message: message,
        );
      }
      // Without an answer the request may still be on its way.
      return EvaluationSendResult(
        answered ? EvaluationSendState.rejected : EvaluationSendState.uncertain,
        message: message,
      );
    } catch (e) {
      session.log.warn('EVAL', '评教状态查询失败: $e');
      return EvaluationSendResult(
        EvaluationSendState.uncertain,
        message: message,
      );
    }
  }

  /// Current state of [task], or null when JWC no longer lists it.
  Future<EvaluationTask?> refreshTask(EvaluationTask task) async {
    final page = await _fetchTasks(task.listUri, task.categoryName);
    return page.tasks.where((t) => t.id == task.id).firstOrNull;
  }

  /// Submits saved [drafts] in order, stopping at the first one that is not
  /// confirmed. The result list lines up with the start of [drafts].
  Future<List<EvaluationSendResult>> submitDrafts(
    List<EvaluationTask> drafts, {
    void Function(int index)? onProgress,
  }) async {
    final results = <EvaluationSendResult>[];
    for (final (index, task) in drafts.indexed) {
      onProgress?.call(index);
      EvaluationSendResult result;
      try {
        final form = await fetchForm(task);
        result = form.problem == null
            ? await send(task, form, submit: true)
            : EvaluationSendResult.notSent(appL10n.evalDraftIncomplete);
      } catch (e) {
        // [send] reports its own failures, so nothing was posted for this one.
        session.log.warn('EVAL', '读取草稿失败，停止批量提交: $e');
        result = EvaluationSendResult.notSent(appL10n.evalDraftUnreadable);
      }
      results.add(result);
      if (result.state != EvaluationSendState.confirmed) break;
    }
    return results;
  }

  /// Fills every pending sheet of [overview] with the default answers and
  /// saves it as a draft, stopping at the first problem.
  ///
  /// `confirmed` means it reached the end, with the last JWC notice as the
  /// message. Later saves are not read back one by one, so callers must reload
  /// the lists to learn what was stored.
  Future<EvaluationSendResult> saveDefaultDrafts(
    EvaluationOverview overview, {
    void Function(int index, int total)? onProgress,
  }) async {
    final List<EvaluationTask> pending;
    try {
      // Sheets may have been saved elsewhere since the list was loaded.
      pending = (await refreshLists(overview, overview.pending)).pending;
    } catch (e) {
      session.log.warn('EVAL', '刷新评教列表失败，未开始批量填写: $e');
      return EvaluationSendResult.notSent(appL10n.evalFormUnreadable);
    }
    var savingWorks = false;
    var notice = '';
    for (final (index, task) in pending.indexed) {
      onProgress?.call(index, pending.length);
      try {
        final form = await fetchForm(task);
        if (form.answeredCount > 0) continue;
        final filled = form.fillDefault();
        if (filled.problem != null) {
          return EvaluationSendResult.notSent(appL10n.svcEvalFormUnsupported);
        }
        // A shared row does not tell which of its sheets was saved.
        if (savingWorks && !task.sharesRow) {
          final posted = await _post(task, filled, submit: false);
          if (!posted.answered) {
            return EvaluationSendResult(
              EvaluationSendState.uncertain,
              message: posted.message,
            );
          }
          notice = posted.message;
          continue;
        }
        final result = await send(task, filled, submit: false);
        if (result.state != EvaluationSendState.confirmed) return result;
        // Drafts that cannot be read back could never be submitted together.
        if (!savingWorks && !(await fetchForm(task)).hasSameAnswers(filled)) {
          return EvaluationSendResult.notSent(appL10n.evalDraftNotReturned);
        }
        savingWorks = true;
      } catch (e) {
        session.log.warn('EVAL', '读取评价表失败，停止批量填写: $e');
        return EvaluationSendResult.notSent(appL10n.evalFormUnreadable);
      }
    }
    return EvaluationSendResult(EvaluationSendState.confirmed, message: notice);
  }

  /// Sends [form] exactly once. `answered` is false when JWC may or may not
  /// have received it.
  Future<({bool answered, String message})> _post(
    EvaluationTask task,
    EvaluationForm form, {
    required bool submit,
  }) async {
    var answered = false;
    var message = '';
    try {
      final res = await session.postEncodedFormResponse(
        saveUri,
        form.encode(submit: submit),
        headers: {'Referer': session.resolveTargetUri(task.editUri).toString()},
      );
      answered = res.response.statusCode < 300;
      message = _alertMessage(
        NjustSession.decodeResponseBytes(
          res.response.bodyBytes,
          contentType: res.response.headers['content-type'],
        ),
      );
    } catch (e) {
      session.log.warn('EVAL', '评教提交未收到响应，改为查询状态: $e');
    }
    return (answered: answered, message: message);
  }

  Future<dom.Document> _fetch(Uri uri, Uri referer) => _read(() async {
        final html = await session.getHtml(
          uri,
          headers: {'Referer': session.resolveTargetUri(referer).toString()},
        );
        NjustJwcService.assertValidJwcPage(html, pageLabel: _pageLabel);
        return html_parser.parse(html);
      });

  Future<({List<EvaluationTask> tasks, bool incomplete})> _fetchTasks(
    Uri listUri,
    String categoryName,
  ) async {
    final doc = await _fetch(listUri, findUri);
    final table =
        _tableWithHeaders(doc, const ['课程名称', '授课教师', '是否提交', '操作']);
    final tasks = <String, EvaluationTask>{};
    for (final cells in table.rows) {
      final submitted = _cell(table, cells, '是否提交') == '是';
      final saved = _cell(table, cells, '已评') == '是';
      final links = [
        for (final link in cells[table.column('操作')].querySelectorAll('a'))
          if (_extractUri(link, 'xspj_edit.do') case final uri?)
            (uri: uri, isView: _isViewLink(link, uri)),
      ];
      final sharesRow =
          links.map((l) => EvaluationTask.idOf(l.uri)).toSet().length > 1;
      for (final (uri: editUri, :isView) in links) {
        final task = EvaluationTask(
          categoryName: categoryName,
          courseCode: _cell(table, cells, '课程编号'),
          courseName: _cell(table, cells, '课程名称'),
          teacher: _cell(table, cells, '授课教师'),
          scoreText: _cell(table, cells, '总评分'),
          status: (sharesRow ? isView : submitted)
              ? EvaluationStatus.submitted
              : saved
                  ? EvaluationStatus.saved
                  : EvaluationStatus.pending,
          listUri: listUri,
          editUri: editUri,
          sharesRow: sharesRow,
        );
        tasks.putIfAbsent(task.id, () => task);
      }
    }
    final pages = RegExp(r'共\s*(\d+)\s*页').firstMatch(doc.body?.text ?? '');
    return (
      tasks: tasks.values.toList(),
      incomplete: (int.tryParse(pages?.group(1) ?? '') ?? 1) > 1,
    );
  }

  /// Parses the sheet strictly: anything this app would not fill in correctly
  /// is refused, so the student is sent to the JWC page instead.
  static EvaluationForm _parseForm(dom.Document doc, EvaluationTask task) {
    Never unsupported() =>
        throw FormatException(appL10n.svcEvalFormUnsupported);

    final form = doc.querySelector('form#Form1');
    if (form == null ||
        !(form.attributes['action'] ?? '').contains('xspj_save.do')) {
      unsupported();
    }

    final fields = <EvaluationField>[];
    final questions = <String, EvaluationQuestion>{};
    for (final control
        in form.querySelectorAll('input, select, textarea, button')) {
      final type = control.localName == 'input'
          ? (control.attributes['type'] ?? 'text').toLowerCase()
          : control.localName!;
      if (const {'button', 'submit', 'reset', 'image'}.contains(type)) continue;
      final name = control.attributes['name'] ?? '';
      final value = control.attributes['value'] ?? '';
      if (type == 'hidden') {
        if (name.isEmpty) continue;
        fields.add((name: name, value: value, questionId: null));
        if (name == 'pj06xh') {
          questions[value] = _parseQuestion(control, value) ?? unsupported();
        }
      } else if (type == 'radio' && name.startsWith('pj0601id_')) {
        fields.add((
          name: name,
          value: value,
          questionId: name.substring('pj0601id_'.length),
        ));
      } else {
        unsupported();
      }
    }

    String? hidden(String name) =>
        fields.where((f) => f.name == name).firstOrNull?.value;
    final radios = fields.where((f) => f.questionId != null);
    final isSameSheet = EvaluationTask.identityParams.every((p) {
      final actual = hidden(p);
      return actual != null && actual == task.editUri.queryParameters[p];
    });
    if (questions.isEmpty ||
        _requiredFields.any((name) => hidden(name) == null) ||
        !isSameSheet ||
        radios.any((f) => !questions.containsKey(f.questionId))) {
      unsupported();
    }
    return EvaluationForm(fields: fields, questions: questions.values.toList());
  }

  static EvaluationQuestion? _parseQuestion(dom.Element marker, String id) {
    dom.Element? row = marker.parent;
    while (row != null && row.localName != 'tr') {
      row = row.parent;
    }
    if (row == null) return null;
    final options = <EvaluationOption>[];
    int? selected;
    for (final radio in row.querySelectorAll('input[name="pj0601id_$id"]')) {
      final value = radio.attributes['value'] ?? '';
      final score = double.tryParse(
        row
                .querySelector('input[name="pj0601fz_${id}_$value"]')
                ?.attributes['value'] ??
            '',
      );
      final siblings = radio.parentNode!.nodes;
      final next = siblings.indexOf(radio) + 1;
      final label = next < siblings.length ? _clean(siblings[next].text) : '';
      if (value.isEmpty || score == null || label.isEmpty) return null;
      if (radio.attributes.containsKey('checked')) selected = options.length;
      options.add(EvaluationOption(value: value, label: label, score: score));
    }
    if (options.length < 2) return null;
    return EvaluationQuestion(
      id: id,
      title: _clean(marker.parent!.text),
      options: options,
      selected: selected,
    );
  }

  /// Submitted sheets can only be viewed, not edited.
  static bool _isViewLink(dom.Element link, Uri uri) =>
      uri.queryParameters['type'] == 'view' || _clean(link.text).contains('查看');

  /// Rebuilds a JWC link from its query string, so `javascript:openWindow(…)`
  /// and WebVPN-rewritten links resolve to the same campus address.
  static Uri? _extractUri(dom.Element link, String page) {
    final source =
        '${link.attributes['href'] ?? ''} ${link.attributes['onclick'] ?? ''}';
    final query = RegExp('${RegExp.escape(page)}\\?([^\'"\\s]+)')
        .firstMatch(source)
        ?.group(1);
    return query == null ? null : _base.resolve('$page?$query');
  }

  /// First non-empty `alert('…')` of a save response. The sheet itself
  /// contains validation alerts, so it is ignored when shown again.
  static String _alertMessage(String html) {
    if (html.contains('function saveData')) return '';
    return RegExp(r'''alert\(\s*(['"])(.+?)\1\s*\)''')
            .firstMatch(html)
            ?.group(2)
            ?.trim() ??
        '';
  }

  static String _clean(String? text) =>
      (text ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();

  static String _cell(_Table table, List<dom.Element> cells, String header) {
    final index = table.column(header);
    return index < 0 ? '' : _clean(cells[index].text);
  }

  static _Table _tableWithHeaders(dom.Document doc, List<String> required) {
    for (final table in doc.querySelectorAll('table')) {
      final headers =
          table.querySelectorAll('th').map((h) => _clean(h.text)).toList();
      if (!required.every(headers.contains)) continue;
      return _Table(headers, [
        for (final row in table.querySelectorAll('tr'))
          if (row.children.where((c) => c.localName == 'td').toList()
              case final cells when cells.length == headers.length)
            cells,
      ]);
    }
    throw FormatException(appL10n.svcEvalListMissing);
  }
}

class _Table {
  const _Table(this.headers, this.rows);

  final List<String> headers;
  final List<List<dom.Element>> rows;

  int column(String header) => headers.indexOf(header);
}

/// Offline stand-in for demo mode: everything stays in memory.
class DemoTeachingEvaluationService implements TeachingEvaluationService {
  DemoTeachingEvaluationService(this.session);

  @override
  final NjustSession session;

  @override
  EvaluationReader get _read => _readOnce;

  static const _courses = [
    ('06021904', '编译原理', '王老师'),
    ('06020802', '计算机组成原理', '李老师'),
    ('06035801', '机器学习', '张老师'),
  ];
  static const _titles = ['熟悉授课内容，讲解清楚、准确', '作业量适当，有利于巩固所学知识', '鼓励学生质疑，大胆表达思想'];
  static const _labels = ['很符合', '较符合', '一般', '不符合', '极不符合'];

  final Map<String, EvaluationStatus> _statuses = {};
  final Map<String, EvaluationForm> _forms = {};

  @override
  Future<EvaluationOverview> fetchOverview() async => EvaluationOverview(
        tasks: [
          for (final (code, name, teacher) in _courses)
            _task(code, name, teacher),
        ],
      );

  @override
  Future<EvaluationOverview> refreshLists(
    EvaluationOverview overview,
    List<EvaluationTask> changed,
  ) =>
      fetchOverview();

  EvaluationTask _task(String code, String name, String teacher) {
    final editUri = TeachingEvaluationService._base
        .resolve('xspj_edit.do?jx0404id=demo$code');
    final id = EvaluationTask.idOf(editUri);
    return EvaluationTask(
      categoryName: '理论课评教',
      courseCode: code,
      courseName: name,
      teacher: teacher,
      scoreText: _forms[id]?.totalScore.toStringAsFixed(1) ?? '0',
      status: _statuses[id] ?? EvaluationStatus.pending,
      listUri: TeachingEvaluationService.findUri,
      editUri: editUri,
    );
  }

  @override
  Future<EvaluationForm> fetchForm(EvaluationTask task) async =>
      _forms[task.id] ??
      EvaluationForm(
        fields: const [],
        questions: [
          for (final (i, title) in _titles.indexed)
            EvaluationQuestion(
              id: '$i',
              title: title,
              options: [
                for (final (j, label) in _labels.indexed)
                  EvaluationOption(
                    value: '$j',
                    label: label,
                    score: 10.0 - 2 * j,
                  ),
              ],
            ),
        ],
      );

  @override
  Future<EvaluationTask?> refreshTask(EvaluationTask task) async =>
      (await fetchOverview()).tasks.where((t) => t.id == task.id).firstOrNull;

  @override
  Future<EvaluationSendResult> send(
    EvaluationTask task,
    EvaluationForm form, {
    required bool submit,
  }) async {
    _forms[task.id] = form;
    _statuses[task.id] =
        submit ? EvaluationStatus.submitted : EvaluationStatus.saved;
    return const EvaluationSendResult(EvaluationSendState.confirmed);
  }

  @override
  Future<List<EvaluationSendResult>> submitDrafts(
    List<EvaluationTask> drafts, {
    void Function(int index)? onProgress,
  }) async =>
      [
        for (final task in drafts)
          await send(task, await fetchForm(task), submit: true),
      ];

  @override
  Future<EvaluationSendResult> saveDefaultDrafts(
    EvaluationOverview overview, {
    void Function(int index, int total)? onProgress,
  }) async {
    for (final task in overview.pending) {
      await send(task, (await fetchForm(task)).fillDefault(), submit: false);
    }
    return const EvaluationSendResult(EvaluationSendState.confirmed);
  }

  @override
  Future<({bool answered, String message})> _post(
    EvaluationTask task,
    EvaluationForm form, {
    required bool submit,
  }) =>
      throw UnsupportedError('offline demo');

  @override
  Future<dom.Document> _fetch(Uri uri, Uri referer) =>
      throw UnsupportedError('offline demo');

  @override
  Future<({List<EvaluationTask> tasks, bool incomplete})> _fetchTasks(
    Uri listUri,
    String categoryName,
  ) =>
      throw UnsupportedError('offline demo');
}
