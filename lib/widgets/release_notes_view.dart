import 'package:material_ui/material_ui.dart';

/// Renders the small Markdown subset used in release bodies: `#` headings,
/// `-`/`*` bullets and plain paragraphs.
///
/// The `APK 校验` / checksum section (a heading followed by a fenced code
/// block of SHA-256 hashes) is left out: the app already verifies the
/// download against the published hash, and the hashes are noise to readers.
class ReleaseNotesView extends StatelessWidget {
  const ReleaseNotesView({super.key, required this.markdown});

  final String markdown;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final children = <Widget>[];
    for (final block in parseReleaseNotes(markdown)) {
      if (children.isNotEmpty) {
        children.add(
          SizedBox(height: block.kind == ReleaseNoteKind.heading ? 10 : 4),
        );
      }
      children.add(switch (block.kind) {
        ReleaseNoteKind.heading => Text(
            block.text,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ReleaseNoteKind.bullet => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('•  ', style: textTheme.bodyMedium),
              Expanded(child: Text(block.text, style: textTheme.bodyMedium)),
            ],
          ),
        ReleaseNoteKind.paragraph =>
          Text(block.text, style: textTheme.bodyMedium),
      });
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}

enum ReleaseNoteKind { heading, bullet, paragraph }

typedef ReleaseNoteBlock = ({ReleaseNoteKind kind, String text});

/// Splits a release body into display blocks (see [ReleaseNotesView]).
List<ReleaseNoteBlock> parseReleaseNotes(String markdown) {
  final blocks = <ReleaseNoteBlock>[];
  var inFence = false;
  var skippingSection = false;
  for (final raw in markdown.split(RegExp(r'\r?\n'))) {
    final line = raw.trim();
    if (line.startsWith('```')) {
      inFence = !inFence;
      continue;
    }
    if (inFence || line.isEmpty) continue;

    final heading = RegExp(r'^#{1,6}\s+(.*)$').firstMatch(line);
    if (heading != null) {
      final text = _stripInline(heading.group(1)!);
      skippingSection = _isChecksumHeading(text);
      if (!skippingSection) {
        blocks.add((kind: ReleaseNoteKind.heading, text: text));
      }
      continue;
    }
    if (skippingSection) continue;

    final bullet = RegExp(r'^[-*+]\s+(.*)$').firstMatch(line);
    blocks.add(bullet != null
        ? (kind: ReleaseNoteKind.bullet, text: _stripInline(bullet.group(1)!))
        : (kind: ReleaseNoteKind.paragraph, text: _stripInline(line)));
  }
  return blocks;
}

bool _isChecksumHeading(String text) =>
    text.contains('校验') || text.toUpperCase().contains('SHA-256');

/// Drops inline emphasis/code markers (`**x**`, `__x__`, `` `x` ``).
String _stripInline(String text) => text
    .replaceAllMapped(RegExp(r'(\*\*|__)(.+?)\1'), (m) => m.group(2)!)
    .replaceAllMapped(RegExp(r'`([^`]+)`'), (m) => m.group(1)!)
    .trim();
