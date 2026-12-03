import 'dart:ui';

import 'package:flutter/material.dart';

const double _kLightSaturation = 1.8;
const double _kDarkSaturation = 1.5;

final ColorFilter _lightVibrancy =
    ColorFilter.matrix(_saturationMatrix(_kLightSaturation));
final ColorFilter _darkVibrancy =
    ColorFilter.matrix(_saturationMatrix(_kDarkSaturation));

/// Rec. 709 luminance-preserving saturation matrix.
List<double> _saturationMatrix(double s) {
  const lr = 0.2126, lg = 0.7152, lb = 0.0722;
  final inv = 1 - s;
  return <double>[
    lr * inv + s, lg * inv, lb * inv, 0, 0, //
    lr * inv, lg * inv + s, lb * inv, 0, 0, //
    lr * inv, lg * inv, lb * inv + s, 0, 0, //
    0, 0, 0, 1, 0,
  ];
}

/// iOS-style material filter: backdrop blur followed by a vibrancy
/// (saturation) boost, so colours behind the glass glow through instead of
/// turning grey. The colour matrix is a per-pixel op and adds negligible cost.
ImageFilter liquidGlassFilter(double sigma, {required bool isDark}) {
  return ImageFilter.compose(
    outer: isDark ? _darkVibrancy : _lightVibrancy,
    inner: ImageFilter.blur(
      sigmaX: sigma,
      sigmaY: sigma,
      tileMode: TileMode.clamp,
    ),
  );
}

/// Scroll behaviour used while Liquid Glass is on: iOS-style bounce and no
/// Android stretch. The stretch effect renders the scroll content into an
/// offscreen layer, which cuts every glass tile off from the real backdrop
/// and makes it flash dark at the scroll edges. Bounce only moves content.
class LiquidGlassScrollBehavior extends MaterialScrollBehavior {
  const LiquidGlassScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) =>
      child;

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: RangeMaintainingScrollPhysics());
}

/// Soft ambient aurora canvas placed behind transparent screens when Liquid Glass is active.
class LiquidGlassBackdrop extends StatelessWidget {
  const LiquidGlassBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseTop = isDark
        ? Color.lerp(const Color(0xFF070C14), scheme.primaryContainer, 0.24)!
        : Color.lerp(const Color(0xFFEEF4FB), scheme.primaryContainer, 0.36)!;
    final baseMid = isDark
        ? const Color(0xFF0B111C)
        : Color.lerp(const Color(0xFFF6F8FC), scheme.surface, 0.65)!;
    final baseBottom = isDark
        ? Color.lerp(const Color(0xFF0F1524), scheme.tertiaryContainer, 0.26)!
        : Color.lerp(const Color(0xFFF5F1FB), scheme.secondaryContainer, 0.38)!;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [baseTop, baseMid, baseBottom],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -85,
            left: -70,
            child: _GlowOrb(
              size: 300,
              color: scheme.primary.withValues(alpha: isDark ? 0.28 : 0.24),
            ),
          ),
          Positioned(
            top: 170,
            right: -85,
            child: _GlowOrb(
              size: 260,
              color: scheme.tertiary.withValues(alpha: isDark ? 0.24 : 0.20),
            ),
          ),
          Positioned(
            bottom: 70,
            left: -60,
            child: _GlowOrb(
              size: 250,
              color: scheme.secondary.withValues(alpha: isDark ? 0.24 : 0.22),
            ),
          ),
          Positioned(
            bottom: -60,
            left: 40,
            right: 40,
            child: Center(
              child: _GlowOrb(
                size: 260,
                color: Color.lerp(scheme.primary, scheme.tertiary, 0.45)!
                    .withValues(alpha: isDark ? 0.28 : 0.26),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

/// iOS 26-inspired Liquid Glass surface with backdrop blur, convex sheen, and double-specular rim.
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 22.0,
    this.blurSigma = 24.0,
    this.tintColor,
    this.accentColor,
    this.padding,
    this.enableShadow = true,
    this.enableTopSheen = true,
    this.rimOpacity = 1.0,
  });

  final Widget child;
  final double borderRadius;
  final double blurSigma;
  final Color? tintColor;
  final Color? accentColor;
  final EdgeInsetsGeometry? padding;
  final bool enableShadow;
  final bool enableTopSheen;
  final double rimOpacity;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);
    final baseTint = tintColor ??
        (isDark
            ? const Color(0xFF1C1C1E).withValues(alpha: 0.42)
            : Colors.white.withValues(alpha: 0.22));

    final content = padding != null
        ? Padding(padding: padding!, child: child)
        : child;

    final filter = liquidGlassFilter(blurSigma, isDark: isDark);
    // Inside a BackdropGroup (e.g. the timetable grid) sibling glass tiles
    // share one backdrop read instead of each sampling the scene separately.
    final isGrouped = BackdropGroup.of(context) != null;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: enableShadow
            ? [
                // Wide, soft ambient lift.
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.08),
                  blurRadius: 30,
                  spreadRadius: -6,
                  offset: const Offset(0, 12),
                ),
                // Tight contact shadow anchoring the edge.
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.06),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: _backdrop(
          isGrouped: isGrouped,
          filter: filter,
          child: CustomPaint(
            painter: _LiquidGlassFillPainter(
              borderRadius: borderRadius,
              baseTint: baseTint,
              isDark: isDark,
              enableTopSheen: enableTopSheen,
            ),
            foregroundPainter: _LiquidGlassRimPainter(
              borderRadius: borderRadius,
              isDark: isDark,
              accentColor: accentColor,
              rimOpacity: rimOpacity,
            ),
            child: content,
          ),
        ),
      ),
    );
  }

  static Widget _backdrop({
    required bool isGrouped,
    required ImageFilter filter,
    required Widget child,
  }) {
    return isGrouped
        ? BackdropFilter.grouped(filter: filter, child: child)
        : BackdropFilter(filter: filter, child: child);
  }
}

