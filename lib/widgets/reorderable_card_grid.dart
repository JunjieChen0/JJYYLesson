import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Cards of equal size in columns, read row by row. Holding a card and
/// dragging it moves it; the others make room.
class ReorderableCardGrid extends StatefulWidget {
  const ReorderableCardGrid({
    super.key,
    required this.ids,
    required this.itemExtent,
    required this.itemBuilder,
    required this.onReordered,
    this.anchors = const {},
  });

  final List<String> ids;
  final double itemExtent;
  final Widget Function(BuildContext context, String id) itemBuilder;
  final ValueChanged<List<String>> onReordered;

  /// Keys for the places of single cards. They stay out of [itemBuilder],
  /// whose card shows twice while it is dragged.
  final Map<String, GlobalKey> anchors;

  @override
  State<ReorderableCardGrid> createState() => _ReorderableCardGridState();
}

class _ReorderableCardGridState extends State<ReorderableCardGrid> {
  static const int _columns = 2;
  static const double _spacing = 10;
  static const Duration _moveDuration = Duration(milliseconds: 180);

  /// Near these edges of the page a dragged card scrolls it. The lower one
  /// includes the floating navigation bar.
  static const double _topEdge = 60;
  static const double _bottomEdge = 150;
  static const double _scrollStep = 8;
  static const Duration _scrollTick = Duration(milliseconds: 16);

  late List<String> _ids = widget.ids;
  String? _dragged;
  Offset _pointer = Offset.zero;
  Timer? _autoScroll;

  @override
  void didUpdateWidget(ReorderableCardGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_dragged == null) _ids = widget.ids;
  }

  @override
  void dispose() {
    _autoScroll?.cancel();
    super.dispose();
  }

  void _startDrag(String id) {
    setState(() => _dragged = id);
    _autoScroll = Timer.periodic(_scrollTick, (_) => _scrollNearEdges());
  }

  void _dragTo(Offset pointer) {
    _pointer = pointer;
    final box = context.findRenderObject()! as RenderBox;
    final local = box.globalToLocal(pointer);
    final column =
        (local.dx / (box.size.width / _columns)).floor().clamp(0, _columns - 1);
    final row = (local.dy / (widget.itemExtent + _spacing)).floor();
    final slot = (row * _columns + column).clamp(0, _ids.length - 1);
    final id = _dragged!;
    if (_ids[slot] == id) return;
    setState(() {
      _ids = [
        for (final other in _ids)
          if (other != id) other,
      ]..insert(slot, id);
    });
  }

  void _scrollNearEdges() {
    final scrollable = Scrollable.maybeOf(context);
    if (scrollable == null || _pointer == Offset.zero) return;
    final viewport = scrollable.context.findRenderObject()! as RenderBox;
    final y = viewport.globalToLocal(_pointer).dy;
    final step = y < _topEdge
        ? -_scrollStep
        : y > viewport.size.height - _bottomEdge
            ? _scrollStep
            : 0;
    final position = scrollable.position;
    final target = (position.pixels + step)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (target == position.pixels) return;
    position.jumpTo(target);
    _dragTo(_pointer);
  }

  void _endDrag() {
    _autoScroll?.cancel();
    _pointer = Offset.zero;
    if (!mounted) return;
    setState(() => _dragged = null);
    widget.onReordered(_ids);
  }

  @override
  Widget build(BuildContext context) {
    final rows = (_ids.length / _columns).ceil();
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(
          (constraints.maxWidth - _spacing * (_columns - 1)) / _columns,
          widget.itemExtent,
        );
        return SizedBox(
          height: rows * size.height + (rows - 1) * _spacing,
          child: Stack(
            children: [
              // In a fixed order, so that moving one never rebuilds another.
              for (final id in [..._ids]..sort())
                _buildItem(context, id, _ids.indexOf(id), size),
            ],
          ),
        );
      },
    );
  }

  Widget _buildItem(BuildContext context, String id, int slot, Size size) {
    final card = SizedBox.fromSize(
      size: size,
      child: widget.itemBuilder(context, id),
    );
    return AnimatedPositioned(
      key: ValueKey('slot_$id'),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : _moveDuration,
      curve: Curves.easeOut,
      left: slot % _columns * (size.width + _spacing),
      top: slot ~/ _columns * (size.height + _spacing),
      child: KeyedSubtree(
        key: widget.anchors[id],
        child: LongPressDraggable<String>(
          data: id,
          maxSimultaneousDrags: _dragged == null || _dragged == id ? 1 : 0,
          onDragStarted: () => _startDrag(id),
          onDragUpdate: (details) => _dragTo(details.globalPosition),
          onDragEnd: (_) => _endDrag(),
          feedback: Transform.scale(
            scale: 1.05,
            child: Material(type: MaterialType.transparency, child: card),
          ),
          childWhenDragging: Opacity(opacity: 0.25, child: card),
          child: card,
        ),
      ),
    );
  }
}
