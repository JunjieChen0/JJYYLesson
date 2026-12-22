import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../models/campus_vector_map.dart';
import '../l10n/l10n.dart';
import '../services/relay_client.dart';

/// Pre-compiled [ui.Path] geometry cache for 60-120fps vector map pan/zoom.
class CampusCompiledMap {
  CampusCompiledMap._({
    required this.map,
    required this.boundaryPath,
    required this.roadFillPath,
    required this.residentialFillPath,
    required this.waterFillPath,
    required this.canalPaths,
    required this.greenFillPath,
    required this.sportsFillPath,
    required this.majorRoadPath,
    required this.campusRoadPath,
    required this.pathRoadPath,
    required this.trailRoadPath,
    required this.buildingsByCategory,
    required this.buildingPathById,
    required this.poiById,
  });

  final CampusVectorMap map;
  final Path boundaryPath;

  /// Road surfaces traced from the official map; even-odd so enclosed blocks stay holes.
  final Path roadFillPath;

  /// Faculty residential blocks (gray on the official map).
  final Path residentialFillPath;
  final Path waterFillPath;
  final List<Path> canalPaths;
  final Path greenFillPath;
  final Path sportsFillPath;
  final Path majorRoadPath;
  final Path campusRoadPath;
  final Path pathRoadPath;
  final Path trailRoadPath;
  final Map<CampusPoiCategory, Path> buildingsByCategory;
  final Map<String, Path> buildingPathById;
  final Map<String, CampusPoi> poiById;

  static CampusCompiledMap compile(CampusVectorMap map) {
    final boundaryPath = Path();
    for (final ring in map.boundaries) {
      _addPolygon(boundaryPath, ring);
    }

    final roadFillPath = Path()..fillType = PathFillType.evenOdd;
    final residentialFillPath = Path();
    final waterFillPath = Path();
    final canalPaths = <Path>[];
    final greenFillPath = Path();
    final sportsFillPath = Path();

    for (final area in map.areas) {
      if (area.kind == 'road') {
        _addPolygon(roadFillPath, area.points);
      } else if (area.kind == 'residential') {
        _addPolygon(residentialFillPath, area.points);
      } else if (area.kind == 'canal') {
        final p = Path();
        _addPolyline(p, area.points);
        canalPaths.add(p);
      } else if (area.kind == 'water') {
        _addPolygon(waterFillPath, area.points);
      } else if (area.kind == 'sports') {
        _addPolygon(sportsFillPath, area.points);
      } else {
        _addPolygon(greenFillPath, area.points);
      }
    }

    final majorRoadPath = Path();
    final campusRoadPath = Path();
    final pathRoadPath = Path();
    final trailRoadPath = Path();
    for (final road in map.roads) {
      if (road.kind == 'major') {
        _addPolyline(majorRoadPath, road.points);
      } else if (road.kind == 'trail') {
        _addPolyline(trailRoadPath, road.points);
      } else if (road.kind == 'path') {
        _addPolyline(pathRoadPath, road.points);
      } else {
        _addPolyline(campusRoadPath, road.points);
      }
    }

    final buildingsByCategory = <CampusPoiCategory, Path>{
      for (final c in CampusPoiCategory.values) c: Path(),
    };
    final buildingPathById = <String, Path>{};
    for (final b in map.buildings) {
      final p = Path();
      _addPolygon(p, b.points);
      buildingPathById[b.id] = p;
      _addPolygon(buildingsByCategory[b.category]!, b.points);
    }

    final poiById = <String, CampusPoi>{
      for (final p in map.pois) p.id: p,
    };

    return CampusCompiledMap._(
      map: map,
      boundaryPath: boundaryPath,
      roadFillPath: roadFillPath,
      residentialFillPath: residentialFillPath,
      waterFillPath: waterFillPath,
      canalPaths: canalPaths,
      greenFillPath: greenFillPath,
      sportsFillPath: sportsFillPath,
      majorRoadPath: majorRoadPath,
      campusRoadPath: campusRoadPath,
      pathRoadPath: pathRoadPath,
      trailRoadPath: trailRoadPath,
      buildingsByCategory: buildingsByCategory,
      buildingPathById: buildingPathById,
      poiById: poiById,
    );
  }

  static void _addPolygon(Path path, List<Offset> pts) {
    if (pts.length < 3) return;
    path.moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    path.close();
  }

  static void _addPolyline(Path path, List<Offset> pts) {
    if (pts.length < 2) return;
    path.moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
  }
}

