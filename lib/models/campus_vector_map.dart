import 'dart:convert';
import 'dart:ui';

import 'package:material_ui/material_ui.dart' show Icons, IconData;

import 'course_block_data.dart';

/// Semantic categories for NJUST campus landmarks and buildings.
enum CampusPoiCategory {
  academic('academic', '教学科研', Icons.school_outlined),
  dining('dining', '食堂餐饮', Icons.restaurant_outlined),
  dorm('dorm', '学生宿舍', Icons.hotel_outlined),
  sports('sports', '文体景观', Icons.sports_basketball_outlined),
  gate('gate', '校门地铁', Icons.directions_subway_outlined),
  service('service', '生活服务', Icons.local_hospital_outlined);

  const CampusPoiCategory(this.id, this.label, this.icon);

  final String id;
  final String label;
  final IconData icon;

  static CampusPoiCategory fromId(String raw) {
    for (final cat in values) {
      if (cat.id == raw) return cat;
    }
    return CampusPoiCategory.academic;
  }

  Color accentColor({required bool isDark}) => switch (this) {
        CampusPoiCategory.academic =>
          isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
        CampusPoiCategory.dining =>
          isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706),
        CampusPoiCategory.dorm =>
          isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
        CampusPoiCategory.sports =>
          isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
        CampusPoiCategory.gate =>
          isDark ? const Color(0xFFFB7185) : const Color(0xFFE11D48),
        CampusPoiCategory.service =>
          isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
      };
}

class CampusAreaFeature {
  const CampusAreaFeature({
    required this.kind,
    required this.name,
    required this.points,
  });

  final String kind; // water | canal | green | sports | road | residential
  final String name;
  final List<Offset> points;

  factory CampusAreaFeature.fromJson(Map<String, dynamic> json) =>
      CampusAreaFeature(
        kind: (json['kind'] ?? 'green').toString(),
        name: (json['name'] ?? '').toString(),
        points: _parseOffsets(json['pts']),
      );
}

class CampusRoadFeature {
  const CampusRoadFeature({
    required this.kind,
    required this.name,
    required this.points,
  });

  final String kind; // major | campus | path | trail
  final String name;
  final List<Offset> points;

  factory CampusRoadFeature.fromJson(Map<String, dynamic> json) =>
      CampusRoadFeature(
        kind: (json['kind'] ?? 'campus').toString(),
        name: (json['name'] ?? '').toString(),
        points: _parseOffsets(json['pts']),
      );
}

class CampusBuildingFeature {
  const CampusBuildingFeature({
    required this.id,
    required this.name,
    required this.category,
    required this.points,
    required this.center,
    this.poiId,
  });

  final String id;
  final String name;
  final CampusPoiCategory category;
  final List<Offset> points;
  final Offset center;
  final String? poiId;

  factory CampusBuildingFeature.fromJson(Map<String, dynamic> json) {
    final c = json['center'];
    final centerPt = (c is List && c.length >= 2)
        ? Offset((c[0] as num).toDouble(), (c[1] as num).toDouble())
        : Offset.zero;
    return CampusBuildingFeature(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      category: CampusPoiCategory.fromId((json['category'] ?? '').toString()),
      points: _parseOffsets(json['pts']),
      center: centerPt,
      poiId: json['poiId']?.toString(),
    );
  }

  /// Fast even-odd ray-casting test in vector world space.
  bool containsPoint(Offset pt) {
    final n = points.length;
    if (n < 3) return false;
    var inside = false;
    var j = n - 1;
    for (var i = 0; i < n; i++) {
      final pi = points[i];
      final pj = points[j];
      final intersects = ((pi.dy > pt.dy) != (pj.dy > pt.dy)) &&
          (pt.dx <
              (pj.dx - pi.dx) * (pt.dy - pi.dy) / (pj.dy - pi.dy) + pi.dx);
      if (intersects) inside = !inside;
      j = i;
    }
    return inside;
  }
}

class CampusPoi {
  const CampusPoi({
    required this.id,
    required this.name,
    required this.aliases,
    required this.category,
    required this.importance,
    required this.position,
    required this.description,
  });

  final String id;
  final String name;
  final List<String> aliases;
  final CampusPoiCategory category;
  final int importance;
  final Offset position;
  final String description;

  factory CampusPoi.fromJson(Map<String, dynamic> json) => CampusPoi(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        aliases: ((json['aliases'] as List?) ?? const [])
            .map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList(growable: false),
        category: CampusPoiCategory.fromId((json['category'] ?? '').toString()),
        importance: (json['importance'] as num?)?.toInt() ?? 2,
        position: Offset(
          (json['x'] as num?)?.toDouble() ?? 0,
          (json['y'] as num?)?.toDouble() ?? 0,
        ),
        description: (json['desc'] ?? '').toString(),
      );

  bool matchesQuery(String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (name.toLowerCase().contains(q)) return true;
    for (final alias in aliases) {
      if (alias.toLowerCase().contains(q) || q.contains(alias.toLowerCase())) {
        return true;
      }
    }
    return description.toLowerCase().contains(q);
  }
}

class CampusVectorMap {
  const CampusVectorMap({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.width,
    required this.height,
    required this.boundaries,
    required this.areas,
    required this.roads,
    required this.buildings,
    required this.pois,
  });

