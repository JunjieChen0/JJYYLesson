import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../services/pan_download_service.dart';
import '../services/pdf_preview_service.dart';
import '../services/school_http_client.dart';
import '../widgets/pan_download_bar.dart';
import '../widgets/school_site_widgets.dart';
import '../widgets/student_affairs_widgets.dart';

/// Shows a PDF from a school system inside the app.
class PdfPreviewPage extends StatefulWidget {
  const PdfPreviewPage({
    super.key,
    required this.name,
    required this.createRequest,
    this.downloads,
    this.createPreview,
  });

  final String name;
  final Future<http.Request> Function() createRequest;

  /// Replaced in tests.
  final PanDownloadService? downloads;
  final PdfPreviewService Function()? createPreview;

  @override
  State<PdfPreviewPage> createState() => _PdfPreviewPageState();
}

class _PdfPreviewPageState extends State<PdfPreviewPage> with SiteDownloads {
  late final PdfPreviewService _preview = widget.createPreview?.call() ??
      PdfPreviewService(createClient: createSchoolHttpClient);

  @override
  late final PanDownloadService downloads =
      widget.downloads ??
      PanDownloadService(
        createClient: createSchoolHttpClient,
        acceptsPlainFiles: true,
      );

  PdfFile? _file;
  int _received = 0;
  int? _total;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    _preview.close();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _error = null;
      _received = 0;
      _total = null;
    });
    try {
      final file = await _preview.load(
        createRequest: widget.createRequest,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _received = received;
            _total = total;
          });
        },
      );
      if (mounted) setState(() => _file = file);
    } catch (e) {
      if (mounted) setState(() => _error = describeSiteError(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return XgScaffold(
      title: l10n.pdfTitle,
      actions: [
        IconButton(
          tooltip: l10n.labDownload,
          icon: const Icon(Icons.download_rounded),
          onPressed: () => startDownload(widget.createRequest, widget.name),
        ),
      ],
      bottomBar: buildDownloadBar(context),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_error case final error?) {
      return XgMessage(
        text: error,
        actions: [
          FilledButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(context.l10n.panRetry),
          ),
        ],
      );
    }
    if (_file case final file?) {
      return PdfPagesView(
        pages: file.pages,
        render: (page, width) => _preview.render(file, page, width),
      );
    }
    final total = _total ?? 0;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(value: total > 0 ? _received / total : null),
          const SizedBox(height: 12),
          if (_received > 0) Text(formatFileSize(_received)),
        ],
      ),
    );
  }
}

/// Pages below each other. Two fingers or a double tap zoom in.
class PdfPagesView extends StatefulWidget {
  const PdfPagesView({super.key, required this.pages, required this.render});

  final List<Size> pages;
  final Future<Uint8List> Function(int page, int width) render;

  @override
  State<PdfPagesView> createState() => _PdfPagesViewState();
}

class _PdfPagesViewState extends State<PdfPagesView> {
  static const _gap = 8.0;
  static const _maxScale = 4.0;
  static const _doubleTapScale = 2.5;

  /// Sharper than the screen, so that zooming in shows more.
  static const _sharpness = 1.5;
  static const _maxWidth = 1800;

  final _scroll = ScrollController();
  final _zoom = TransformationController();
  int _fingers = 0;
  Offset _tapped = Offset.zero;

  bool get _isZoomed => _zoom.value.getMaxScaleOnAxis() > 1.01;

  @override
  void initState() {
    super.initState();
    _zoom.addListener(_update);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _zoom.dispose();
    super.dispose();
  }

  /// Whether the list scrolls or the zoomed picture moves.
  bool _listScrolls = true;

  void _update() {
    final listScrolls = _fingers < 2 && !_isZoomed;
    if (listScrolls != _listScrolls) setState(() => _listScrolls = listScrolls);
  }

  void _countFingers(int change) {
    _fingers = math.max(0, _fingers + change);
    _update();
  }

  /// Zoomed in, one finger moves the picture. At its upper and lower edge the
  /// list takes over.
  void _move(ScaleUpdateDetails details) {
    if (details.pointerCount != 1 || !_isZoomed || !_scroll.hasClients) return;
    final scale = _zoom.value.getMaxScaleOnAxis();
    final top = _zoom.value.getTranslation().y;
    final height = _scroll.position.viewportDimension;
    final dy = details.focalPointDelta.dy;
    final isAtEdge =
        dy > 0 ? top >= -0.5 : top <= height * (1 - scale) + 0.5;
    if (!isAtEdge) return;
    _scroll.jumpTo(
      (_scroll.offset - dy / scale)
          .clamp(0.0, _scroll.position.maxScrollExtent),
    );
  }

