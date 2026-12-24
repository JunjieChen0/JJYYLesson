import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/data/course_color_sets.dart';
import 'package:njust_schedule/utils/background_legibility.dart';
import 'package:njust_schedule/widgets/app_background.dart';

void main() {
  const pictures = <String, List<Color>>{
    'black': [Colors.black],
    'white': [Colors.white],
    'pattern': [
      Colors.black,
      Colors.white,
      Color(0xFFFF0000),
      Color(0xFF00FF00),
      Color(0xFF0000FF),
      Color(0xFF808080),
    ],
  };

  for (final brightness in Brightness.values) {
    for (final glass in [true, false]) {
      for (final entry in pictures.entries) {
        test('${entry.key} picture stays readable: $brightness glass=$glass',
            () {
          for (final set in CourseColorSets.all) {
            final scheme = ColorScheme.fromSeed(
              seedColor: set.seedColor,
              brightness: brightness,
            );
            final base = pageBaseColor(scheme, liquidGlass: glass);
            final limit = legibleOpacityLimit(
              samples: entry.value,
              base: base,
              scheme: scheme,
            );
            expect(limit, greaterThan(0.1));
            for (final slider in [0.05, 0.5, 0.8]) {
              final opacity = slider * limit / maxBackgroundOpacity;
              for (final pixel in entry.value) {
                final mixed = Color.lerp(base, pixel, opacity)!;
                expect(contrastRatio(mixed, scheme.onSurface),
                    greaterThanOrEqualTo(4.5));
                expect(contrastRatio(mixed, scheme.onSurfaceVariant),
                    greaterThanOrEqualTo(4.5));
              }
            }
          }
        });
      }
    }
  }

  test('a picture that suits the theme keeps the full strength', () {
    final scheme = ColorScheme.fromSeed(seedColor: Colors.indigo);
    expect(
      legibleOpacityLimit(
        samples: const [Colors.white],
        base: scheme.surface,
        scheme: scheme,
      ),
      maxBackgroundOpacity,
    );
  });
}
