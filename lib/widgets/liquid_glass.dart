import 'dart:ui';

import 'package:flutter/material.dart';

/// Soft ambient gradient canvas placed behind transparent screens when Liquid Glass is active.
class LiquidGlassBackdrop extends StatelessWidget {
  const LiquidGlassBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseTop = isDark
        ? Color.lerp(const Color(0xFF0B1118), scheme.primaryContainer, 0.28)!
        : Color.lerp(const Color(0xFFF4F8FC), scheme.primaryContainer, 0.42)!;
    final baseBottom = isDark
        ? Color.lerp(const Color(0xFF0E1520), scheme.tertiaryContainer, 0.24)!
        : Color.lerp(const Color(0xFFFDFBFF), scheme.secondaryContainer, 0.36)!;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [baseTop, scheme.surface, baseBottom],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -90,
            left: -70,
            child: _GlowOrb(
              size: 280,
              color: scheme.primary.withValues(alpha: isDark ? 0.24 : 0.22),
            ),
          ),
          Positioned(
            top: 180,
            right: -85,
            child: _GlowOrb(
              size: 250,
              color: scheme.tertiary.withValues(alpha: isDark ? 0.20 : 0.18),
            ),
          ),
          Positioned(
            bottom: -95,
            left: 35,
            child: _GlowOrb(
              size: 270,
              color: scheme.secondary.withValues(alpha: isDark ? 0.22 : 0.20),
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

/// Reusable frosted Liquid Glass surface with backdrop blur, specular highlight, and rim border.
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 20,
    this.blurSigma = 18,
    this.tintColor,
    this.borderColor,
    this.padding,
    this.enableShadow = true,
  });

  final Widget child;
  final double borderRadius;
  final double blurSigma;
  final Color? tintColor;
  final Color? borderColor;
  final EdgeInsetsGeometry? padding;
  final bool enableShadow;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(borderRadius);
    final baseTint =
        tintColor ?? scheme.surface.withValues(alpha: isDark ? 0.48 : 0.62);
    final highlightTop =
        Colors.white.withValues(alpha: isDark ? 0.14 : 0.52);
    final highlightBottom =
        baseTint.withValues(alpha: isDark ? 0.40 : 0.44);
    final rim =
        borderColor ?? Colors.white.withValues(alpha: isDark ? 0.20 : 0.78);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: enableShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.26 : 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.alphaBlend(highlightTop, baseTint),
                  highlightBottom,
                ],
              ),
              border: Border.all(color: rim, width: 1.0),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
