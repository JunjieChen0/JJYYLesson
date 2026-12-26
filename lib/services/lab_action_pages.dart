import 'dart:convert';

import 'package:charset/charset.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

import '../models/lab_action_models.dart';
import '../models/site_option.dart';
import 'school_site_client.dart';

/// Reads the pages behind the buttons of a lab.
abstract final class LabActionPages {
  static final _alert = RegExp(r'''alert\(\s*(['"])(.*?)\1''');
  static final _success = RegExp(r'^[^，,。；;：:失不未没无请才]{0,8}成功[！!。.]*$');

  /// Marks something written with an editor. A `<` in a formula or code does
  /// not, not even in `a<b, b>c`: a tag has nothing but attributes inside.
  static final _markup = RegExp(
    '</?(p|br|div|span|b|strong|i|em|u|font|center|pre|blockquote|a|img|hr|'
    'table|tbody|tr|td|th|ul|ol|li|h[1-6])'
    r'''([ \t]+[a-z_][\w:-]*[ \t]*=[ \t]*("[^"]*"|'[^']*'|[^\s"'<>]+))*[ \t]*/?>'''
    r'|&(lt|gt|amp|nbsp|quot|#\d+);',
    caseSensitive: false,
  );

  static LabReport parseReport(String html, Uri uri) {
    if (html.trim().isEmpty) return LabReport(uri: uri, isEmpty: true);
    final document = html_parser.parse(html);
    final question = document.querySelector('#txtYq');
    final score = document.querySelector('#lblxm');
    if (question == null && score == null) {
      throw SchoolSiteException.pageChanged();
    }
    final teacherFiles = <LabFile>[];
    final reports = <LabFile>[];
    final otherFiles = <LabFile>[];
    for (final link in document.querySelectorAll('a[href]')) {
      final file = _fileOf(link, uri);
      if (file == null) continue;
      final list = _isInside(link, const {'lblyx', 'lblxm'})
          ? teacherFiles
          : _rowLabelOf(link).startsWith('其他')
              ? otherFiles
              : reports;
      list.add(file);
    }
    final isReport = question != null;
    return LabReport(
      uri: uri,
      // The preview page has its requirement where the other has the score.
      requirement: isReport ? _written(question) : score!.innerHtml.trim(),
      body: _written(document.querySelector('#txtReportText')),
      state: _textOf(document.querySelector('#lblState'))
          .replaceFirst(RegExp(r'^状态[:：]\s*'), ''),
      score: isReport ? _shownText(score) : '',
      totalScore:
          isReport ? _shownText(document.querySelector('#lblzong')) : '',
      teacherFiles: teacherFiles,
      reports: reports,
      otherFiles: otherFiles,
    );
  }

  static LabMessages parseMessages(String html, Uri uri) {
    final table = html_parser.parse(html).querySelector('#gvUser');
    if (table == null) throw SchoolSiteException.pageChanged();
    // The page numbers below are a table of their own.
    final rows = [
      for (final row in table.querySelectorAll('tr'))
        if (row.parent == table || row.parent?.parent == table) row,
    ];
    // Without messages a single row says so.
    final labels = [
      for (final cell in rows.firstOrNull?.children ?? const <Element>[])
        _textOf(cell),
    ];
    return LabMessages(
      uri: uri,
      items: [
        for (final row in rows.skip(1))
          if (row.children.length == labels.length)
            [
              for (final (index, cell) in row.children.indexed)
                if (_textOf(cell) case final value when value.isNotEmpty)
                  (label: labels[index], value: value),
            ],
      ].where((item) => item.isNotEmpty).toList(),
    );
  }

