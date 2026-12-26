import 'dart:math' as math;

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import 'html_text.dart';

enum HtmlAlign { start, center, end }

typedef HtmlRun = ({String text, bool bold});

/// A piece of a school notice the app can lay out itself.
sealed class HtmlBlock {
  const HtmlBlock();
}

class HtmlParagraph extends HtmlBlock {
  const HtmlParagraph(this.runs, {required this.align, required this.indent});

  final List<HtmlRun> runs;
  final HtmlAlign align;

  /// Whether the first line starts two characters in.
  final bool indent;
}

/// Cells by row; every row has the same length.
class HtmlTable extends HtmlBlock {
  const HtmlTable(this.rows, {required this.hasHeader});

  final List<List<String>> rows;
  final bool hasHeader;
}

/// The paragraphs and tables of [html] in order. Pictures are left out.
List<HtmlBlock> parseHtmlBlocks(String html) =>
    _blocksOf(html_parser.parseFragment(html), const _Style());

List<HtmlBlock> _blocksOf(dom.Node node, _Style style) =>
    (_BlockParser()..visitChildren(node, style)).finish();

/// What an element hands down to the text inside it.
class _Style {
  const _Style({
    this.align = HtmlAlign.start,
    this.bold = false,
    this.indent = false,
  });

  final HtmlAlign align;
  final bool bold;
  final bool indent;

  static final _align = RegExp(r'(?:^|;)\s*text-align\s*:\s*(\w+)');
  static final _indent = RegExp(r'(?:^|;)\s*text-indent\s*:\s*([\d.]+)');
  static final _weight = RegExp(r'(?:^|;)\s*font-weight\s*:\s*(\w+)');
  static final _heading = RegExp(r'^h[1-6]$');

  _Style inside(dom.Element element) {
    final css = (element.attributes['style'] ?? '').toLowerCase();
    final tag = element.localName ?? '';
    final alignName = _align.firstMatch(css)?.group(1) ??
        element.attributes['align']?.toLowerCase() ??
        (tag == 'center' ? 'center' : null);
    final indentSize = _indent.firstMatch(css)?.group(1);
    final weight = _weight.firstMatch(css)?.group(1);
    return _Style(
      align: switch (alignName) {
        null || 'inherit' => align,
        'center' => HtmlAlign.center,
        'right' || 'end' => HtmlAlign.end,
        _ => HtmlAlign.start,
      },
      bold: switch (weight) {
        null || 'inherit' => bold ||
            const {'b', 'strong', 'th'}.contains(tag) ||
            _heading.hasMatch(tag),
        'bold' || 'bolder' => true,
        _ => (int.tryParse(weight) ?? 400) >= 600,
      },
      indent: indentSize == null
          ? indent
          : (double.tryParse(indentSize) ?? 0) > 0,
    );
  }
}

class _BlockParser {
  final _blocks = <HtmlBlock>[];

  /// The paragraph being read; a null text is a line break.
  final _pieces = <({String? text, bool bold})>[];
  _Style _paragraphStyle = const _Style();

  static const _maxSpan = 100;
  static final _whitespace = RegExp(r'\s');
  static final _leadingBlanks =
      RegExp(r'^\s*?(?:[\u3000\u2003]{2}|[\u00a0\u2002]{4})');

  List<HtmlBlock> finish() {
    _endParagraph();
    return _blocks;
  }

  void visitChildren(dom.Node node, _Style style) {
    for (final child in node.nodes) {
      _visit(child, style);
    }
  }

  void _visit(dom.Node node, _Style style) {
    if (node is dom.Text) {
      if (_pieces.isEmpty) _paragraphStyle = style;
      _pieces.add((text: node.data, bold: style.bold));
      return;
    }
    if (node is! dom.Element) return;
    final tag = node.localName;
    if (htmlHiddenTags.contains(tag)) return;
    if (tag == 'br') {
      if (_pieces.isEmpty) _paragraphStyle = style;
      _pieces.add((text: null, bold: false));
      return;
    }
    final inner = style.inside(node);
    final isBlock = htmlBlockTags.contains(tag) || tag == 'center';
    if (isBlock) _endParagraph();
    if (tag == 'table') {
      _addTable(node, inner);
    } else {
      visitChildren(node, inner);
    }
    if (isBlock) _endParagraph();
  }