  void _toggleZoom() {
    if (_isZoomed) {
      _zoom.value = Matrix4.identity();
      return;
    }
    _zoom.value = Matrix4.identity()
      ..translateByDouble(
        _tapped.dx * (1 - _doubleTapScale),
        _tapped.dy * (1 - _doubleTapScale),
        0,
        1,
      )
      ..scaleByDouble(_doubleTapScale, _doubleTapScale, 1, 1);
  }

  Size? _view;

  /// After turning the phone, the zoomed picture could be out of sight.
  void _keepInSight(Size view) {
    final hasChanged = _view != null && _view != view;
    _view = view;
    if (!hasChanged || !_isZoomed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final room = 1 - _zoom.value.getMaxScaleOnAxis();
      final moved = _zoom.value.getTranslation();
      _zoom.value = _zoom.value.clone()
        ..setTranslationRaw(
          moved.x.clamp(view.width * math.min(room, 0), 0),
          moved.y.clamp(view.height * math.min(room, 0), 0),
          0,
        );
    });
  }

  Future<void> _queue = Future.value();

  /// Draws one page at a time and leaves out those that are gone by then, so
  /// that scrolling fast does not hold up the page that is looked at.
  Future<Uint8List?> _draw(
    int page,
    int width,
    bool Function() isWanted,
  ) async {
    final previous = _queue;
    final done = Completer<void>();
    _queue = done.future;
    try {
      await previous;
      return isWanted() ? await widget.render(page, width) : null;
    } finally {
      done.complete();
    }
  }

  double _heightOf(int page, double width) =>
      width * widget.pages[page].height / widget.pages[page].width + _gap;

  /// The page in the middle of the screen.
  int _currentPage(Size view) {
    // Nothing is scrolled while the list is first laid out.
    final isLaidOut = _scroll.hasClients && _scroll.position.hasPixels;
    var rest = (isLaidOut ? _scroll.offset : 0.0) +
        (view.height / 2 - _zoom.value.getTranslation().y) /
            _zoom.value.getMaxScaleOnAxis();
    for (var page = 0; page < widget.pages.length; page++) {
      rest -= _heightOf(page, view.width);
      if (rest < 0) return page;
    }
    return widget.pages.length - 1;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          // For a moment while a window is resized.
          if (width <= 0) return const SizedBox.shrink();
          _keepInSight(constraints.biggest);
          final pixels = math.min(
            _maxWidth,
            (width * MediaQuery.devicePixelRatioOf(context) * _sharpness)
                .round(),
          );
          return Stack(
            children: [
              Listener(
                onPointerDown: (_) => _countFingers(1),
                onPointerUp: (_) => _countFingers(-1),
                onPointerCancel: (_) => _countFingers(-1),
                child: GestureDetector(
                  onDoubleTapDown: (details) => _tapped = details.localPosition,
                  onDoubleTap: _toggleZoom,
                  child: InteractiveViewer(
                    transformationController: _zoom,
                    minScale: 1,
                    maxScale: _maxScale,
                    onInteractionUpdate: _move,
                    child: ListView.builder(
                      controller: _scroll,
                      physics: _listScrolls
                          ? null
                          : const NeverScrollableScrollPhysics(),
                      itemCount: widget.pages.length,
                      itemBuilder: (context, page) => SizedBox(
                        height: _heightOf(page, width),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: _gap),
                          child: _PdfPageView(
                            key: ValueKey(page),
                            render: (isWanted) =>
                                _draw(page, pixels, isWanted),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 16,
                child: IgnorePointer(
                  child: Center(
                    child: ListenableBuilder(
                      listenable: Listenable.merge([_scroll, _zoom]),
                      builder: (context, _) => _PageNumber(
                        context.l10n.pdfPage(
                          _currentPage(constraints.biggest) + 1,
                          widget.pages.length,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      );
}

class _PageNumber extends StatelessWidget {
  const _PageNumber(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.inverseSurface.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: TextStyle(color: scheme.onInverseSurface)),
    );
  }
}

class _PdfPageView extends StatefulWidget {
  const _PdfPageView({super.key, required this.render});

  final Future<Uint8List?> Function(bool Function() isWanted) render;

  @override
  State<_PdfPageView> createState() => _PdfPageViewState();
}

class _PdfPageViewState extends State<_PdfPageView> {
  late final Future<Uint8List?> _image = widget.render(() => mounted);

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Colors.white,
        child: FutureBuilder(
          future: _image,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    context.l10n.pdfUnreadable,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.black87),
                  ),
                ),
              );
            }
            final image = snapshot.data;
            return image == null
                ? const Center(child: CircularProgressIndicator())
                : Image.memory(image, fit: BoxFit.fill, gaplessPlayback: true);
          },
        ),
      );
}
