import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';

/// Curated color palettes for course blocks in the schedule grid.
class CourseColorSet {
  const CourseColorSet({
    required this.id,
    required this.seedColor,
    required this.colors,
  });

  final String id;
  final Color seedColor;
  final List<Color> colors;

  String get name => switch (id) {
        'pear_fresh' => appL10n.colorSetPearFresh,
        'morandi' => appL10n.colorSetMorandi,
        'vivid' => appL10n.colorSetVivid,
        'ocean_ink' => appL10n.colorSetOceanInk,
        'sakura_mist' => appL10n.colorSetSakuraMist,
        'sunset_amber' => appL10n.colorSetSunsetAmber,
        'mint_sea' => appL10n.colorSetMintSea,
        'wisteria_dusk' => appL10n.colorSetWisteriaDusk,
        'matcha_forest' => appL10n.colorSetMatchaForest,
        'latte_cream' => appL10n.colorSetLatteCream,
        _ => id,
      };

  String get description => switch (id) {
        'pear_fresh' => appL10n.colorSetPearFreshDesc,
        'morandi' => appL10n.colorSetMorandiDesc,
        'vivid' => appL10n.colorSetVividDesc,
        'ocean_ink' => appL10n.colorSetOceanInkDesc,
        'sakura_mist' => appL10n.colorSetSakuraMistDesc,
        'sunset_amber' => appL10n.colorSetSunsetAmberDesc,
        'mint_sea' => appL10n.colorSetMintSeaDesc,
        'wisteria_dusk' => appL10n.colorSetWisteriaDuskDesc,
        'matcha_forest' => appL10n.colorSetMatchaForestDesc,
        'latte_cream' => appL10n.colorSetLatteCreamDesc,
        _ => '',
      };
}

class CourseColorSets {
  const CourseColorSets._();

  static const String defaultId = 'wisteria_dusk';

  static const List<CourseColorSet> all = [
    CourseColorSet(
      id: 'pear_fresh',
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
