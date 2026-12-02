import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/app_scope.dart';
import '../services/gallery_saver_service.dart';
import '../widgets/liquid_glass.dart';

class CampusMapPage extends StatefulWidget {
  const CampusMapPage({super.key});

  @override
  State<CampusMapPage> createState() => _CampusMapPageState();
}

class _CampusMapPageState extends State<CampusMapPage>
    with SingleTickerProviderStateMixin {
  int _campusIndex = 0;
  bool _saving = false;
  final GlobalKey _viewerKey = GlobalKey();
  final TransformationController _transformCtrl = TransformationController();
  late final AnimationController _animCtrl;
  Animation<Matrix4>? _matrixAnim;
  TapDownDetails? _doubleTapDetails;

  static const List<({String name, String fileName, String asset, String subtitle})>
      _campuses = [
    (
      name: '南京校区',
      fileName: 'njust_campus_nanjing_2023.jpg',
      asset: 'assets/maps/campus_nanjing.jpg',
      subtitle: '孝陵卫校区 · 2023年版高清校园导览',
    ),
    (
      name: '江阴校区',
      fileName: 'njust_campus_jiangyin.jpg',
      asset: 'assets/maps/campus_jiangyin.jpg',
      subtitle: '江阴临港校区 · 高清校园导览',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(() {
        if (_matrixAnim != null) {
          _transformCtrl.value = _matrixAnim!.value;
        }
      });
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _transformCtrl.dispose();
    super.dispose();
  }

  void _animateToMatrix(Matrix4 end) {
    _matrixAnim = Matrix4Tween(
      begin: _transformCtrl.value,
      end: end,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
    _animCtrl.forward(from: 0);
  }

  void _handleDoubleTap() {
    final currentScale = _transformCtrl.value.getMaxScaleOnAxis();
    if (currentScale > 1.2) {
      _animateToMatrix(Matrix4.identity());
      return;
    }
    final pos = _doubleTapDetails?.localPosition ?? Offset.zero;
    const scale = 2.8;
    final zoomed = Matrix4.identity()
      ..translateByDouble(-pos.dx * (scale - 1), -pos.dy * (scale - 1), 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
    _animateToMatrix(zoomed);
  }

  void _zoomBy(double factor) {
    final currentScale = _transformCtrl.value.getMaxScaleOnAxis();
    final nextScale = (currentScale * factor).clamp(1.0, 6.0);
    if ((nextScale - 1.0).abs() < 0.05) {
      _animateToMatrix(Matrix4.identity());
      return;
    }
    final box = _viewerKey.currentContext?.findRenderObject() as RenderBox? ??
        (context.findRenderObject() as RenderBox?);
    final center = box != null
        ? Offset(box.size.width / 2, box.size.height / 2)
        : Offset.zero;
    final scenePoint = _transformCtrl.toScene(center);
    final next = Matrix4.identity()
      ..translateByDouble(
        center.dx - scenePoint.dx * nextScale,
        center.dy - scenePoint.dy * nextScale,
        0,
        1,
      )
      ..scaleByDouble(nextScale, nextScale, 1, 1);
    _animateToMatrix(next);
  }

  void _selectCampus(int index) {
    if (_campusIndex == index) return;
    _animCtrl.stop();
    _transformCtrl.value = Matrix4.identity();
    setState(() => _campusIndex = index);
  }

  Future<void> _saveCurrentMap() async {
    if (_saving) return;
    final campus = _campuses[_campusIndex];
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      final data = await rootBundle.load(campus.asset);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      final res = await GallerySaverService.saveImage(
        bytes: bytes,
        fileName: campus.fileName,
      );
      if (!mounted) return;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(content: Text(res.message)));
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('读取地图资源失败: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsVm = AppScope.of(context).settingsViewModel;
    final scheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: settingsVm,
      builder: (context, _) {
        final liquidGlass = settingsVm.settings.liquidGlass;
        final campus = _campuses[_campusIndex];

        return Stack(
          fit: StackFit.expand,
          children: [
            if (liquidGlass) const LiquidGlassBackdrop(),
            Scaffold(
              backgroundColor: liquidGlass ? Colors.transparent : null,
              appBar: AppBar(
                flexibleSpace:
                    liquidGlass ? const LiquidGlassAppBarBackground() : null,
                title: const Text('校园地图'),
                actions: [
                  IconButton(
                    tooltip: '保存地图到相册',
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download_rounded),
                    onPressed: _saving ? null : _saveCurrentMap,
                  ),
                  IconButton(
                    tooltip: '重置视图',
                    icon: const Icon(Icons.fit_screen_outlined),
                    onPressed: () => _animateToMatrix(Matrix4.identity()),
                  ),
                ],
              ),
              body: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                    child: Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<int>(
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment<int>(
                                value: 0,
                                icon: Icon(Icons.location_city_outlined),
                                label: Text('南京校区'),
                              ),
                              ButtonSegment<int>(
                                value: 1,
                                icon: Icon(Icons.apartment_outlined),
                                label: Text('江阴校区'),
                              ),
                            ],
                            selected: {_campusIndex},
                            onSelectionChanged: (sel) =>
                                _selectCampus(sel.first),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${campus.subtitle} · 双指或双击放大细节',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    key: _viewerKey,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: GestureDetector(
                            onDoubleTapDown: (d) => _doubleTapDetails = d,
                            onDoubleTap: _handleDoubleTap,
                            child: InteractiveViewer(
                              transformationController: _transformCtrl,
                              minScale: 1.0,
                              maxScale: 6.0,
                              boundaryMargin: const EdgeInsets.all(48),
                              child: Center(
                                child: Image.asset(
                                  campus.asset,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, _, _) => Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.map_outlined,
                                        size: 56,
                                        color: scheme.outline,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(campus.name),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 16,
                          bottom: 24,
                          child: SafeArea(
                            top: false,
                            child: ValueListenableBuilder<Matrix4>(
                              valueListenable: _transformCtrl,
                              builder: (context, matrix, _) {
                                final scale = matrix.getMaxScaleOnAxis();
                                if (scale <= 1.05) {
                                  return const SizedBox.shrink();
                                }
                                final label = '${scale.toStringAsFixed(1)}x';
                                return IgnorePointer(
                                  child: liquidGlass
                                      ? LiquidGlassSurface(
                                          borderRadius: 16,
                                          blurSigma: 20,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          child: Text(
                                            label,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: scheme.onSurface,
                                            ),
                                          ),
                                        )
                                      : Material(
                                          elevation: 2,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          color: scheme.surfaceContainerHigh,
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
                                            ),
                                            child: Text(
                                              label,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: scheme.onSurface,
                                              ),
                                            ),
                                          ),
                                        ),
                                );
                              },
                            ),
                          ),
                        ),
                        Positioned(
                          right: 16,
                          bottom: 24,
                          child: SafeArea(
                            top: false,
                            child: liquidGlass
                                ? LiquidGlassSurface(
                                    borderRadius: 24,
                                    blurSigma: 22,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 4,
                                    ),
                                    child: _buildZoomControls(scheme),
                                  )
                                : Material(
                                    elevation: 3,
                                    borderRadius: BorderRadius.circular(24),
                                    color: scheme.surfaceContainerHigh,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 4,
                                      ),
                                      child: _buildZoomControls(scheme),
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildZoomControls(ColorScheme scheme) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: '缩小',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.zoom_out_rounded),
          onPressed: () => _zoomBy(0.75),
        ),
        IconButton(
          tooltip: '复位',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.my_location_rounded, size: 19),
          onPressed: () => _animateToMatrix(Matrix4.identity()),
        ),
        IconButton(
          tooltip: '放大',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.zoom_in_rounded),
          onPressed: () => _zoomBy(1.45),
        ),
      ],
    );
  }
}