  void _endParagraph() {
    final runs = <HtmlRun>[];
    final text = StringBuffer();
    var bold = false;
    var started = false;
    // Whitespace shows only between two characters, a line break winning.
    var gap = '';
    void endRun() {
      if (text.isNotEmpty) runs.add((text: text.toString(), bold: bold));
      text.clear();
    }

    for (final piece in _pieces) {
      if (piece.text == null) {
        gap = '\n';
        continue;
      }
      for (final char in piece.text!.split('')) {
        if (_whitespace.hasMatch(char)) {
          if (gap.isEmpty) gap = ' ';
          continue;
        }
        if (piece.bold != bold) {
          endRun();
          bold = piece.bold;
        }
        if (started) text.write(gap);
        gap = '';
        started = true;
        text.write(char);
      }
    }
    endRun();
    if (runs.isNotEmpty) {
      final align = _paragraphStyle.align;
      _blocks.add(
        HtmlParagraph(
          runs,
          align: align,
          indent: align == HtmlAlign.start &&
              (_paragraphStyle.indent ||
                  _leadingBlanks.hasMatch(
                    _pieces.map((piece) => piece.text ?? '').join(),
                  )),
        ),
      );
    }
    _pieces.clear();
  }

  void _addTable(dom.Element table, _Style style) {
    final rows = <({List<dom.Element> cells, _Style style})>[];
    for (final child in table.children) {
      if (child.localName == 'caption') {
        _addCaption(child, style);
        continue;
      }
      final childStyle = style.inside(child);
      for (final row in child.localName == 'tr' ? [child] : child.children) {
        if (row.localName != 'tr') continue;
        rows.add((
          cells: [
            for (final cell in row.children)
              if (cell.localName == 'td' || cell.localName == 'th') cell,
          ],
          style: child == row ? childStyle : childStyle.inside(row),
        ));
      }
    }
    // One cell per row only frames its content.
    if (rows.every((row) => row.cells.length <= 1)) {
      for (final row in rows) {
        for (final cell in row.cells) {
          visitChildren(cell, row.style.inside(cell));
          _endParagraph();
        }
      }
      return;
    }
    _addGrid(rows);
  }

  void _addGrid(List<({List<dom.Element> cells, _Style style})> source) {
    final columns = source
        .map(
          (row) => row.cells.fold(0, (sum, c) => sum + _span(c, 'colspan')),
        )
        .reduce(math.max);
    var rows = <List<String>>[];
    var hasHeader = false;
    void endTable() {
      if (rows.isNotEmpty) {
        _blocks.add(HtmlTable(rows, hasHeader: hasHeader && rows.length > 1));
      }
      rows = [];
    }

    /// For each column, how many further rows a cell above still covers.
    final covered = List.filled(columns, 0);
    for (final (:cells, :style) in source) {
      if (cells.length == 1 && _span(cells.single, 'colspan') >= columns) {
        endTable();
        covered.fillRange(0, columns, 0);
        _addCaption(cells.single, style);
        continue;
      }
      final row = List.filled(columns, '');
      var allBold = true;
      var column = 0;
      for (final cell in cells) {
        while (column < columns && covered[column] > 0) {
          covered[column++]--;
        }
        if (column >= columns) break;
        final content = _blocksOf(cell, style.inside(cell));
        row[column] = content.map(_plainText).join('\n');
        allBold = allBold && content.every(_isBold);
        final end = math.min(column + _span(cell, 'colspan'), columns);
        for (; column < end; column++) {
          covered[column] = _span(cell, 'rowspan') - 1;
        }
      }
      for (; column < columns; column++) {
        if (covered[column] > 0) covered[column]--;
      }
      if (row.every((text) => text.isEmpty)) continue;
      if (rows.isEmpty) hasHeader = allBold;
      rows.add(row);
    }
    endTable();
  }

  void _addCaption(dom.Element element, _Style style) {
    final centered = _Style(align: HtmlAlign.center, bold: style.bold);
    _blocks.addAll(_blocksOf(element, centered.inside(element)));
  }

  static int _span(dom.Element cell, String name) =>
      (int.tryParse(cell.attributes[name] ?? '') ?? 1).clamp(1, _maxSpan);

  static String _plainText(HtmlBlock block) => switch (block) {
        HtmlParagraph() => block.runs.map((run) => run.text).join(),
        HtmlTable() => block.rows.map((row) => row.join(' ')).join('\n'),
      };

  static bool _isBold(HtmlBlock block) =>
      block is HtmlParagraph && block.runs.every((run) => run.bold);
}
