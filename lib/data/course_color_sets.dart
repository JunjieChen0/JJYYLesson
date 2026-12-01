import 'package:flutter/material.dart';

/// Curated color palettes for course blocks in the schedule grid.
class CourseColorSet {
  const CourseColorSet({
    required this.id,
    required this.name,
    required this.description,
    required this.seedColor,
    required this.colors,
  });

  final String id;
  final String name;
  final String description;
  final Color seedColor;
  final List<Color> colors;
}

class CourseColorSets {
  const CourseColorSets._();

  static const String defaultId = 'vivid';

  static const List<CourseColorSet> all = [
    CourseColorSet(
      id: 'pear_fresh',
      name: '梨香清新',
      description: '柔和通透的校园浅色系',
      seedColor: Color(0xFF4F7A43),
      colors: [
        Color(0xFFE3F2FD),
        Color(0xFFE8F5E9),
        Color(0xFFFFF3E0),
        Color(0xFFF3E5F5),
        Color(0xFFE0F7FA),
        Color(0xFFFCE4EC),
        Color(0xFFFFF8E1),
        Color(0xFFE8EAF6),
        Color(0xFFEFEBE9),
        Color(0xFFF1F8E9),
      ],
    ),
    CourseColorSet(
      id: 'morandi',
      name: '莫兰迪灰调',
      description: '低饱和度护眼学术风',
      seedColor: Color(0xFF607D8B),
      colors: [
        Color(0xFFDCE4EC),
        Color(0xFFDCE5DD),
        Color(0xFFEDE2D8),
        Color(0xFFE5DCE8),
        Color(0xFFD9E6E5),
        Color(0xFFEADCDD),
        Color(0xFFEAE5D5),
        Color(0xFFDCE0EC),
      ],
    ),
    CourseColorSet(
      id: 'vivid',
      name: '活力多彩',
      description: '高对比明快课程区分',
      seedColor: Color(0xFF2563EB),
      colors: [
        Color(0xFFDBEAFE),
        Color(0xFFD1FAE5),
        Color(0xFFFEF3C7),
        Color(0xFFEDE9FE),
        Color(0xFFCFFAFE),
        Color(0xFFFCE7F3),
        Color(0xFFFFEDD5),
        Color(0xFFE0E7FF),
      ],
    ),
    CourseColorSet(
      id: 'ocean_ink',
      name: '墨蓝清雅',
      description: '青蓝紫冷色调组合',
      seedColor: Color(0xFF0F766E),
      colors: [
        Color(0xFFCCFBF1),
        Color(0xFFE0F2FE),
        Color(0xFFE0E7FF),
        Color(0xFFEDE9FE),
        Color(0xFFD1FAE5),
        Color(0xFFF0FDF4),
        Color(0xFFECFEFF),
        Color(0xFFF5F3FF),
      ],
    ),
  ];

  static CourseColorSet byId(String id) {
    for (final set in all) {
      if (set.id == id) return set;
    }
    return all.firstWhere(
      (set) => set.id == defaultId,
      orElse: () => all.first,
    );
  }

  /// Resolves a deterministic block color for [courseName], applying [overrideHex]
  /// if provided, and adapts it softly when [brightness] is dark.
  static Color colorForCourse(
    String courseName, {
    required String setId,
    String? overrideHex,
    Brightness brightness = Brightness.light,
  }) {
    Color base;
    final parsed = parseHexColor(overrideHex);
    if (parsed != null) {
      base = parsed;
    } else {
      final palette = byId(setId).colors;
      var hash = 0;
      for (final unit in courseName.codeUnits) {
        hash = (hash * 31 + unit) & 0x7FFFFFFF;
      }
      base = palette[hash % palette.length];
    }

    if (brightness == Brightness.dark) {
      final hsl = HSLColor.fromColor(base);
      return hsl
          .withLightness((hsl.lightness * 0.34).clamp(0.18, 0.32))
          .withSaturation((hsl.saturation * 0.85).clamp(0.18, 0.55))
          .toColor();
    }
    return base;
  }

  static Color foregroundFor(Color background) {
    return background.computeLuminance() > 0.48
        ? const Color(0xFF1A2228)
        : const Color(0xFFF3F6F9);
  }

  static Color? parseHexColor(String? hex) {
    if (hex == null || hex.trim().isEmpty) return null;
    var clean = hex.trim().replaceFirst('#', '');
    if (clean.length == 6) clean = 'FF$clean';
    if (clean.length != 8) return null;
    final value = int.tryParse(clean, radix: 16);
    return value == null ? null : Color(value);
  }

  static String toHex(Color color) {
    final argb = color.toARGB32();
    return '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }
}