class _LiquidGlassFillPainter extends CustomPainter {
  const _LiquidGlassFillPainter({
    required this.borderRadius,
    required this.baseTint,
    required this.isDark,
    required this.enableTopSheen,
  });

  final double borderRadius;
  final Color baseTint;
  final bool isDark;
  final bool enableTopSheen;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(borderRadius));

    // Base translucent diagonal glass wash.
    final washTop = Color.alphaBlend(
      Colors.white.withValues(alpha: isDark ? 0.05 : 0.14),
      baseTint,
    );
    final washBottom = baseTint.withValues(
      alpha: (baseTint.a * (isDark ? 0.90 : 0.84)).clamp(0.0, 1.0),
    );
    final basePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [washTop, washBottom],
      ).createShader(rect);
    canvas.drawRRect(rrect, basePaint);

    if (enableTopSheen) {
      // Upper 52% convex specular sheen.
      final topSheenRect = Rect.fromLTWH(0, 0, size.width, size.height * 0.52);
      final topSheenPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: isDark ? 0.10 : 0.34),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(topSheenRect);
      canvas.save();
      canvas.clipRRect(rrect);
      canvas.drawRect(topSheenRect, topSheenPaint);

      // Lower 28% refractive bounce highlight.
      final bottomStart = size.height * 0.72;
      final bottomRect = Rect.fromLTWH(
        0,
        bottomStart,
        size.width,
        size.height - bottomStart,
      );
      final bottomPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Colors.white.withValues(alpha: isDark ? 0.06 : 0.14),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(bottomRect);
      canvas.drawRect(bottomRect, bottomPaint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassFillPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius ||
      oldDelegate.baseTint != baseTint ||
      oldDelegate.isDark != isDark ||
      oldDelegate.enableTopSheen != enableTopSheen;
}

class _LiquidGlassRimPainter extends CustomPainter {
  const _LiquidGlassRimPainter({
    required this.borderRadius,
    required this.isDark,
    required this.accentColor,
    required this.rimOpacity,
  });

  final double borderRadius;
  final bool isDark;
  final Color? accentColor;
  final double rimOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final outerRRect = RRect.fromRectAndRadius(
      rect.deflate(0.35),
      Radius.circular((borderRadius - 0.35).clamp(0.0, borderRadius)),
    );

    // Dark mode only: faint outer hairline separates glass from dark scenery.
    // (iOS light-mode glass has no dark outline — it reads as greyish dirt.)
    if (isDark) {
      final outerPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = Colors.black.withValues(alpha: 0.30 * rimOpacity);
      canvas.drawRRect(outerRRect, outerPaint);
    }

