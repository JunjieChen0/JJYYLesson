import 'dart:ui';

import 'package:flutter/material.dart';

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
            ? const Color(0xFF18202E).withValues(alpha: 0.34)
            : Colors.white.withValues(alpha: 0.32));

    final content = padding != null
        ? Padding(padding: padding!, child: child)
        : child;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: enableShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.40 : 0.10),
                  blurRadius: 26,
                  spreadRadius: -4,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: blurSigma,
            sigmaY: blurSigma,
            tileMode: TileMode.clamp,
          ),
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
      Colors.white.withValues(alpha: isDark ? 0.06 : 0.24),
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
            Colors.white.withValues(alpha: isDark ? 0.13 : 0.48),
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
            Colors.white.withValues(alpha: isDark ? 0.05 : 0.18),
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

    // Crisp outer hairline for bright surfaces.
    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = Colors.black.withValues(alpha: (isDark ? 0.36 : 0.08) * rimOpacity);
    canvas.drawRRect(outerRRect, outerPaint);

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
        filter: ImageFilter.blur(
          sigmaX: 22,
          sigmaY: 22,
          tileMode: TileMode.clamp,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? [
                      const Color(0xFF101723).withValues(alpha: 0.42),
                      const Color(0xFF101723).withValues(alpha: 0.24),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.46),
                      Colors.white.withValues(alpha: 0.26),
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
