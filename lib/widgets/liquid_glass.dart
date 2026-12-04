import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

const double _kLightSaturation = 1.8;
const double _kDarkSaturation = 1.6;
// Light glass lifts what's behind it toward white; dark glass dims it.
// Both mirror how iOS materials keep foreground content legible.
const double _kLightLift = 0.12;
const double _kDarkDim = 0.78;

final ColorFilter _lightVibrancy = ColorFilter.matrix(
  _vibrancyMatrix(
    saturation: _kLightSaturation,
    scale: 1 - _kLightLift,
    offset: _kLightLift,
  ),
);
final ColorFilter _darkVibrancy = ColorFilter.matrix(
  _vibrancyMatrix(saturation: _kDarkSaturation, scale: _kDarkDim),
);

/// Rec. 709 luminance-preserving saturation, then `c * scale + offset`
/// (offset in 0..1, converted to the matrix's 0..255 units).
List<double> _vibrancyMatrix({
  required double saturation,
  double scale = 1,
  double offset = 0,
}) {
  const lr = 0.2126, lg = 0.7152, lb = 0.0722;
  final s = saturation;
  final inv = 1 - s;
  final o = offset * 255;
  return <double>[
    (lr * inv + s) * scale, lg * inv * scale, lb * inv * scale, 0, o, //
    lr * inv * scale, (lg * inv + s) * scale, lb * inv * scale, 0, o, //
    lr * inv * scale, lg * inv * scale, (lb * inv + s) * scale, 0, o, //
    0, 0, 0, 1, 0,
  ];
}

/// iOS-style material filter: backdrop blur followed by a vibrancy
/// (saturation) boost plus a light lift / dark dim, so colours behind the
/// glass glow through instead of turning grey. The colour matrix is a
/// per-pixel op and adds negligible cost.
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
    // Dark: near-black neutral base (iOS), colour comes from the orbs only.
    final baseTop = isDark
        ? Color.lerp(const Color(0xFF050506), scheme.primaryContainer, 0.16)!
        : Color.lerp(const Color(0xFFEEF4FB), scheme.primaryContainer, 0.36)!;
    final baseMid = isDark
        ? const Color(0xFF070708)
        : Color.lerp(const Color(0xFFF6F8FC), scheme.surface, 0.65)!;
    final baseBottom = isDark
        ? Color.lerp(const Color(0xFF09090B), scheme.tertiaryContainer, 0.18)!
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
              color: scheme.primary.withValues(alpha: isDark ? 0.34 : 0.24),
            ),
          ),
          Positioned(
            top: 170,
            right: -85,
            child: _GlowOrb(
              size: 260,
              color: scheme.tertiary.withValues(alpha: isDark ? 0.30 : 0.20),
            ),
          ),
          Positioned(
            bottom: 70,
            left: -60,
            child: _GlowOrb(
              size: 250,
              color: scheme.secondary.withValues(alpha: isDark ? 0.30 : 0.22),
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
                    .withValues(alpha: isDark ? 0.34 : 0.26),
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
    this.refraction = false,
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

  /// Bends the backdrop around the rim with a fragment shader (Impeller
  /// only; silently plain glass elsewhere). Costs an extra full-surface
  /// shader pass, so reserve it for a single hero element like the nav bar.
  final bool refraction;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);
    // The backdrop filter already lifts (light) / dims (dark) the scene, so
    // the default tint stays thin: iOS glass reads as a faintly lit pane, not
    // a coloured sheet.
    final baseTint = tintColor ??
        (isDark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.white.withValues(alpha: 0.12));

    final content = padding != null
        ? Padding(padding: padding!, child: child)
        : child;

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
                  color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.08),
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
          refraction: refraction,
          borderRadius: borderRadius,
          blurSigma: blurSigma,
          isDark: isDark,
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
    required bool refraction,
    required double borderRadius,
    required double blurSigma,
    required bool isDark,
    required Widget child,
  }) {
    if (isGrouped) {
      return BackdropFilter.grouped(
        filter: liquidGlassFilter(blurSigma, isDark: isDark),
        child: child,
      );
    }
    if (refraction) {
      return _RefractionBackdrop(
        blurSigma: blurSigma,
        isDark: isDark,
        borderRadius: borderRadius,
        child: child,
      );
    }
    return BackdropFilter(
      filter: liquidGlassFilter(blurSigma, isDark: isDark),
      child: child,
    );
  }
}