  final String id;
  final String name;
  final String subtitle;
  final double width;
  final double height;
  final List<List<Offset>> boundaries;
  final List<CampusAreaFeature> areas;
  final List<CampusRoadFeature> roads;
  final List<CampusBuildingFeature> buildings;
  final List<CampusPoi> pois;

  factory CampusVectorMap.fromJson(Map<String, dynamic> json) {
    final rawBoundaries = (json['boundaries'] as List?) ?? const [];
    return CampusVectorMap(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      width: (json['width'] as num?)?.toDouble() ?? 1000,
      height: (json['height'] as num?)?.toDouble() ?? 1000,
      boundaries: [
        for (final b in rawBoundaries) _parseOffsets(b),
      ],
      areas: [
        for (final item in ((json['areas'] as List?) ?? const []))
          if (item is Map<String, dynamic>) CampusAreaFeature.fromJson(item),
      ],
      roads: [
        for (final item in ((json['roads'] as List?) ?? const []))
          if (item is Map<String, dynamic>) CampusRoadFeature.fromJson(item),
      ],
      buildings: [
        for (final item in ((json['buildings'] as List?) ?? const []))
          if (item is Map<String, dynamic>)
            CampusBuildingFeature.fromJson(item),
      ],
      pois: [
        for (final item in ((json['pois'] as List?) ?? const []))
          if (item is Map<String, dynamic>) CampusPoi.fromJson(item),
      ],
    );
  }

  CampusPoi? poiById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final p in pois) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<CampusPoi> searchPois(
    String query, {
    CampusPoiCategory? category,
    Set<String>? onlyPoiIds,
  }) {
    final clean = query.trim();
    return pois.where((p) {
      if (onlyPoiIds != null && !onlyPoiIds.contains(p.id)) return false;
      if (category != null && p.category != category) return false;
      return p.matchesQuery(clean);
    }).toList(growable: false);
  }

  /// Resolves a tap in vector world coordinates to the tapped building or POI.
  CampusPoi? hitTestPoi(
    Offset scenePoint, {
    double maxMarkerRadius = 26.0,
    Set<String>? allowedPoiIds,
  }) {
    for (final building in buildings) {
      if (building.poiId != null &&
          (allowedPoiIds == null || allowedPoiIds.contains(building.poiId)) &&
          building.containsPoint(scenePoint)) {
        final poi = poiById(building.poiId);
        if (poi != null) return poi;
      }
    }

    CampusPoi? best;
    var bestDist = maxMarkerRadius;
    for (final poi in pois) {
      if (allowedPoiIds != null && !allowedPoiIds.contains(poi.id)) continue;
      final d = (poi.position - scenePoint).distance;
      if (d <= bestDist) {
        bestDist = d;
        best = poi;
      }
    }
    return best;
  }

  /// Matches the user's schedule courses to POIs on this campus using classroom strings.
  Map<String, List<CourseBlockData>> matchCoursesByPoi(
    List<CourseBlockData> courses,
  ) {
    final matched = <String, List<CourseBlockData>>{};
    for (final course in courses) {
      final room = course.classroom.trim();
      if (room.isEmpty) continue;
      final poi = poiForClassroom(room);
      if (poi == null) continue;
      final list = matched.putIfAbsent(poi.id, () => []);
      final alreadyPresent = list.any(
        (existing) =>
            existing.name == course.name && existing.classroom == course.classroom,
      );
      if (!alreadyPresent) {
        list.add(course);
      }
    }
    return matched;
  }

  CampusPoi? poiForClassroom(String classroom) {
    final lower = classroom
        .toLowerCase()
        .replaceAll(' ', '')
        .replaceAll('ⅳ', '四工')
        .replaceAll('ⅲ', '三工')
        .replaceAll('ⅱ', '二工')
        .replaceAll('ⅰ', '一工')
        .replaceAll('iv-', '四工')
        .replaceAll('iii-', '三工')
        .replaceAll('ii-', '二工')
        .replaceAll(RegExp('^i-'), '一工');
    for (final poi in pois) {
      if (poi.category != CampusPoiCategory.academic &&
          poi.category != CampusPoiCategory.sports) {
        continue;
      }
      final baseName = poi.name.split('(').first.split('（').first.trim().toLowerCase();
      if (baseName.isNotEmpty && lower.contains(baseName)) {
        return poi;
      }
      for (final alias in poi.aliases) {
        final norm = alias.toLowerCase().replaceAll(' ', '');
        if (norm.length >= 2 && lower.contains(norm)) {
          return poi;
        }
      }
    }
    return null;
  }
}

class CampusVectorBundle {
  const CampusVectorBundle({required this.campuses});

  final List<CampusVectorMap> campuses;

  factory CampusVectorBundle.fromJsonString(String raw) {
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final rawCampuses = (decoded['campuses'] as List?) ?? const [];
    return CampusVectorBundle(
      campuses: [
        for (final item in rawCampuses)
          if (item is Map<String, dynamic>) CampusVectorMap.fromJson(item),
      ],
    );
  }
}

List<Offset> _parseOffsets(dynamic rawList) {
  if (rawList is! List) return const [];
  final result = <Offset>[];
  for (final item in rawList) {
    if (item is List && item.length >= 2) {
      result.add(
        Offset((item[0] as num).toDouble(), (item[1] as num).toDouble()),
      );
    }
  }
  return result;
}
