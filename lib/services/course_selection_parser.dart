import 'package:html/parser.dart' as html_parser;

/// Reads the rows that JWC's selection pages build in their scripts:
///
/// ```js
/// var tmpKc = Array();
/// tmpKc[0] = "2026-2027-2";
/// if("0"=="0"){ tmpKc[5] =70; }else{ tmpKc[5]="0"; }
/// xkkcData[0] = tmpKc;
/// ```
///
/// Anything written in another way is an error, never “no rows”.
class SelectionScript {
  SelectionScript(String html)
      : _script = html_parser
            .parse(html)
            .querySelectorAll('script')
            .map((script) => script.text)
            .where((text) => text.contains('xkkcData'))
            .join('\n');

  final String _script;

  /// Whether the page has the script at all.
  bool get isPresent => _script.isNotEmpty;

  static final RegExp _branch = RegExp(
    r'if\s*\(\s*"([^"]*)"\s*==\s*"([^"]*)"\s*\)\s*\{([^{}]*)\}\s*else\s*\{([^{}]*)\}',
  );

  static const _string = r'"(?:[^"\\]|\\.)*"';

  static final RegExp _cell = RegExp(
    r'tmpKc\[(\d+)\]\s*=\s*((?:' +
        _string +
        r'|-?\d+(?:\.\d+)?)(?:\s*\+\s*' +
        _string +
        r')*)\s*;',
  );

  static final RegExp _part = RegExp('$_string|[^\\s"+]+');

  /// The rows put into the array [name], each with at least [width] cells.
  /// Null if the script is not understood.
  List<List<String>>? rows(String name, {required int width}) {
    if (!RegExp('var\\s+$name\\s*=\\s*(?:new\\s+)?Array\\(\\s*\\)\\s*;')
        .hasMatch(_script)) {
      return null;
    }
    final blocks = RegExp(
      r'var\s+tmpKc\s*=\s*(?:new\s+)?Array\(\s*\)\s*;'
      r'((?:(?!var\s+tmpKc)[\s\S])*?)'
      '$name\\[\\d+\\]\\s*=\\s*tmpKc\\s*;',
    ).allMatches(_script).toList();
    final writes = RegExp('$name\\s*(?:\\[[^\\]]*\\]\\s*=(?!=)|\\.push\\b)')
        .allMatches(_script);
    if (writes.length != blocks.length) return null;

    final rows = [for (final block in blocks) _cells(block.group(1)!)];
    if (rows.any((row) => row == null || row.length < width)) return null;
    return rows.cast<List<String>>();
  }

  static List<String>? _cells(String block) {
    final code = block.replaceAllMapped(
      _branch,
      (match) => match.group(match.group(1) == match.group(2) ? 3 : 4)!,
    );
    final cells = _cell.allMatches(code).toList();
    if ('tmpKc['.allMatches(code).length != cells.length) return null;
    final values = <String>[];
    for (final cell in cells) {
      // In order and without gaps, so that a column cannot be mistaken.
      if (int.parse(cell.group(1)!) != values.length) return null;
      values.add(
        _part.allMatches(cell.group(2)!).map((p) => _unquote(p[0]!)).join(),
      );
    }
    return values;
  }

  static String _unquote(String literal) => literal.startsWith('"')
      ? literal
          .substring(1, literal.length - 1)
          .replaceAllMapped(RegExp(r'\\(.)'), (match) => match.group(1)!)
      : literal;

  /// The message in `if('…'!='')`, which the page pops up instead of a list.
  String get notice => cleanSelectionText(
        RegExp(r"if\s*\(\s*'([^']*)'\s*!=\s*''\s*\)")
            .firstMatch(_script)
            ?.group(1),
      );
}

/// Text without markup and with single spaces.
String cleanSelectionText(String? text) =>
    (html_parser.parseFragment(text ?? '').text ?? '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

/// The lines of a cell, which JWC separates with `<br />`.
List<String> selectionLines(String cell) => [
      for (final line in cell.split(RegExp(r'<br\s*/?>', caseSensitive: false)))
        if (cleanSelectionText(line) case final text when text.isNotEmpty) text,
    ];