/// Backdrop that runs Gaussian blur and then the edge-refraction + vibrancy
/// fragment shader directly outside the blur (no intermediate ColorFilter).
/// Falls back to [liquidGlassFilter] until the shader loads and the glass has
/// a non-empty rect, or when Impeller shader filters are unavailable.
class _RefractionBackdrop extends StatefulWidget {
  const _RefractionBackdrop({
    required this.blurSigma,
    required this.isDark,
    required this.borderRadius,
    required this.child,
  });

  final double blurSigma;
  final bool isDark;
  final double borderRadius;
  final Widget child;

  @override
  State<_RefractionBackdrop> createState() => _RefractionBackdropState();
}

class _RefractionBackdropState extends State<_RefractionBackdrop> {
  static const _asset = 'shaders/liquid_glass_refraction.frag';
  // Logical pixels; scaled by the device pixel ratio for the shader.
  static const _bandWidth = 14.0;
  static const _strength = 7.0;
  static const _dispersion = 1.2;

  static Future<FragmentProgram?>? _loading;
  static FragmentProgram? _program;

  FragmentShader? _shader;
  ImageFilter? _cachedFilter;
  ({
    Rect rect,
    double dpr,
    double borderRadius,
    double blurSigma,
    bool isDark,
  })? _cachedKey;
  Rect? _globalRect;
  bool _measureScheduled = false;