/// Hardware-accelerated vector GIS campus map renderer with screen-space LOD labels.
class CampusVectorMapPainter extends CustomPainter {
  CampusVectorMapPainter({
    required this.compiled,
    required this.zoomScale,
    required this.isDark,
    required this.accentColor,
    this.canvasScale = 1.0,
    this.labelScaleMultiplier = 1.0,
    this.labelFontFamily,
    this.selectedPoiId,
    this.activeCategory,
    this.matchedCourseCounts = const {},
    this.highlightedPoiIds,
  });

  final CampusCompiledMap compiled;
  final double zoomScale;
  final double canvasScale;
  final double labelScaleMultiplier;
  final String? labelFontFamily;
  final bool isDark;
  final Color accentColor;
  final String? selectedPoiId;
  final CampusPoiCategory? activeCategory;
  final Map<String, int> matchedCourseCounts;
  final Set<String>? highlightedPoiIds;

  @override
  void paint(Canvas canvas, Size size) {
    final map = compiled.map;
    final worldRect = Offset.zero & size;
    final effectiveCanvasScale = canvasScale.clamp(0.08, 40.0);
    final invScreenScale = 1.0 / effectiveCanvasScale;
    final hairlineFactor = 1.0 / math.sqrt(zoomScale.clamp(1.0, 12.0));

    // 1. Base terrain backdrop.
    canvas.drawRect(
      worldRect,
      Paint()
        ..color = isDark
            ? const Color(0xFF0E1624)
            : const Color(0xFFF3F6FA),
    );

    // Subtle engineering grid lines.
    final gridPaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.03)
          : const Color(0xFF64748B).withValues(alpha: 0.06)
      ..strokeWidth = 0.8 * hairlineFactor;
    const gridStep = 80.0;
    for (var x = gridStep; x < size.width; x += gridStep) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = gridStep; y < size.height; y += gridStep) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // 2. Campus outer grounds.
    canvas.drawPath(
      compiled.boundaryPath,
      Paint()
        ..color = isDark
            ? const Color(0xFF152235)
            : const Color(0xFFEAF0F6),
    );
    canvas.drawPath(
      compiled.boundaryPath,
      Paint()
        ..color = accentColor.withValues(alpha: isDark ? 0.35 : 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * hairlineFactor,
    );

    // 2b. Road surfaces (filled shapes on the official map).
    canvas.drawPath(
      compiled.roadFillPath,
      Paint()
        ..color = isDark ? const Color(0xFF223045) : const Color(0xFFFFFFFF),
    );
    canvas.drawPath(
      compiled.roadFillPath,
      Paint()
        ..color = isDark ? const Color(0xFF0B111B) : const Color(0xFFCBD5E1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8 * hairlineFactor,
    );

    // 2c. Residential blocks.
    canvas.drawPath(
      compiled.residentialFillPath,
      Paint()
        ..color = isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
    );

    // 3. Green spaces & parks.
    canvas.drawPath(
      compiled.greenFillPath,
      Paint()
        ..color = isDark
            ? const Color(0xFF17362B)
            : const Color(0xFFD5EEDB),
    );

    // 4. Sports fields & stadiums.
    canvas.drawPath(
      compiled.sportsFillPath,
      Paint()
        ..color = isDark
            ? const Color(0xFF134E4A)
            : const Color(0xFFBCEBD6),
    );
    canvas.drawPath(
      compiled.sportsFillPath,
      Paint()
        ..color = isDark
            ? const Color(0xFF34D399).withValues(alpha: 0.35)
            : const Color(0xFF059669).withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * hairlineFactor,
    );

    // 5. Lakes & canals.
    final waterPaint = Paint()
      ..color = isDark
          ? const Color(0xFF163D5C)
          : const Color(0xFFBAE6FD);
    canvas.drawPath(compiled.waterFillPath, waterPaint);
    canvas.drawPath(
      compiled.waterFillPath,
      Paint()
        ..color = isDark
            ? const Color(0xFF38BDF8).withValues(alpha: 0.38)
            : const Color(0xFF0284C7).withValues(alpha: 0.32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * hairlineFactor,
    );
    final canalPaint = Paint()
      ..color = waterPaint.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final c in compiled.canalPaths) {
      canvas.drawPath(c, canalPaint);
    }

    // 6. Cased road network.
    _drawRoadLayer(
      canvas,
      compiled.majorRoadPath,
      casingWidth: 10.5,
      innerWidth: 7.5,
      casingColor: isDark ? const Color(0xFF0B111B) : const Color(0xFFCBD5E1),
      innerColor: isDark ? const Color(0xFF2B3B52) : const Color(0xFFFFFFFF),
    );
    _drawRoadLayer(
      canvas,
      compiled.campusRoadPath,
      casingWidth: 6.4,
      innerWidth: 4.4,
      casingColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFD8E1EC),
      innerColor: isDark ? const Color(0xFF223045) : const Color(0xFFFDFEFF),
    );
    canvas.drawPath(
      compiled.pathRoadPath,
      Paint()
        ..color = isDark
            ? Colors.white.withValues(alpha: 0.10)
            : const Color(0xFF94A3B8).withValues(alpha: 0.36)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
    _drawDashedPath(
      canvas,
      compiled.trailRoadPath,
      Paint()
        ..color = isDark
            ? const Color(0xFFF87171).withValues(alpha: 0.58)
            : const Color(0xFFEF4444).withValues(alpha: 0.62)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
      dashLength: 7.0,
      gapLength: 5.0,
    );

    // 7. Buildings with 2.5D extrusion shadow + category-tinted fills.
    final shadowPaint = Paint()
      ..color = isDark
          ? Colors.black.withValues(alpha: 0.35)
          : const Color(0xFF334155).withValues(alpha: 0.14);

    for (final category in CampusPoiCategory.values) {
      final path = compiled.buildingsByCategory[category];
      if (path == null) continue;
      canvas.save();
      canvas.translate(1.8, 2.3);
      canvas.drawPath(path, shadowPaint);
      canvas.restore();

      final catAccent = category.accentColor(isDark: isDark);
      final fill = Color.lerp(
        isDark ? const Color(0xFF243247) : Colors.white,
        catAccent,
        isDark ? 0.24 : 0.20,
      )!;
      canvas.drawPath(path, Paint()..color = fill);
      canvas.drawPath(
        path,
        Paint()
          ..color = catAccent.withValues(alpha: isDark ? 0.45 : 0.42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0 * hairlineFactor,
      );
    }

    // Highlight buildings matching current filter, class locations, or selection.
    for (final b in map.buildings) {
      final pid = b.poiId;
      if (pid == null) continue;
      final isSelected = pid == selectedPoiId;
      final hasCourses = matchedCourseCounts.containsKey(pid);
      final matchesHighlight =
          highlightedPoiIds != null && highlightedPoiIds!.contains(pid);
      if (!isSelected && !hasCourses && !matchesHighlight) continue;

      final bPath = compiled.buildingPathById[b.id];
      if (bPath == null) continue;
      final poi = compiled.poiById[pid];
      final color = isSelected
          ? accentColor
          : (poi?.category.accentColor(isDark: isDark) ?? accentColor);

      canvas.drawPath(
        bPath,
        Paint()..color = color.withValues(alpha: isSelected ? 0.46 : 0.30),
      );
      canvas.drawPath(
        bPath,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = (isSelected ? 2.6 : 1.8) * hairlineFactor,
      );
    }

    // 8. Progressive LOD screen-space labels & pins with collision avoidance.
    _drawLodLabels(canvas, effectiveCanvasScale, invScreenScale);

    // 9. Vector compass badge in bottom-left corner (clear of top zoom controls).
    _drawCompass(
      canvas,
      Offset(28.0 * invScreenScale, size.height - 28.0 * invScreenScale),
      invScreenScale,
    );
  }

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint, {
    required double dashLength,
    required double gapLength,
  }) {
    if (dashLength <= 0 || gapLength < 0) return;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final nextEnd = math.min(distance + dashLength, metric.length);
        canvas.drawPath(metric.extractPath(distance, nextEnd), paint);
        distance = nextEnd + gapLength;
      }
    }
  }

  void _drawRoadLayer(
    Canvas canvas,
    Path path, {
    required double casingWidth,
    required double innerWidth,
    required Color casingColor,
    required Color innerColor,
  }) {
    canvas.drawPath(
      path,
      Paint()
        ..color = casingColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = casingWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = innerColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = innerWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawLodLabels(
    Canvas canvas,
    double effectiveCanvasScale,
    double invScreenScale,
  ) {
    final map = compiled.map;
    final candidates = <CampusPoi>[];
    final imp2Threshold = labelScaleMultiplier > 1.05 ? 1.05 : 1.25;
    final imp3Threshold = labelScaleMultiplier > 1.05 ? 1.50 : 1.85;

    for (final poi in map.pois) {
      if (highlightedPoiIds != null && !highlightedPoiIds!.contains(poi.id)) {
        continue;
      }
      final isSelected = poi.id == selectedPoiId;
      final hasCourses = matchedCourseCounts.containsKey(poi.id);
      final categoryFocused =
          activeCategory != null && poi.category == activeCategory;
      final visibleAtZoom = isSelected ||
          hasCourses ||
          categoryFocused ||
          poi.importance == 1 ||
          (poi.importance == 2 && zoomScale >= imp2Threshold) ||
          (poi.importance == 3 && zoomScale >= imp3Threshold);
      if (visibleAtZoom) {
        candidates.add(poi);
      }
    }

    // Sort highest priority first so collision checks protect key landmarks.
    candidates.sort((a, b) {
      final aSel = a.id == selectedPoiId ? 0 : 1;
      final bSel = b.id == selectedPoiId ? 0 : 1;
      if (aSel != bSel) return aSel.compareTo(bSel);

      final aClass = matchedCourseCounts.containsKey(a.id) ? 0 : 1;
      final bClass = matchedCourseCounts.containsKey(b.id) ? 0 : 1;
      if (aClass != bClass) return aClass.compareTo(bClass);

      return a.importance.compareTo(b.importance);
    });

    final placedScreenBoxes = <Rect>[];
    final toDrawReversed = <_LabelDrawCommand>[];
    final placedNames = <String>{};

    void tryAddLabel({
      required Offset worldPosition,
      required String displayText,
      required Color color,
      required double fontSize,
      required FontWeight fontWeight,
      required bool isSelected,
      required bool hasCourses,
      required bool isSecondary,
    }) {
      final textPainter = TextPainter(
        text: TextSpan(
          text: displayText,
          style: TextStyle(
            fontFamily: labelFontFamily,
            fontFamilyFallback: webFontFallback,
            fontSize: fontSize * labelScaleMultiplier,
            fontWeight: fontWeight,
            color: isSelected
                ? Colors.white
                : (isDark
                    ? const Color(0xFFF1F5F9)
                    : const Color(0xFF0F172A)),
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();

      final pillW = textPainter.width + 16.0;
      final pillH = textPainter.height + 7.0;
      final yOffset = (isSelected ? -20.0 : -14.0) * labelScaleMultiplier;
      final screenCenter = worldPosition * effectiveCanvasScale;
      final screenRect = Rect.fromCenter(
        center: Offset(screenCenter.dx, screenCenter.dy + yOffset),
        width: pillW,
        height: pillH,
      );

      final collides = !isSelected &&
          placedScreenBoxes.any((r) => r.inflate(3.0).overlaps(screenRect));
      if (collides) return;

      placedScreenBoxes.add(screenRect);
      toDrawReversed.add(
        _LabelDrawCommand(
          position: worldPosition,
          textPainter: textPainter,
          pillWidth: pillW,
          pillHeight: pillH,
          yOffset: yOffset,
          color: color,
          isSelected: isSelected,
          hasCourses: hasCourses,
          isSecondary: isSecondary,
        ),
      );
    }

    for (final poi in candidates) {
      final isSelected = poi.id == selectedPoiId;
      final courseCount = matchedCourseCounts[poi.id] ?? 0;
      final shortTitle = _shortLabel(poi.name);
      placedNames.add(shortTitle);
      final displayText = courseCount > 0
          ? appL10n.vectorMap0(shortTitle, courseCount)
          : shortTitle;

      final catColor = isSelected
          ? accentColor
          : poi.category.accentColor(isDark: isDark);

      tryAddLabel(
        worldPosition: poi.position,
        displayText: displayText,
        color: catColor,
        fontSize: isSelected ? 15.5 : (courseCount > 0 ? 14.0 : 13.0),
        fontWeight: (isSelected || courseCount > 0 || poi.importance == 1)
            ? FontWeight.w700
            : FontWeight.w600,
        isSelected: isSelected,
        hasCourses: courseCount > 0,
        isSecondary: false,
      );
    }

    // Show named secondary buildings (e.g. dorm blocks, eateries) when zoomed in.
    if (zoomScale >= 2.7 &&
        highlightedPoiIds == null &&
        activeCategory == null) {
      for (final b in map.buildings) {
        if (b.poiId != null || b.name.isEmpty || b.name.contains('已拆除')) {
          continue;
        }
        final shortTitle = _shortLabel(b.name);
        if (shortTitle.isEmpty || !placedNames.add(shortTitle)) continue;
        tryAddLabel(
          worldPosition: b.center,
          displayText: shortTitle,
          color: b.category.accentColor(isDark: isDark),
          fontSize: 12.0,
          fontWeight: FontWeight.w600,
          isSelected: false,
          hasCourses: false,
          isSecondary: true,
        );
      }
    }

    // Draw lowest priority first so selected POI sits cleanly on top.
    for (final cmd in toDrawReversed.reversed) {
      canvas.save();
      canvas.translate(cmd.position.dx, cmd.position.dy);
      canvas.scale(invScreenScale, invScreenScale);

      // Anchor dot.
      if (cmd.isSelected) {
        canvas.drawCircle(
          Offset.zero,
          10.5,
          Paint()..color = cmd.color.withValues(alpha: 0.25),
        );
      }
      if (!cmd.isSecondary) {
        canvas.drawCircle(
          Offset.zero,
          cmd.isSelected ? 5.6 : 4.4,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          Offset.zero,
          cmd.isSelected ? 4.0 : 3.0,
          Paint()..color = cmd.color,
        );
      }

      final rrect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, cmd.yOffset),
          width: cmd.pillWidth,
          height: cmd.pillHeight,
        ),
        const Radius.circular(9.0),
      );

      canvas.drawRRect(
        rrect.shift(const Offset(0, 1.5)),
        Paint()
          ..color = Colors.black.withValues(alpha: isDark ? 0.50 : 0.16),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = cmd.isSelected
              ? cmd.color
              : (isDark
                  ? (cmd.isSecondary
                      ? const Color(0xD81A2639)
                      : const Color(0xEC1A2639))
                  : (cmd.isSecondary
                      ? const Color(0xEBFFFFFF)
                      : const Color(0xFAFFFFFF))),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = cmd.isSelected
              ? Colors.white.withValues(alpha: 0.88)
              : cmd.color.withValues(
                  alpha: cmd.hasCourses ? 0.90 : (cmd.isSecondary ? 0.35 : 0.52),
                )
          ..style = PaintingStyle.stroke
          ..strokeWidth = cmd.isSelected || cmd.hasCourses ? 1.4 : 1.0,
      );

      cmd.textPainter.paint(
        canvas,
        Offset(
          -cmd.textPainter.width / 2,
          cmd.yOffset - cmd.textPainter.height / 2,
        ),
      );

      canvas.restore();
    }
  }

  void _drawCompass(Canvas canvas, Offset pos, double invScreenScale) {
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.scale(invScreenScale, invScreenScale);

    canvas.drawCircle(
      Offset.zero,
      18,
      Paint()
        ..color = isDark ? const Color(0xE01A2639) : const Color(0xF2FFFFFF),
    );
    canvas.drawCircle(
      Offset.zero,
      18,
      Paint()
        ..color = accentColor.withValues(alpha: 0.38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    final northArrow = Path()
      ..moveTo(0, -11)
      ..lineTo(4.5, -1)
      ..lineTo(-4.5, -1)
      ..close();
    canvas.drawPath(northArrow, Paint()..color = const Color(0xFFE11D48));

    final southArrow = Path()
      ..moveTo(0, 11)
      ..lineTo(4.5, 1)
      ..lineTo(-4.5, 1)
      ..close();
    canvas.drawPath(
      southArrow,
      Paint()..color = isDark ? Colors.white38 : Colors.black26,
    );

    canvas.restore();
  }

  static String _shortLabel(String fullName) {
    final idx = fullName.indexOf('(');
    final idxZh = fullName.indexOf('（');
    final cut = [
      if (idx > 0) idx,
      if (idxZh > 0) idxZh,
    ];
    if (cut.isEmpty) return fullName;
    cut.sort();
    return fullName.substring(0, cut.first).trim();
  }

  @override
  bool shouldRepaint(covariant CampusVectorMapPainter oldDelegate) =>
      oldDelegate.compiled != compiled ||
      (oldDelegate.zoomScale - zoomScale).abs() > 0.015 ||
      (oldDelegate.canvasScale - canvasScale).abs() > 0.004 ||
      oldDelegate.labelScaleMultiplier != labelScaleMultiplier ||
      oldDelegate.labelFontFamily != labelFontFamily ||
      oldDelegate.isDark != isDark ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.selectedPoiId != selectedPoiId ||
      oldDelegate.activeCategory != activeCategory ||
      oldDelegate.matchedCourseCounts != matchedCourseCounts ||
      oldDelegate.highlightedPoiIds != highlightedPoiIds;
}

class _LabelDrawCommand {
  const _LabelDrawCommand({
    required this.position,
    required this.textPainter,
    required this.pillWidth,
    required this.pillHeight,
    required this.yOffset,
    required this.color,
    required this.isSelected,
    required this.hasCourses,
    required this.isSecondary,
  });

  final Offset position;
  final TextPainter textPainter;
  final double pillWidth;
  final double pillHeight;
  final double yOffset;
  final Color color;
  final bool isSelected;
  final bool hasCourses;
  final bool isSecondary;
}