  static LabRating parseRating(String html, Uri uri) {
    final document = html_parser.parse(html);
    final overall = document.querySelector('#ddlzong');
    final size = document.querySelector('#tbrs');
    final books = document.querySelectorAll('#rbl1 input[type="radio"]');
    final sizeField = size?.attributes['name'];
    final bookField = books.firstOrNull?.attributes['name'];
    if (overall == null || sizeField == null || bookField == null) {
      throw SchoolSiteException.pageChanged();
    }
    final submit = document.querySelector('#btnSubmit');
    final submitField = submit?.attributes['name'];
    final canSubmit =
        submitField != null && !submit!.attributes.containsKey('disabled');
    final items = [
      for (final select in document.querySelectorAll('select'))
        ?_ratingItemOf(select),
    ];
    if (items.isEmpty) throw SchoolSiteException.pageChanged();
    return LabRating(
      uri: uri,
      form: {
        ...SchoolSiteClient.formOf(document),
        for (final area in document.querySelectorAll('textarea'))
          ?area.attributes['name']: area.text,
        if (canSubmit) submitField: submit.attributes['value'] ?? '',
      },
      items: items,
      texts: [
        for (final area in document.querySelectorAll('textarea'))
          if (area.attributes['name'] case final field?)
            LabRatingText(
              field: field,
              label: _rowLabelOf(area),
              text: area.text.trim(),
            ),
      ],
      groupSizeField: sizeField,
      groupSize: size!.attributes['value']?.trim() ?? '',
      bookField: bookField,
      bookOptions: [
        for (final radio in books)
          SiteOption(
            radio.attributes['value'] ?? '',
            _textOf(
              document.querySelector('label[for="${radio.id}"]'),
            ),
          ),
      ],
      book: books
          .where((radio) => radio.attributes.containsKey('checked'))
          .firstOrNull
          ?.attributes['value'],
      canSubmit: canSubmit,
      alerts: alertsOf(html),
    );
  }

  /// The message boxes in the scripts of a page.
  static List<String> alertsOf(String html) =>
      [for (final match in _alert.allMatches(html)) match.group(2)!];

  /// Only plain words such as `提交成功！`. Anything else is for the student to
  /// read.
  static bool meansSuccess(String message) => _success.hasMatch(message.trim());

  static LabRatingItem? _ratingItemOf(Element select) {
    final field = select.attributes['name'];
    if (field == null) return null;
    final options = [
      for (final option in select.querySelectorAll('option'))
        if (RegExp('[☆★]').hasMatch(option.text)) option,
    ];
    if (options.isEmpty) return null;
    return LabRatingItem(
      field: field,
      label: _rowLabelOf(select),
      values: [
        for (final option in options)
          option.attributes['value'] ?? option.text.trim(),
      ],
      stars: options.indexWhere(
            (option) => option.attributes.containsKey('selected'),
          ) +
          1,
    );
  }

  static LabFile? _fileOf(Element link, Uri page) {
    final address = Uri.tryParse(link.attributes['href']!.trim());
    if (address == null) return null;
    final uri = page.resolveUri(address);
    if (uri.scheme != page.scheme ||
        uri.authority != page.authority ||
        !uri.path.toLowerCase().startsWith('/upfiles/') ||
        uri.path.endsWith('/')) {
      return null;
    }
    return LabFile(name: _nameOf(uri), uri: uri);
  }

  static String _nameOf(Uri uri) {
    final name = uri.path.split('/').last;
    try {
      return Uri.decodeComponent(name);
    } on FormatException {
      // Older addresses are not in UTF-8.
      return gbk.decode(
        latin1.encode(Uri.decodeQueryComponent(
          name.replaceAll('+', '%2B'),
          encoding: latin1,
        )),
        allowMalformed: true,
      );
    }
  }

  /// Empty for what the page keeps hidden, such as a score not yet published.
  static String _shownText(Element? element) {
    for (Element? e = element; e != null; e = e.parent) {
      final style = e.attributes['style'] ?? '';
      if (RegExp(r'display\s*:\s*none', caseSensitive: false).hasMatch(style)) {
        return '';
      }
    }
    return _textOf(element);
  }

  static bool _isInside(Element element, Set<String> ids) {
    for (Element? e = element; e != null; e = e.parent) {
      if (ids.contains(e.id)) return true;
    }
    return false;
  }

  /// The first cell of the table row [element] is in.
  static String _rowLabelOf(Element element) {
    Element? row = element.parent;
    while (row != null && row.localName != 'tr') {
      row = row.parent;
    }
    return _textOf(row?.children.firstOrNull);
  }

  /// The HTML in a text field. Typed line breaks count when there is no
  /// formatting.
  static String _written(Element? area) {
    final text = area?.text.trim() ?? '';
    return _markup.hasMatch(text)
        ? text
        : const HtmlEscape(HtmlEscapeMode.element)
            .convert(text)
            .replaceAll('\n', '<br>');
  }

  static String _textOf(Node? node) => SchoolSiteClient.textOf(node);
}