  static Future<FragmentProgram?> _load() {
    return _loading ??= () async {
      if (!ImageFilter.isShaderFilterSupported) return null;
      try {
        return _program = await FragmentProgram.fromAsset(_asset);
      } catch (error, stack) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'liquid_glass',
            context: ErrorDescription(
              'loading the refraction shader; using plain glass instead',
            ),
          ),
        );
        return null;
      }
    }();
  }

  @override
  void initState() {
    super.initState();
    if (_program == null) {
      _load().then((program) {
        if (program != null && mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _shader?.dispose();
    _shader = null;
    _cachedFilter = null;
    _cachedKey = null;
    super.dispose();
  }

  void _scheduleMeasure() {
    if (_measureScheduled) return;
    _measureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback(_measure);
  }

  /// The shader needs the glass's on-screen rect so SDF distance aligns with
  /// FlutterFragCoord().xy in screen physical pixels.
  void _measure(Duration _) {
    _measureScheduled = false;
    if (!mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    if (rect != _globalRect) setState(() => _globalRect = rect);
  }

  ImageFilter _buildFilter(
    FragmentProgram program,
    ({
      Rect rect,
      double dpr,
      double borderRadius,
      double blurSigma,
      bool isDark,
    }) key,
  ) {
    if (key == _cachedKey && _cachedFilter != null) {
      return _cachedFilter!;
    }

    final oldShader = _shader;
    final rect = key.rect;
    final dpr = key.dpr;
    // Uniform 0-1 (u_size) is filled in by the engine.
    final shader = program.fragmentShader()
      ..setFloat(2, rect.left * dpr)
      ..setFloat(3, rect.top * dpr)
      ..setFloat(4, rect.width * dpr)
      ..setFloat(5, rect.height * dpr)
      ..setFloat(6, key.borderRadius * dpr)
      ..setFloat(7, _bandWidth * dpr)
      ..setFloat(8, _strength * dpr)
      ..setFloat(9, _dispersion * dpr)
      ..setFloat(10, key.isDark ? _kDarkSaturation : _kLightSaturation)
      ..setFloat(11, key.isDark ? _kDarkDim : 1 - _kLightLift)
      ..setFloat(12, key.isDark ? 0.0 : _kLightLift);

    final filter = ImageFilter.compose(
      outer: ImageFilter.shader(shader, filterQuality: FilterQuality.low),
      inner: ImageFilter.blur(
        sigmaX: key.blurSigma,
        sigmaY: key.blurSigma,
        tileMode: TileMode.clamp,
      ),
    );

    _shader = shader;
    _cachedFilter = filter;
    _cachedKey = key;

    if (oldShader != null) {
      // Dispose after updateRenderObject swaps out the previous filter.
      WidgetsBinding.instance.addPostFrameCallback((_) => oldShader.dispose());
    }

    return filter;
  }

  @override
  Widget build(BuildContext context) {
    _scheduleMeasure();
    final program = _program;
    final rect = _globalRect;
    if (program == null || rect == null || rect.isEmpty) {
      return BackdropFilter(
        filter: liquidGlassFilter(widget.blurSigma, isDark: widget.isDark),
        child: widget.child,
      );
    }

    final dpr = MediaQuery.devicePixelRatioOf(context);
    final key = (
      rect: rect,
      dpr: dpr,
      borderRadius: widget.borderRadius,
      blurSigma: widget.blurSigma,
      isDark: widget.isDark,
    );

    return BackdropFilter(
      filter: _buildFilter(program, key),
      child: widget.child,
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
      Colors.white.withValues(alpha: isDark ? 0.04 : 0.08),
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

    // Thickness: a thin inner shade along the bottom edge, like light
    // falling off through the underside of a lens. Painted behind content.
    final shadeHeight = math.min(14.0, size.height * 0.35);
    final shadeRect = Rect.fromLTWH(
      0,
      size.height - shadeHeight,
      size.width,
      shadeHeight,
    );
    final shadePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.black.withValues(alpha: 0),
          Colors.black.withValues(alpha: isDark ? 0.18 : 0.05),
        ],
      ).createShader(shadeRect);
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(shadeRect, shadePaint);
    canvas.restore();

    if (enableTopSheen) {
      // Upper 52% convex specular sheen.
      final topSheenRect = Rect.fromLTWH(0, 0, size.width, size.height * 0.52);
      final topSheenPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: isDark ? 0.08 : 0.22),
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
            Colors.white.withValues(alpha: isDark ? 0.04 : 0.10),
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

    // No dark outline in either mode: iOS separates glass from its
    // surroundings purely with the bright specular rim.
    final dimTint = accentColor ?? Colors.white;

    // Refraction band: a few px of brighter glass hugging the edge, mimicking
    // light bending through the thicker lens rim.
    const bandWidth = 3.0;
    if (size.shortestSide > bandWidth * 4) {
      final bandInner = RRect.fromRectAndRadius(
        rect.deflate(bandWidth),
        Radius.circular((borderRadius - bandWidth).clamp(0.0, borderRadius)),
      );
      final bandAlpha = (isDark ? 0.08 : 0.16) * rimOpacity;
      final bandPaint = Paint()
        ..shader = _specularSweep(
          rect,
          peak: bandAlpha,
          secondary: bandAlpha * 0.8,
          floor: bandAlpha * 0.2,
          dimTint: Colors.white,
        );
      canvas.drawDRRect(outerRRect, bandInner, bandPaint);
    }

    // Specular rim: light hits the top-left and bottom-right corners, while
    // the opposite corners fall almost dark — computed per shape so wide
    // bars and small tiles both peak at their real corners.
    final innerRRect = RRect.fromRectAndRadius(
      rect.deflate(0.7),
      Radius.circular((borderRadius - 0.7).clamp(0.0, borderRadius)),
    );
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35
      ..shader = _specularSweep(
        rect,
        peak: (isDark ? 0.55 : 0.95) * rimOpacity,
        secondary: (isDark ? 0.34 : 0.78) * rimOpacity,
        floor: (isDark ? 0.06 : 0.14) * rimOpacity,
        dimTint: dimTint,
      );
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

  /// Angular highlight around the shape centre: [peak] at the top-left
  /// corner, [secondary] at the bottom-right, [floor] (tinted) at the other
  /// two corners.
  static Shader _specularSweep(
    Rect rect, {
    required double peak,
    required double secondary,
    required double floor,
    required Color dimTint,
  }) {
    const twoPi = 2 * math.pi;
    // Angle of the bottom-right corner (y points down, clockwise sweep).
    final a = math.atan2(rect.height / 2, rect.width / 2);
    final edge = (secondary + floor) / 2;
    return SweepGradient(
      stops: [
        0,
        a / twoPi, // bottom-right
        (math.pi - a) / twoPi, // bottom-left
        (math.pi + a) / twoPi, // top-left
        (twoPi - a) / twoPi, // top-right
        1,
      ],
      colors: [
        Colors.white.withValues(alpha: edge),
        Colors.white.withValues(alpha: secondary),
        dimTint.withValues(alpha: floor),
        Colors.white.withValues(alpha: peak),
        dimTint.withValues(alpha: floor),
        Colors.white.withValues(alpha: edge),
      ],
    ).createShader(rect);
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
        // iOS 26 bars have no divider: the tint thins out toward the bottom
        // edge so scrolled content dissolves under the bar.
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? [
                      Colors.black.withValues(alpha: 0.34),
                      Colors.black.withValues(alpha: 0.04),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.42),
                      Colors.white.withValues(alpha: 0.06),
                    ],
            ),
          ),
        ),
      ),
    );
  }
}