    // Refraction band: a few px of brighter glass hugging the edge, mimicking
    // light bending through the thicker lens rim. Brightest at the top-left
    // and bottom-right corners, matching the specular light direction.
    const bandWidth = 3.0;
    if (size.shortestSide > bandWidth * 4) {
      final bandInner = RRect.fromRectAndRadius(
        rect.deflate(bandWidth),
        Radius.circular((borderRadius - bandWidth).clamp(0.0, borderRadius)),
      );
      final bandAlpha = (isDark ? 0.07 : 0.16) * rimOpacity;
      final bandPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.4, 0.6, 1.0],
          colors: [
            Colors.white.withValues(alpha: bandAlpha),
            Colors.white.withValues(alpha: bandAlpha * 0.25),
            Colors.white.withValues(alpha: bandAlpha * 0.25),
            Colors.white.withValues(alpha: bandAlpha * 0.8),
          ],
        ).createShader(rect);
      canvas.drawDRRect(outerRRect, bandInner, bandPaint);
    }

    // Directional double-specular inner rim.
    final innerRRect = RRect.fromRectAndRadius(
      rect.deflate(0.7),
      Radius.circular((borderRadius - 0.7).clamp(0.0, borderRadius)),
    );
    final midTint = accentColor ?? Colors.white;
    final rimColors = isDark
        ? [
            Colors.white.withValues(alpha: 0.46 * rimOpacity),
            midTint.withValues(alpha: 0.14 * rimOpacity),
            Colors.white.withValues(alpha: 0.06 * rimOpacity),
            Colors.white.withValues(alpha: 0.28 * rimOpacity),
          ]
        : [
            Colors.white.withValues(alpha: 0.95 * rimOpacity),
            midTint.withValues(alpha: 0.26 * rimOpacity),
            Colors.white.withValues(alpha: 0.14 * rimOpacity),
            Colors.white.withValues(alpha: 0.80 * rimOpacity),
          ];

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0.0, 0.34, 0.66, 1.0],
        colors: rimColors,
      ).createShader(rect);
    canvas.drawRRect(innerRRect, rimPaint);

    // Subtle horizontal specular catchlight along the top edge.
    final horizontalInset = (borderRadius * 0.65).clamp(6.0, size.width * 0.25);
    if (size.width > horizontalInset * 2 + 8) {
      final topLineRect = Rect.fromLTWH(
        horizontalInset,
        1.1,
        size.width - horizontalInset * 2,
        1.0,
      );
      final catchlightPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: (isDark ? 0.22 : 0.65) * rimOpacity),
            Colors.white.withValues(alpha: (isDark ? 0.38 : 0.88) * rimOpacity),
            Colors.white.withValues(alpha: (isDark ? 0.22 : 0.65) * rimOpacity),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(topLineRect);
      canvas.drawLine(
        Offset(horizontalInset, 1.25),
        Offset(size.width - horizontalInset, 1.25),
        catchlightPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassRimPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius ||
      oldDelegate.isDark != isDark ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.rimOpacity != rimOpacity;
}

/// Switches cleanly between frosted Liquid Glass panel and Material Card.
class LiquidGlassCard extends StatelessWidget {
  const LiquidGlassCard({
    super.key,
    required this.enabled,
    required this.child,
    this.borderRadius = 20,
    this.blurSigma = 20,
    this.tintColor,
    this.accentColor,
    this.cardColor,
    this.cardShape,
    this.padding,
    this.margin = const EdgeInsets.symmetric(vertical: 4),
  });

  final bool enabled;
  final Widget child;
  final double borderRadius;
  final double blurSigma;
  final Color? tintColor;
  final Color? accentColor;
  final Color? cardColor;
  final ShapeBorder? cardShape;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final inner = padding != null ? Padding(padding: padding!, child: child) : child;
    if (!enabled) {
      return Card(
        color: cardColor,
        shape: cardShape,
        margin: margin,
        child: inner,
      );
    }

    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: LiquidGlassSurface(
        borderRadius: borderRadius,
        blurSigma: blurSigma,
        tintColor: tintColor,
        accentColor: accentColor,
        child: Material(
          type: MaterialType.transparency,
          child: inner,
        ),
      ),
    );
  }
}

/// Frosted backdrop for AppBar.flexibleSpace when Liquid Glass is active.
class LiquidGlassAppBarBackground extends StatelessWidget {
  const LiquidGlassAppBarBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRect(
      child: BackdropFilter(
        filter: liquidGlassFilter(22, isDark: isDark),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? [
                      const Color(0xFF1C1C1E).withValues(alpha: 0.46),
                      const Color(0xFF1C1C1E).withValues(alpha: 0.28),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.40),
                      Colors.white.withValues(alpha: 0.20),
                    ],
            ),
            border: Border(
              bottom: BorderSide(
                color: Colors.white.withValues(alpha: isDark ? 0.16 : 0.70),
                width: 0.8,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
