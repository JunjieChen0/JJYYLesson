import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

const _blockTags = {
  'p', 'div', 'li', 'tr', 'table', 'ul', 'ol', 'section', 'blockquote', //
  'h1', 'h2', 'h3', 'h4', 'h5', 'h6',
};
const _hiddenTags = {'script', 'style', 'head', 'title'};

/// The readable text of [html], with paragraphs on lines of their own.
String htmlToText(String html) {
  final buffer = StringBuffer();
  void visit(dom.Node node) {
    if (node is dom.Text) {
      buffer.write(node.data.replaceAll(RegExp(r'\s+'), ' '));
      return;
    }
    final tag = node is dom.Element ? node.localName : null;
    if (_hiddenTags.contains(tag)) return;
    if (tag == 'br') buffer.write('\n');
    if (tag == 'td' || tag == 'th') buffer.write(' ');
    if (_blockTags.contains(tag)) buffer.write('\n');
    node.nodes.forEach(visit);
    if (_blockTags.contains(tag)) buffer.write('\n');
  }

  visit(html_parser.parseFragment(html));
  return buffer
      .toString()
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .join('\n');
}

/// Web links in [html] with the text they are shown as.
List<({String text, Uri uri})> htmlLinks(String html) => [
      for (final link in html_parser.parseFragment(html).querySelectorAll('a'))
        if (Uri.tryParse(link.attributes['href']?.trim() ?? '') case final uri?
            when uri.host.isNotEmpty &&
                (uri.isScheme('https') || uri.isScheme('http')))
          (
            text: link.text.trim().isEmpty ? '$uri' : link.text.trim(),
            uri: uri,
          ),
    ];

/// Whether plain text would lose pictures or tables.
bool htmlNeedsLayout(String html) => html_parser
    .parseFragment(html)
    .querySelectorAll('img, table')
    .isNotEmpty;
