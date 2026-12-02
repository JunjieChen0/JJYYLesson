import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/campus_vector_map.dart';

/// Pre-compiled [ui.Path] geometry cache for 60-120fps vector map pan/zoom.
class CampusCompiledMap {
  CampusCompiledMap._({
    required this.map,
    required this.boundaryPath,
    required this.waterFillPath,
    required this.canalPaths,
    required this.greenFillPath,
    required this.sportsFillPath,
    required this.majorRoadPath,
    required this.campusRoadPath,
    required this.pathRoadPath,
    required this.buildingsByCategory,
    required this.buildingPathById,
    required this.poiById,
  });

  final CampusVectorMap map;
  final Path boundaryPath;
  final Path waterFillPath;
  final List<Path> canalPaths;
  final Path greenFillPath;
  final Path sportsFillPath;
  final Path majorRoadPath;
  final Path campusRoadPath;
  final Path pathRoadPath;
  final Map<CampusPoiCategory, Path> buildingsByCategory;
  final Map<String, Path> buildingPathById;
  final Map<String, CampusPoi> poiById;

  static CampusCompiledMap compile(CampusVectorMap map) {
    final boundaryPath = Path();
    for (final ring in map.boundaries) {
      _addPolygon(boundaryPath, ring);
    }

    final waterFillPath = Path();
    final canalPaths = <Path>[];
    final greenFillPath = Path();
    final sportsFillPath = Path();

    for (final area in map.areas) {
      if (area.kind == 'canal') {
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
    for (final road in map.roads) {
      if (road.kind == 'major') {
        _addPolyline(majorRoadPath, road.points);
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
      waterFillPath: waterFillPath,
      canalPaths: canalPaths,
      greenFillPath: greenFillPath,
      sportsFillPath: sportsFillPath,
      majorRoadPath: majorRoadPath,
      campusRoadPath: campusRoadPath,
      pathRoadPath: pathRoadPath,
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
    this.selectedPoiId,
    this.activeCategory,
    this.matchedCourseCounts = const {},
    this.highlightedPoiIds,
  });

  final CampusCompiledMap compiled;
  final double zoomScale;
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
    final invScale = 1.0 / zoomScale.clamp(0.5, 16.0);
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
    _drawLodLabels(canvas, invScale);

    // 9. Vector compass badge in top-right corner of map.
    _drawCompass(canvas, Offset(size.width - 34, 34), invScale);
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

  void _drawLodLabels(Canvas canvas, double invScale) {
    final map = compiled.map;
    final candidates = <CampusPoi>[];

    for (final poi in map.pois) {
      if (highlightedPoiIds != null && !highlightedPoiIds!.contains(poi.id)) {
        continue;
      }
      final isSelected = poi.id == selectedPoiId;
      final hasCourses = matchedCourseCounts.containsKey(poi.id);
      final categoryFocused = activeCategory != null && poi.category == activeCategory;
      final visibleAtZoom = isSelected ||
          hasCourses ||
          categoryFocused ||
          poi.importance == 1 ||
          (poi.importance == 2 && zoomScale >= 1.55) ||
          (poi.importance == 3 && zoomScale >= 2.35);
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

    for (final poi in candidates) {
      final isSelected = poi.id == selectedPoiId;
      final courseCount = matchedCourseCounts[poi.id] ?? 0;
      final shortTitle = _shortLabel(poi.name);
      final displayText = courseCount > 0
          ? '$shortTitle · $courseCount课'
          : shortTitle;

      final catColor = isSelected
          ? accentColor
          : poi.category.accentColor(isDark: isDark);

      final textPainter = TextPainter(
        text: TextSpan(
          text: displayText,
          style: TextStyle(
            fontSize: isSelected ? 12.5 : 11.0,
            fontWeight:
                (isSelected || courseCount > 0) ? FontWeight.w700 : FontWeight.w600,
            color: isSelected
                ? Colors.white
                : (isDark ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A)),
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();

      final pillW = textPainter.width + 14.0;
      final pillH = textPainter.height + 6.0;
      final screenCenter = poi.position * zoomScale;
      final screenRect = Rect.fromLTWH(
        screenCenter.dx - pillW / 2,
        screenCenter.dy - pillH / 2 - (isSelected ? 18.0 : 11.0),
        pillW,
        pillH,
      );

      final collides = !isSelected &&
          placedScreenBoxes.any((r) => r.inflate(2.0).overlaps(screenRect));
      if (collides) continue;

      placedScreenBoxes.add(screenRect);
      toDrawReversed.add(
        _LabelDrawCommand(
          poi: poi,
          textPainter: textPainter,
          pillWidth: pillW,
          pillHeight: pillH,
          color: catColor,
          isSelected: isSelected,
          hasCourses: courseCount > 0,
        ),
      );
    }

    // Draw lowest priority first so selected POI sits cleanly on top.
    for (final cmd in toDrawReversed.reversed) {
      canvas.save();
      canvas.translate(cmd.poi.position.dx, cmd.poi.position.dy);
      canvas.scale(invScale, invScale);

      // Anchor dot.
      if (cmd.isSelected) {
        canvas.drawCircle(
          Offset.zero,
          9.0,
          Paint()..color = cmd.color.withValues(alpha: 0.25),
        );
      }
      canvas.drawCircle(
        Offset.zero,
        cmd.isSelected ? 5.2 : 3.6,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        Offset.zero,
        cmd.isSelected ? 3.8 : 2.5,
        Paint()..color = cmd.color,
      );

      final yOffset = cmd.isSelected ? -18.0 : -11.0;
      final rrect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, yOffset),
          width: cmd.pillWidth,
          height: cmd.pillHeight,
        ),
        const Radius.circular(8.0),
      );

      canvas.drawRRect(
        rrect.shift(const Offset(0, 1.2)),
        Paint()
          ..color = Colors.black.withValues(alpha: isDark ? 0.45 : 0.14),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = cmd.isSelected
              ? cmd.color
              : (isDark
                  ? const Color(0xE61A2639)
                  : const Color(0xF5FFFFFF)),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = cmd.isSelected
              ? Colors.white.withValues(alpha: 0.85)
              : cmd.color.withValues(alpha: cmd.hasCourses ? 0.85 : 0.42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = cmd.isSelected || cmd.hasCourses ? 1.3 : 0.9,
      );

      cmd.textPainter.paint(
        canvas,
        Offset(
          -cmd.textPainter.width / 2,
          yOffset - cmd.textPainter.height / 2,
        ),
      );

      canvas.restore();
    }
  }

  void _drawCompass(Canvas canvas, Offset pos, double invScale) {
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.scale(invScale, invScale);

    canvas.drawCircle(
      Offset.zero,
      16,
      Paint()
        ..color = isDark ? const Color(0xDD1A2639) : const Color(0xEEFFFFFF),
    );
    canvas.drawCircle(
      Offset.zero,
      16,
      Paint()
        ..color = accentColor.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    final northArrow = Path()
      ..moveTo(0, -10)
      ..lineTo(4.2, -1)
      ..lineTo(-4.2, -1)
      ..close();
    canvas.drawPath(northArrow, Paint()..color = const Color(0xFFE11D48));

    final southArrow = Path()
      ..moveTo(0, 10)
      ..lineTo(4.2, 1)
      ..lineTo(-4.2, 1)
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
      oldDelegate.isDark != isDark ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.selectedPoiId != selectedPoiId ||
      oldDelegate.activeCategory != activeCategory ||
      oldDelegate.matchedCourseCounts != matchedCourseCounts ||
      oldDelegate.highlightedPoiIds != highlightedPoiIds;
}

class _LabelDrawCommand {
  const _LabelDrawCommand({
    required this.poi,
    required this.textPainter,
    required this.pillWidth,
    required this.pillHeight,
    required this.color,
    required this.isSelected,
    required this.hasCourses,
  });

  final CampusPoi poi;
  final TextPainter textPainter;
  final double pillWidth;
  final double pillHeight;
  final Color color;
  final bool isSelected;
  final bool hasCourses;
}
