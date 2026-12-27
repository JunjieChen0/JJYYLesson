import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../app/app_scope.dart';
import '../models/campus_vector_map.dart';
import '../models/course_block_data.dart';
import '../services/gallery_saver_service.dart';
import '../widgets/campus_vector_map_canvas.dart';
import '../widgets/liquid_glass.dart';
import 'empty_classroom_page.dart';
import '../l10n/l10n.dart';
import '../widgets/donate_action_button.dart';

class CampusMapPage extends StatefulWidget {
  const CampusMapPage({
    super.key,
    this.initialBundle,
    this.sportsVenue,
    this.classroom,
    this.classroomInJiangyin = false,
  });

  /// Optional pre-parsed vector map bundle (useful in tests and preloading).
  final CampusVectorBundle? initialBundle;

  /// Where a sports course is held, as the timetable puts it. The map opens on
  /// that place, or shows all sports grounds when it does not know it.
  final String? sportsVenue;

  /// A classroom to open the map on, and the campus it is on.
  final String? classroom;
  final bool classroomInJiangyin;

  @override
  State<CampusMapPage> createState() => _CampusMapPageState();
}

class _CampusMapPageState extends State<CampusMapPage>
    with SingleTickerProviderStateMixin {
  static const String _vectorAssetPath = 'assets/maps/campus_vector_data.json';
  static CampusVectorBundle? _cachedBundle;

  List<({String name, String fileName, String asset, String subtitle})>
      get _rasterFallbacks => [
    (
      name: context.l10n.campusMap0,
      fileName: 'njust_campus_nanjing_2023.jpg',
      asset: 'assets/maps/campus_nanjing.jpg',
      subtitle: context.l10n.campusMap1,
    ),
    (
      name: context.l10n.campusMap2,
      fileName: 'njust_campus_jiangyin.jpg',
      asset: 'assets/maps/campus_jiangyin.jpg',
      subtitle: context.l10n.campusMap3,
    ),
  ];

  final GlobalKey _viewerKey = GlobalKey();
  final GlobalKey _repaintBoundaryKey = GlobalKey();
  final TransformationController _transformCtrl = TransformationController();
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  late final AnimationController _animCtrl;
  Animation<Matrix4>? _matrixAnim;
  TapDownDetails? _doubleTapDetails;

  CampusVectorBundle? _bundle;
  final Map<String, CampusCompiledMap> _compiledCache = {};
  bool _loadingVector = true;
  bool _vectorMode = true;
  bool _saving = false;
  bool _largeLabels = false;

  int _campusIndex = 0;
  bool _onlyMyClassrooms = false;
  CampusPoiCategory? _selectedCategory;
  String? _selectedPoiId;
  String _searchQuery = '';
  bool _showSearchResults = false;

  Size _viewportSize = Size.zero;
  double _fitScale = 1.0;
  String? _fittedCampusId;
  bool _controllerPrimed = false;
  bool _venueShown = false;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    )..addListener(() {
        if (_matrixAnim != null) {
          _transformCtrl.value = _matrixAnim!.value;
        }
      });
    _searchFocus.addListener(() {
      if (mounted) {
        setState(() => _showSearchResults = _searchFocus.hasFocus);
      }
    });
    final preloaded = widget.initialBundle ?? _cachedBundle;
    if (preloaded != null) {
      _bundle = preloaded;
      _loadingVector = false;
    } else {
      _loadVectorBundle();
    }
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _transformCtrl.dispose();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  /// Called while building; does its work once, when the map data is there but
  /// not laid out yet.
  void _showVenue() {
    final venue = widget.sportsVenue ?? widget.classroom;
    final campuses = _bundle?.campuses;
    if (venue == null || campuses == null || campuses.isEmpty || _venueShown) {
      return;
    }
    _venueShown = true;
    if (widget.classroom case final classroom?) {
      final campus =
          (widget.classroomInJiangyin ? 1 : 0).clamp(0, campuses.length - 1);
      final poi = campuses[campus].poiForClassroom(classroom);
      _campusIndex = campus;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (poi != null) {
          _focusOnPoi(poi);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.roomNotOnMap(classroom))),
          );
        }
      });
      return;
    }
    // Both campuses have a gym: take the one the other courses are on.
    final courses = AppScope.of(context).scheduleViewModel.allBaseCourses;
    int coursesOn(int campus) => campuses[campus]
        .matchCoursesByPoi(courses)
        .values
        .fold(0, (sum, list) => sum + list.length);
    final order = [for (var i = 0; i < campuses.length; i++) i]
      ..sort((a, b) => coursesOn(b).compareTo(coursesOn(a)));
    for (final index in order) {
      final poi = campuses[index].poiForClassroom(venue);
      if (poi == null) continue;
      _campusIndex = index;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focusOnPoi(poi);
      });
      return;
    }
    _campusIndex = order.first;
    _selectedCategory = CampusPoiCategory.sports;
  }

  Future<void> _loadVectorBundle() async {
    try {
      final data = await rootBundle.load(_vectorAssetPath);
      final raw = utf8.decode(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      final parsed = CampusVectorBundle.fromJsonString(raw);
      _cachedBundle = parsed;
      if (!mounted) return;
      setState(() {
        _bundle = parsed;
        _loadingVector = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingVector = false;
        _vectorMode = false;
      });
    }
  }

  CampusVectorMap? get _currentVectorMap {
    final campuses = _bundle?.campuses;
    if (campuses == null || campuses.isEmpty) return null;
    final idx = _campusIndex.clamp(0, campuses.length - 1);
    return campuses[idx];
  }

  CampusCompiledMap? _compiledFor(CampusVectorMap map) =>
      _compiledCache.putIfAbsent(map.id, () => CampusCompiledMap.compile(map));

  double _computeFitScale(Size viewport, double contentW, double contentH) {
    if (viewport.isEmpty || contentW <= 0 || contentH <= 0) {
      return 1.0;
    }
    const pad = 16.0;
    final sx = (viewport.width - pad) / contentW;
    final sy = (viewport.height - pad) / contentH;
    return math.min(sx, sy).clamp(0.1, 4.0);
  }

  Matrix4 _fitMatrixFor(Size viewport, double contentW, double contentH) {
    final fit = _computeFitScale(viewport, contentW, contentH);
    _fitScale = fit;
    if (viewport.isEmpty || contentW <= 0 || contentH <= 0) {
      return Matrix4.identity();
    }
    final tx = (viewport.width - contentW * fit) / 2.0;
    final ty = (viewport.height - contentH * fit) / 2.0;
    return Matrix4.identity()
      ..translateByDouble(tx, ty, 0.0, 1.0)
      ..scaleByDouble(fit, fit, fit, 1.0);
  }

  void _ensureInitialFit(Size viewport, CampusVectorMap? map) {
    if (_loadingVector || viewport.isEmpty) return;
    final keyId = _vectorMode && map != null
        ? 'vec_${map.id}'
        : 'ras_$_campusIndex';
    if (_viewportSize == viewport && _fittedCampusId == keyId) return;
    _viewportSize = viewport;
    _fittedCampusId = keyId;
    if (_vectorMode && map != null) {
      _fitScale = _computeFitScale(viewport, map.width, map.height);
    } else {
      _fitScale = 1.0;
    }

    if (!_controllerPrimed) {
      _controllerPrimed = true;
      _transformCtrl.value = (_vectorMode && map != null)
          ? _fitMatrixFor(viewport, map.width, map.height)
          : Matrix4.identity();
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_vectorMode && map != null) {
        _transformCtrl.value = _fitMatrixFor(viewport, map.width, map.height);
      } else {
        _fitScale = 1.0;
        _transformCtrl.value = Matrix4.identity();
      }
    });
  }

  void _animateToMatrix(Matrix4 end) {
    _matrixAnim = Matrix4Tween(
      begin: _transformCtrl.value,
      end: end,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
    _animCtrl.forward(from: 0);
  }

  void _resetView() {
    final map = _currentVectorMap;
    if (_vectorMode && map != null && !_viewportSize.isEmpty) {
      _animateToMatrix(_fitMatrixFor(_viewportSize, map.width, map.height));
    } else {
      _animateToMatrix(Matrix4.identity());
    }
  }

  void _handleDoubleTap() {
    final box = _viewerKey.currentContext?.findRenderObject() as RenderBox?;
    final vpSize = box?.size ?? _viewportSize;
    final currentScale = _transformCtrl.value.getMaxScaleOnAxis();
    final relZoom = _fitScale > 0 ? (currentScale / _fitScale) : currentScale;

    if (relZoom > 2.2) {
      _resetView();
      return;
    }

    final tapPos = _doubleTapDetails?.localPosition ??
        Offset(vpSize.width / 2, vpSize.height / 2);
    final scenePt = _transformCtrl.toScene(tapPos);
    final maxAllowed = _vectorMode ? _fitScale * 12.0 : 6.0;
    final nextScale = (currentScale * 2.4).clamp(_fitScale, maxAllowed);

    final next = Matrix4.identity()
      ..translateByDouble(
        tapPos.dx - scenePt.dx * nextScale,
        tapPos.dy - scenePt.dy * nextScale,
        0.0,
        1.0,
      )
      ..scaleByDouble(nextScale, nextScale, nextScale, 1.0);
    _animateToMatrix(next);
  }

  void _zoomBy(double factor) {
    final box = _viewerKey.currentContext?.findRenderObject() as RenderBox?;
    final vpSize = box?.size ?? _viewportSize;
    final currentScale = _transformCtrl.value.getMaxScaleOnAxis();
    final minScale = _vectorMode ? _fitScale : 1.0;
    final maxScale = _vectorMode ? _fitScale * 12.0 : 6.0;
    final nextScale = (currentScale * factor).clamp(minScale, maxScale);

    if ((nextScale - minScale).abs() < minScale * 0.06 && factor < 1.0) {
      _resetView();
      return;
    }
    final center = Offset(vpSize.width / 2, vpSize.height / 2);
    final scenePt = _transformCtrl.toScene(center);
    final next = Matrix4.identity()
      ..translateByDouble(
        center.dx - scenePt.dx * nextScale,
        center.dy - scenePt.dy * nextScale,
        0.0,
        1.0,
      )
      ..scaleByDouble(nextScale, nextScale, nextScale, 1.0);
    _animateToMatrix(next);
  }

  void _focusOnPoi(CampusPoi poi, {double targetRelZoom = 2.8}) {
    setState(() {
      _selectedPoiId = poi.id;
      _showSearchResults = false;
    });
    _searchFocus.unfocus();

    final box = _viewerKey.currentContext?.findRenderObject() as RenderBox?;
    final vpSize = box?.size ?? _viewportSize;
    if (vpSize.isEmpty) return;

    final currentScale = _transformCtrl.value.getMaxScaleOnAxis();
    final targetScale = math.max(
      currentScale,
      _fitScale * targetRelZoom,
    ).clamp(_fitScale, _fitScale * 12.0);

    // Position slightly above center to leave breathing room for the bottom card.
    final desiredScreen = Offset(vpSize.width / 2, vpSize.height * 0.42);
    final next = Matrix4.identity()
      ..translateByDouble(
        desiredScreen.dx - poi.position.dx * targetScale,
        desiredScreen.dy - poi.position.dy * targetScale,
        0.0,
        1.0,
      )
      ..scaleByDouble(targetScale, targetScale, targetScale, 1.0);
    _animateToMatrix(next);
  }

  void _selectCampus(int index) {
    if (_campusIndex == index) return;
    _animCtrl.stop();
    setState(() {
      _campusIndex = index;
      _selectedPoiId = null;
      _onlyMyClassrooms = false;
      _selectedCategory = null;
      _searchQuery = '';
      _searchCtrl.clear();
      _showSearchResults = false;
      _fittedCampusId = null;
    });
  }

  Future<void> _saveCurrentMap() async {
    if (_saving) return;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    setState(() => _saving = true);
    try {
      Uint8List bytes;
      String fileName;

      if (_vectorMode && _currentVectorMap != null) {
        final boundary = _repaintBoundaryKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
        if (boundary == null) {
          throw StateError(l10n.campusMap4);
        }
        final image = await boundary.toImage(pixelRatio: 3.0);
        final byteData =
            await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData == null) {
          throw StateError(l10n.campusMap5);
        }
        bytes = byteData.buffer.asUint8List();
        fileName = 'njust_${_currentVectorMap!.id}_vector.png';
      } else {
        final fallback = _rasterFallbacks[_campusIndex];
        final data = await rootBundle.load(fallback.asset);
        bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        fileName = fallback.fileName;
      }

      final res = await GallerySaverService.saveImage(
        bytes: bytes,
        fileName: fileName,
      );
      if (!mounted) return;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(content: Text(res.message)));
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(context.l10n.campusMap6(e))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    _showVenue();
    final controller = AppScope.of(context);
    final settingsVm = controller.settingsViewModel;
    final scheduleVm = controller.scheduleViewModel;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: Listenable.merge([settingsVm, scheduleVm]),
      builder: (context, _) {
        final liquidGlass = settingsVm.settings.liquidGlass;
        final vectorMap = _currentVectorMap;
        final fallback = _rasterFallbacks[_campusIndex];

        final matchedCourses = vectorMap != null
            ? vectorMap.matchCoursesByPoi(scheduleVm.allBaseCourses)
            : const <String, List<CourseBlockData>>{};
        final matchedCourseCounts = <String, int>{
          for (final entry in matchedCourses.entries)
            entry.key: entry.value.length,
        };
        final myClassPoiIds = matchedCourses.keys.toSet();

        final activeAllowedIds = (_onlyMyClassrooms && myClassPoiIds.isNotEmpty)
            ? myClassPoiIds
            : null;
        final visiblePois = vectorMap == null
            ? const <CampusPoi>[]
            : vectorMap.searchPois(
                _searchQuery,
                category: _selectedCategory,
                onlyPoiIds: activeAllowedIds,
              );
        final highlightedPoiIds = (_selectedCategory != null ||
                _onlyMyClassrooms ||
                _searchQuery.trim().isNotEmpty)
            ? visiblePois.map((p) => p.id).toSet()
            : null;

        final selectedPoi = vectorMap?.poiById(_selectedPoiId);

        return Stack(
          fit: StackFit.expand,
          children: [
            if (liquidGlass) const LiquidGlassBackdrop(),
            Scaffold(
              backgroundColor: liquidGlass ? Colors.transparent : null,
              appBar: AppBar(
                flexibleSpace:
                    liquidGlass ? const LiquidGlassAppBarBackground() : null,
                title: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(context.l10n.campusMap7),
                ),
                actions: [
                  if (_bundle != null)
                    IconButton(
                      key: const ValueKey('campus_map_mode_btn'),
                      tooltip: _vectorMode ? context.l10n.campusMap8 : context.l10n.campusMap9,
                      icon: Icon(
                        _vectorMode
                            ? Icons.image_outlined
                            : Icons.polyline_rounded,
                      ),
                      onPressed: () {
                        setState(() {
                          _vectorMode = !_vectorMode;
                          _fittedCampusId = null;
                          if (!_vectorMode) _showSearchResults = false;
                        });
                      },
                    ),
                  IconButton(
                    tooltip: _vectorMode ? context.l10n.campusMap10 : context.l10n.campusMap11,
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
                    tooltip: context.l10n.campusMap12,
                    icon: const Icon(Icons.fit_screen_outlined),
                    onPressed: _resetView,
                  ),
                  const DonateActionButton(),
                ],
              ),
              body: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(16, 6, 16, 4),
                    child: Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<int>(
                            showSelectedIcon: false,
                            segments: [
                              ButtonSegment<int>(
                                value: 0,
                                icon: Icon(Icons.location_city_outlined),
                                label: Text(context.l10n.campusMap13),
                              ),
                              ButtonSegment<int>(
                                value: 1,
                                icon: Icon(Icons.apartment_outlined),
                                label: Text(context.l10n.campusMap14),
                              ),
                            ],
                            selected: {_campusIndex},
                            onSelectionChanged: (sel) =>
                                _selectCampus(sel.first),
                          ),
                        ),
                        if (_vectorMode && vectorMap != null) ...[
                          const SizedBox(height: 8),
                          TextField(
                            key: const ValueKey('campus_map_search_field'),
                            controller: _searchCtrl,
                            focusNode: _searchFocus,
                            onChanged: (val) => setState(() {
                              _searchQuery = val;
                              _showSearchResults = true;
                            }),
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration(
                              isDense: true,
                              hintText: context.l10n.campusMap15,
                              prefixIcon: const Icon(Icons.search, size: 19),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear, size: 18),
                                      onPressed: () {
                                        _searchCtrl.clear();
                                        setState(() {
                                          _searchQuery = '';
                                          _showSearchResults = false;
                                        });
                                      },
                                    )
                                  : null,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            height: 36,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              children: [
                                FilterChip(
                                  label: Text(context.l10n.campusMap16),
                                  selected: _selectedCategory == null &&
                                      !_onlyMyClassrooms,
                                  visualDensity: VisualDensity.compact,
                                  onSelected: (_) => setState(() {
                                    _selectedCategory = null;
                                    _onlyMyClassrooms = false;
                                  }),
                                ),
                                if (myClassPoiIds.isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  FilterChip(
                                    avatar: const Icon(
                                      Icons.menu_book_rounded,
                                      size: 15,
                                    ),
                                    label: Text(context.l10n.campusMap17(myClassPoiIds.length)),
                                    selected: _onlyMyClassrooms,
                                    visualDensity: VisualDensity.compact,
                                    onSelected: (v) => setState(() {
                                      _onlyMyClassrooms = v;
                                      if (v) _selectedCategory = null;
                                    }),
                                  ),
                                ],
                                for (final cat in CampusPoiCategory.values) ...[
                                  const SizedBox(width: 6),
                                  FilterChip(
                                    label: Text(cat.label),
                                    selected: _selectedCategory == cat &&
                                        !_onlyMyClassrooms,
                                    visualDensity: VisualDensity.compact,
                                    onSelected: (v) => setState(() {
                                      _onlyMyClassrooms = false;
                                      _selectedCategory = v ? cat : null;
                                    }),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (visiblePois.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            SizedBox(
                              height: 32,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: math.min(visiblePois.length, 14),
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 6),
                                itemBuilder: (context, i) {
                                  final poi = visiblePois[i];
                                  final isSel = poi.id == _selectedPoiId;
                                  final hasClass =
                                      matchedCourseCounts.containsKey(poi.id);
                                  return ActionChip(
                                    avatar: hasClass
                                        ? Icon(
                                            Icons.class_outlined,
                                            size: 14,
                                            color: scheme.primary,
                                          )
                                        : null,
                                    label: Text(
                                      poi.name,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: isSel
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: isSel ? scheme.primary : null,
                                      ),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    backgroundColor: isSel
                                        ? scheme.primaryContainer
                                        : null,
                                    onPressed: () => _focusOnPoi(poi),
                                  );
                                },
                              ),
                            ),
                          ],
                        ] else ...[
                          const SizedBox(height: 6),
                          Text(
                            context.l10n.campusMap18(fallback.subtitle),
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Expanded(
                    key: _viewerKey,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final vpSize = constraints.biggest;
                        _ensureInitialFit(vpSize, vectorMap);

                        return Stack(
                          children: [
                            if (_loadingVector)
                              Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.map_outlined,
                                      size: 40,
                                      color: scheme.primary,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      context.l10n.campusMap19,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              )
                            else if (_vectorMode && vectorMap != null)
                              Positioned.fill(
                                child: GestureDetector(
                                  onDoubleTapDown: (d) =>
                                      _doubleTapDetails = d,
                                  onDoubleTap: _handleDoubleTap,
                                  onTapUp: (details) {
                                    final scenePt = _transformCtrl.toScene(
                                      details.localPosition,
                                    );
                                    final curScale = _transformCtrl.value
                                        .getMaxScaleOnAxis();
                                    final hit = vectorMap.hitTestPoi(
                                      scenePt,
                                      maxMarkerRadius: 28.0 /
                                          (curScale > 0.05 ? curScale : 1.0),
                                      allowedPoiIds: highlightedPoiIds,
                                    );
                                    _searchFocus.unfocus();
                                    setState(() {
                                      _showSearchResults = false;
                                      _selectedPoiId = hit?.id;
                                    });
                                  },
                                  child: InteractiveViewer(
                                    transformationController: _transformCtrl,
                                    constrained: false,
                                    minScale: _fitScale * 0.85,
                                    maxScale: _fitScale * 12.0,
                                    boundaryMargin: const EdgeInsets.all(220),
                                    child: RepaintBoundary(
                                      key: _repaintBoundaryKey,
                                      child: SizedBox(
                                        width: vectorMap.width,
                                        height: vectorMap.height,
                                        child: ValueListenableBuilder<Matrix4>(
                                          valueListenable: _transformCtrl,
                                          builder: (context, matrix, _) {
                                            final curScale =
                                                matrix.getMaxScaleOnAxis();
                                            final safeCanvasScale =
                                                curScale > 0.05
                                                    ? curScale
                                                    : _fitScale;
                                            final relZoom = _fitScale > 0
                                                ? (safeCanvasScale / _fitScale)
                                                : 1.0;
                                            return CustomPaint(
                                              size: Size(
                                                vectorMap.width,
                                                vectorMap.height,
                                              ),
                                              painter: CampusVectorMapPainter(
                                                compiled:
                                                    _compiledFor(vectorMap)!,
                                                zoomScale:
                                                    relZoom.clamp(0.8, 12.0),
                                                canvasScale: safeCanvasScale,
                                                labelScaleMultiplier:
                                                    _largeLabels ? 1.22 : 1.0,
                                                labelFontFamily:
                                                    Theme.of(context)
                                                        .textTheme
                                                        .bodyMedium
                                                        ?.fontFamily,
                                                isDark: isDark,
                                                accentColor: scheme.primary,
                                                selectedPoiId: _selectedPoiId,
                                                activeCategory:
                                                    _selectedCategory,
                                                matchedCourseCounts:
                                                    matchedCourseCounts,
                                                highlightedPoiIds:
                                                    highlightedPoiIds,
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            else
                              Positioned.fill(
                                child: GestureDetector(
                                  onDoubleTapDown: (d) =>
                                      _doubleTapDetails = d,
                                  onDoubleTap: _handleDoubleTap,
                                  child: InteractiveViewer(
                                    transformationController: _transformCtrl,
                                    minScale: 1.0,
                                    maxScale: 6.0,
                                    boundaryMargin: const EdgeInsets.all(48),
                                    child: Center(
                                      child: Image.asset(
                                        fallback.asset,
                                        fit: BoxFit.contain,
                                        errorBuilder: (context, _, _) =>
                                            Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.map_outlined,
                                              size: 56,
                                              color: scheme.outline,
                                            ),
                                            const SizedBox(height: 8),
                                            Text(fallback.name),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                            // Zoom scale badge.
                            Positioned(
                              left: 16,
                              top: 12,
                              child: IgnorePointer(
                                child: ValueListenableBuilder<Matrix4>(
                                  valueListenable: _transformCtrl,
                                  builder: (context, matrix, _) {
                                    final raw = matrix.getMaxScaleOnAxis();
                                    final rel = _fitScale > 0
                                        ? (raw / _fitScale)
                                        : raw;
                                    if (rel <= 1.08) {
                                      return const SizedBox.shrink();
                                    }
                                    final label = '${rel.toStringAsFixed(1)}x';
                                    return DecoratedBox(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        color: scheme.surfaceContainerHigh
                                            .withValues(alpha: 0.94),
                                        border: Border.all(
                                          color: scheme.outlineVariant
                                              .withValues(alpha: 0.5),
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.12),
                                            blurRadius: 6,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        child: Text(
                                          label,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: scheme.onSurface,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),

                            // Zoom +/- controls & large label toggle.
                            Positioned(
                              right: 16,
                              top: 12,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(24),
                                  color: scheme.surfaceContainerHigh
                                      .withValues(alpha: 0.95),
                                  border: Border.all(
                                    color: scheme.outlineVariant
                                        .withValues(alpha: 0.5),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.14),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 2,
                                  ),
                                  child: _buildZoomControls(scheme),
                                ),
                              ),
                            ),

                            // Search results overlay dropdown.
                            if (_vectorMode &&
                                _showSearchResults &&
                                _searchQuery.trim().isNotEmpty &&
                                vectorMap != null)
                              Positioned(
                                left: 16,
                                right: 16,
                                top: 6,
                                child: Material(
                                  elevation: 8,
                                  borderRadius: BorderRadius.circular(16),
                                  color: scheme.surface,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxHeight: 240,
                                    ),
                                    child: visiblePois.isEmpty
                                        ? Padding(
                                            padding: const EdgeInsets.all(16),
                                            child: Text(
                                              context.l10n.campusMap20(_searchQuery),
                                              style: TextStyle(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ),
                                          )
                                        : ListView.separated(
                                            shrinkWrap: true,
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 4,
                                            ),
                                            itemCount: visiblePois.length,
                                            separatorBuilder: (_, _) =>
                                                const Divider(height: 1),
                                            itemBuilder: (context, idx) {
                                              final poi = visiblePois[idx];
                                              final catColor = poi.category
                                                  .accentColor(isDark: isDark);
                                              return ListTile(
                                                dense: true,
                                                leading: Icon(
                                                  poi.category.icon,
                                                  color: catColor,
                                                  size: 20,
                                                ),
                                                title: Text(
                                                  poi.name,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                subtitle: poi.aliases.isNotEmpty
                                                    ? Text(
                                                        context.l10n.campusMap21(poi.aliases.join(' / ')),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      )
                                                    : null,
                                                trailing: const Icon(
                                                  Icons.near_me_outlined,
                                                  size: 18,
                                                ),
                                                onTap: () => _focusOnPoi(poi),
                                              );
                                            },
                                          ),
                                  ),
                                ),
                              ),

                            // Bottom selected landmark card.
                            if (_vectorMode && selectedPoi != null)
                              Positioned(
                                left: 14,
                                right: 14,
                                bottom: 14,
                                child: SafeArea(
                                  top: false,
                                  child: _buildSelectedPoiCard(
                                    context,
                                    poi: selectedPoi,
                                    courses:
                                        matchedCourses[selectedPoi.id] ?? const [],
                                    liquidGlass: liquidGlass,
                                    isDark: isDark,
                                    scheme: scheme,
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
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

  Widget _buildSelectedPoiCard(
    BuildContext context, {
    required CampusPoi poi,
    required List<CourseBlockData> courses,
    required bool liquidGlass,
    required bool isDark,
    required ColorScheme scheme,
  }) {
    final catColor = poi.category.accentColor(isDark: isDark);
    return LiquidGlassCard(
      enabled: liquidGlass,
      borderRadius: 20,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: catColor.withValues(alpha: 0.14),
                  foregroundColor: catColor,
                  child: Icon(poi.category.icon, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        poi.name,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      if (poi.aliases.isNotEmpty)
                        Text(
                          context.l10n.campusMap22(poi.aliases.take(4).join(' / ')),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: catColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    poi.category.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: catColor,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: context.l10n.campusMap23,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () => setState(() => _selectedPoiId = null),
                ),
              ],
            ),
            if (poi.description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                poi.description,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.4,
                    ),
              ),
            ],
            if (courses.isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  context.l10n.campusMap24(courses.map((c) => '${c.name} (${c.classroom})').join('、')),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () => _focusOnPoi(poi, targetRelZoom: 3.6),
                  icon: const Icon(Icons.center_focus_strong_outlined, size: 16),
                  label: Text(context.l10n.campusMap25),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                if (poi.category == CampusPoiCategory.academic) ...[
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => EmptyClassroomPage(
                          initialCampusId: _campusIndex == 1 ? '4y' : '01',
                          isInitialBuilding: (name) =>
                              (_campusIndex == 1 || !name.contains('江阴')) &&
                              _currentVectorMap?.poiForClassroom(name)?.id ==
                                  poi.id,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.meeting_room_outlined, size: 16),
                    label: Text(context.l10n.campusMap26),
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildZoomControls(ColorScheme scheme) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_vectorMode)
          IconButton(
            key: const ValueKey('campus_map_font_btn'),
            tooltip: _largeLabels ? context.l10n.campusMap27 : context.l10n.campusMap28,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.format_size_rounded,
              size: 19,
              color: _largeLabels ? scheme.primary : null,
            ),
            onPressed: () => setState(() => _largeLabels = !_largeLabels),
          ),
        IconButton(
          tooltip: context.l10n.campusMap29,
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.zoom_out_rounded),
          onPressed: () => _zoomBy(0.75),
        ),
        IconButton(
          tooltip: context.l10n.campusMap30,
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.my_location_rounded, size: 19),
          onPressed: _resetView,
        ),
        IconButton(
          tooltip: context.l10n.campusMap31,
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.zoom_in_rounded),
          onPressed: () => _zoomBy(1.45),
        ),
      ],
    );
  }
}
