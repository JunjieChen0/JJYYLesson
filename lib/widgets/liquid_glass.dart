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
        : Color.lerp(const Color(0xFFEEF4FB), scheme.primaryContainer, 0.34)!;
    final baseMid = isDark
        ? const Color(0xFF0B111C)
        : Color.lerp(const Color(0xFFF6F8FC), scheme.surface, 0.68)!;
    final baseBottom = isDark
        ? Color.lerp(const Color(0xFF0F1524), scheme.tertiaryContainer, 0.26)!
        : Color.lerp(const Color(0xFFF5F1FB), scheme.secondaryContainer, 0.34)!;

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
            top: -120,
            left: -100,
            child: _GlowOrb(
              size: 420,
              color: scheme.primary.withValues(alpha: isDark ? 0.22 : 0.16),
            ),
          ),
          Positioned(
            top: 150,
            right: -130,
            child: _GlowOrb(
              size: 380,
              color: scheme.tertiary.withValues(alpha: isDark ? 0.19 : 0.15),
            ),
          ),
          Positioned(
            bottom: 40,
            left: -110,
            child: _GlowOrb(
              size: 360,
              color: scheme.secondary.withValues(alpha: isDark ? 0.20 : 0.16),
            ),
          ),
          Positioned(
            bottom: -110,
            left: 10,
            right: 10,
            child: Center(
              child: _GlowOrb(
                size: 440,
                color: Color.lerp(scheme.primary, scheme.tertiary, 0.45)!
                    .withValues(alpha: isDark ? 0.22 : 0.18),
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
            stops: const [0.0, 0.45, 1.0],
            colors: [
              color,
              color.withValues(alpha: color.a * 0.35),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}

/// iOS 26-inspired Liquid Glass surface with organic Fresnel edge lighting and smooth glass sheen.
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
    this.elevationScale = 1.0,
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
  final double elevationScale;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);
    final baseTint = tintColor ??
        (isDark
            ? const Color(0xFF171E2B).withValues(alpha: 0.34)
            : Colors.white.withValues(alpha: 0.38));

    final content = padding != null
        ? Padding(padding: padding!, child: child)
        : child;

    final clampedScale = elevationScale.clamp(0.0, 1.0);
    final hasShadow = enableShadow && clampedScale > 0.0;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: hasShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: (isDark ? 0.30 : 0.065) * clampedScale,
                  ),
                  blurRadius: 28 * clampedScale.clamp(0.4, 1.0),
                  spreadRadius: -6,
                  offset: Offset(0, 9 * clampedScale),
                ),
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: (isDark ? 0.16 : 0.032) * clampedScale,
                  ),
                  blurRadius: 8,
                  offset: Offset(0, 2 * clampedScale),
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

    // Continuous diagonal translucent glass body wash.
    final washTop = Color.alphaBlend(
      Colors.white.withValues(alpha: isDark ? 0.045 : 0.14),
      baseTint,
    );
    final washBottom = baseTint.withValues(
      alpha: (baseTint.a * 0.92).clamp(0.0, 1.0),
    );
    final basePaint = Paint()
      ..shader = LinearGradient(
        begin: const Alignment(-0.85, -1.0),
        end: const Alignment(0.85, 1.0),
        colors: [washTop, washBottom],
      ).createShader(rect);
    canvas.drawRRect(rrect, basePaint);

    if (enableTopSheen) {
      canvas.save();
      canvas.clipRRect(rrect);

      // Continuous elliptical radial sheen anchored above top-left (no abrupt seam).
      final sheenPaint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -1.15),
          radius: 1.55,
          stops: const [0.0, 0.45, 1.0],
          colors: [
            Colors.white.withValues(alpha: isDark ? 0.08 : 0.22),
            Colors.white.withValues(alpha: isDark ? 0.025 : 0.06),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(rect);
      canvas.drawRRect(rrect, sheenPaint);

      // Subtle bottom internal light scatter.
      final bouncePaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: const Alignment(0, 0.45),
          colors: [
            Colors.white.withValues(alpha: isDark ? 0.03 : 0.09),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(rect);
      canvas.drawRRect(rrect, bouncePaint);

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
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(borderRadius));
    final outerRRect = RRect.fromRectAndRadius(
      rect.deflate(0.25),
      Radius.circular((borderRadius - 0.25).clamp(0.0, borderRadius)),
    );

    // Whisper-fine outer separation hairline.
    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5
      ..color = Colors.black.withValues(
        alpha: (isDark ? 0.24 : 0.055) * rimOpacity,
      );
    canvas.drawRRect(outerRRect, outerPaint);

    // Soft feathered inner rim bloom suggesting curved glass thickness.
    canvas.save();
    canvas.clipRRect(rrect);
    final bloomPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2)
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0.0, 0.42, 0.72, 1.0],
        colors: [
          Colors.white.withValues(alpha: (isDark ? 0.10 : 0.26) * rimOpacity),
          Colors.white.withValues(alpha: 0),
          Colors.white.withValues(alpha: 0),
          Colors.white.withValues(alpha: (isDark ? 0.04 : 0.10) * rimOpacity),
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect, bloomPaint);
    canvas.restore();

    // Delicate directional Fresnel bevel stroke.
    final innerRRect = RRect.fromRectAndRadius(
      rect.deflate(0.65),
      Radius.circular((borderRadius - 0.65).clamp(0.0, borderRadius)),
    );
    final midTint = accentColor ?? Colors.white;
    final rimColors = isDark
        ? [
            Colors.white.withValues(alpha: 0.32 * rimOpacity),
            midTint.withValues(alpha: 0.09 * rimOpacity),
            Colors.white.withValues(alpha: 0.04 * rimOpacity),
            Colors.white.withValues(alpha: 0.16 * rimOpacity),
          ]
        : [
            Colors.white.withValues(alpha: 0.76 * rimOpacity),
            midTint.withValues(alpha: 0.14 * rimOpacity),
            Colors.white.withValues(alpha: 0.08 * rimOpacity),
            Colors.white.withValues(alpha: 0.46 * rimOpacity),
          ];

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.95
      ..shader = LinearGradient(
        begin: const Alignment(-0.9, -1.0),
        end: const Alignment(0.9, 1.0),
        stops: const [0.0, 0.30, 0.70, 1.0],
        colors: rimColors,
      ).createShader(rect);
    canvas.drawRRect(innerRRect, rimPaint);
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
        elevationScale: 0.45,
        rimOpacity: 0.85,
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
                      const Color(0xFF101723).withValues(alpha: 0.38),
                      const Color(0xFF101723).withValues(alpha: 0.22),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.48),
                      Colors.white.withValues(alpha: 0.30),
                    ],
            ),
            border: Border(
              bottom: BorderSide(
                color: Colors.white.withValues(alpha: isDark ? 0.11 : 0.48),
                width: 0.65,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
