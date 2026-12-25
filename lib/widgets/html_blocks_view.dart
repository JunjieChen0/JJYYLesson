import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../utils/html_blocks.dart';

/// Paragraphs and tables of a school notice, in the app's own style.
class HtmlBlocksView extends StatelessWidget {
  const HtmlBlocksView(this.blocks, {super.key});

  final List<HtmlBlock> blocks;

  @override
  Widget build(BuildContext context) {
    final style =
        Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.6);
    final firstTable = blocks.whereType<HtmlTable>().firstOrNull;
    return SelectionArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final block in blocks)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: switch (block) {
                HtmlParagraph() => _paragraph(block, style),
                HtmlTable() => _TableView(
                    block,
                    showHint: identical(block, firstTable),
                  ),
              },
            ),
        ],
      ),
    );
  }

  static Widget _paragraph(HtmlParagraph block, TextStyle? style) => Text.rich(
        TextSpan(
          children: [
            if (block.indent) const TextSpan(text: '\u3000\u3000'),
            for (final run in block.runs)
              TextSpan(
                text: run.text,
                style: run.bold
                    ? const TextStyle(fontWeight: FontWeight.w600)
                    : null,
              ),
          ],
        ),
        textAlign: switch (block.align) {
          HtmlAlign.start => TextAlign.start,
          HtmlAlign.center => TextAlign.center,
          HtmlAlign.end => TextAlign.end,
        },
        style: style,
      );
}

/// Fills the width, or scrolls sideways when the columns need more.
class _TableView extends StatefulWidget {
  const _TableView(this.table, {required this.showHint});

  final HtmlTable table;

  /// Whether to say that the table scrolls, if it does.
  final bool showHint;

  @override
  State<_TableView> createState() => _TableViewState();
}

class _TableViewState extends State<_TableView> {
  /// Short cells look better centred; sentences do not.
  static const _shortCell = 20;
  static const _minColumnCap = 160.0;

  final _controller = ScrollController();
  bool _scrolls = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _onMetrics(ScrollMetricsNotification notification) {
    final scrolls = notification.metrics.maxScrollExtent > 0;
    if (scrolls != _scrolls) setState(() => _scrolls = scrolls);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) =>
              NotificationListener<ScrollMetricsNotification>(
            onNotification: _onMetrics,
            child: Scrollbar(
              controller: _controller,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _controller,
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.only(bottom: _scrolls ? 8 : 0),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: constraints.maxWidth),
                  child: _buildTable(
                    theme.textTheme.bodyMedium,
                    scheme,
                    math.max(_minColumnCap, constraints.maxWidth * 0.6),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_scrolls && widget.showHint)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              context.l10n.xgTableHint,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
      ],
    );
  }

  Widget _buildTable(TextStyle? style, ColorScheme scheme, double columnCap) {
    final table = widget.table;
    return Table(
      border: TableBorder.all(color: scheme.outlineVariant),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      defaultColumnWidth: MinColumnWidth(
        const IntrinsicColumnWidth(),
        FixedColumnWidth(columnCap),
      ),
      children: [
        for (final (index, row) in table.rows.indexed)
          TableRow(
            decoration: table.hasHeader && index == 0
                ? BoxDecoration(color: scheme.surfaceContainerHighest)
                : null,
            children: [
              for (final text in row)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Text(
                    text,
                    textAlign: text.length <= _shortCell
                        ? TextAlign.center
                        : TextAlign.start,
                    style: table.hasHeader && index == 0
                        ? style?.copyWith(fontWeight: FontWeight.w600)
                        : style,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
