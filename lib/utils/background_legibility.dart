import 'package:material_ui/material_ui.dart';

/// Highest value of the background opacity slider.
const double maxBackgroundOpacity = 0.8;

// WCAG AA: body text, and icons / large or bold labels.
const double _bodyContrast = 4.5;
const double _accentContrast = 3.0;

double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return la > lb ? (la + 0.05) / (lb + 0.05) : (lb + 0.05) / (la + 0.05);
}

/// The strongest opacity at which text placed straight on the picture stays
/// readable over every one of its [samples], drawn on top of [base].
double legibleOpacityLimit({
  required Iterable<Color> samples,
  required Color base,
  required ColorScheme scheme,
}) {
  bool isLegible(Color sample, double opacity) {
    final mixed = Color.lerp(base, sample, opacity)!;
    return contrastRatio(mixed, scheme.onSurface) >= _bodyContrast &&
        contrastRatio(mixed, scheme.onSurfaceVariant) >= _bodyContrast &&
        contrastRatio(mixed, scheme.primary) >= _accentContrast;
  }

  var limit = maxBackgroundOpacity;
  for (final sample in samples) {
    if (isLegible(sample, limit)) continue;
    var low = 0.0;
    var high = limit;
    for (var i = 0; i < 8; i++) {
      final middle = (low + high) / 2;
      if (isLegible(sample, middle)) {
        low = middle;
      } else {
        high = middle;
      }
    }
    limit = low;
  }
  return limit;
}
