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
    CourseColorSet(
      id: 'sakura_mist',
      name: '樱花粉雾',
      description: '柔和樱粉与丁香淡彩',
      seedColor: Color(0xFFDB2777),
      colors: [
        Color(0xFFFCE7F3),
        Color(0xFFFDF2F8),
        Color(0xFFF3E8FF),
        Color(0xFFFFE4E6),
        Color(0xFFFEE2E2),
        Color(0xFFF5D0FE),
        Color(0xFFEDE9FE),
        Color(0xFFFFEDD5),
      ],
    ),
    CourseColorSet(
      id: 'sunset_amber',
      name: '日落琥珀',
      description: '暖阳橘金与焦糖暖调',
      seedColor: Color(0xFFEA580C),
      colors: [
        Color(0xFFFFEDD5),
        Color(0xFFFEF3C7),
        Color(0xFFFEE2E2),
        Color(0xFFFFF7ED),
        Color(0xFFFDE68A),
        Color(0xFFFED7AA),
        Color(0xFFFFE4E6),
        Color(0xFFFEF9C3),
      ],
    ),
    CourseColorSet(
      id: 'mint_sea',
      name: '薄荷海盐',
      description: '冰蓝海盐与薄荷清凉系',
      seedColor: Color(0xFF0284C7),
      colors: [
        Color(0xFFE0F2FE),
        Color(0xFFCFFAFE),
        Color(0xFFD1FAE5),
        Color(0xFFCCFBF1),
        Color(0xFFBAE6FD),
        Color(0xFFE0E7FF),
        Color(0xFFA7F3D0),
        Color(0xFFF0FDFA),
      ],
    ),
    CourseColorSet(
      id: 'wisteria_dusk',
      name: '紫藤暮色',
      description: '浪漫紫藤与蓝莓雾紫',
      seedColor: Color(0xFF7C3AED),
      colors: [
        Color(0xFFEDE9FE),
        Color(0xFFF3E8FF),
        Color(0xFFE0E7FF),
        Color(0xFFFCE7F3),
        Color(0xFFDDD6FE),
        Color(0xFFE0F2FE),
        Color(0xFFFAE8FF),
        Color(0xFFC7D2FE),
      ],
    ),
    CourseColorSet(
      id: 'matcha_forest',
      name: '抹茶松林',
      description: '森林绿意与抹茶青苔',
      seedColor: Color(0xFF15803D),
      colors: [
        Color(0xFFDCFCE7),
        Color(0xFFD1FAE5),
        Color(0xFFECFCCB),
        Color(0xFFCCFBF1),
        Color(0xFFFEF9C3),
        Color(0xFFBBF7D0),
        Color(0xFFD9F99D),
        Color(0xFFE8F5E9),
      ],
    ),
    CourseColorSet(
      id: 'latte_cream',
      name: '燕麦拿铁',
      description: '温和奶茶与复古纸张风',
      seedColor: Color(0xFF92400E),
      colors: [
        Color(0xFFF5ECE3),
        Color(0xFFEFE3D6),
        Color(0xFFFDF3E7),
        Color(0xFFE7DFD5),
        Color(0xFFF2E2D2),
        Color(0xFFEAE0CC),
        Color(0xFFEDE4DB),
        Color(0xFFF6EFE6),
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
