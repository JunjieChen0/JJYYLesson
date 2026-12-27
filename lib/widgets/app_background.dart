import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../utils/background_legibility.dart';
import 'local_background_image.dart';

/// Plain colour under every page: faintly theme-tinted with Liquid Glass.
Color pageBaseColor(ColorScheme scheme, {required bool liquidGlass}) {
  if (!liquidGlass) return scheme.surface;
  final isDark = scheme.brightness == Brightness.dark;
  return Color.lerp(
    isDark ? const Color(0xFF070708) : const Color(0xFFF4F6FA),
    scheme.primaryContainer,
    isDark ? 0.10 : 0.22,
  )!;
}

/// Puts the user's picture behind every page of the app.
///
/// Sits above the Navigator: each page route draws the picture itself (so
/// page transitions never show the page underneath) and scaffolds turn
/// transparent. Without a picture nothing changes.
class AppBackground extends StatefulWidget {
  const AppBackground({
    super.key,
    required this.path,
    required this.opacity,
    required this.liquidGlass,
    required this.child,
  });

  final String? path;

  /// Slider value; the drawn opacity may be lower to keep text readable.
  final double opacity;
  final bool liquidGlass;
  final Widget child;

  /// Whether a picture is currently shown behind the pages.
  static bool isActive(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_BackgroundScope>()?.image !=
      null;

  /// Alpha for faint text: full strength over a picture, else [alpha].
  static double faintTextAlpha(BuildContext context, double alpha) =>
      isActive(context) ? 1 : alpha;

  @override
  State<AppBackground> createState() => _AppBackgroundState();
}

class _AppBackgroundState extends State<AppBackground> {
  _Picture? _picture;

  // The limit only depends on the picture and the theme, not on the slider.
  double _limit = maxBackgroundOpacity;
  (_Picture, ColorScheme, bool)? _limitKey;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(AppBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) unawaited(_load());
  }

  Future<void> _load() async {
    final path = widget.path;
    _Picture? next;
    if (path != null && path.isNotEmpty) {
      try {
        final bytes = path == AppSettings.defaultBackgroundImage
            ? Uint8List.sublistView(await rootBundle.load(path))
            : await readBackgroundImage(path);
        if (bytes != null) next = await _Picture.decode(bytes);
      } catch (_) {
        // A damaged file counts as no picture; settings then shows "not set".
      }
    }
    if (!mounted || path != widget.path) {
      next?.image.dispose();
      return;
    }
    final previous = _picture;
    if (previous == null && next == null) return;
    setState(() => _picture = next);
    WidgetsBinding.instance
        .addPostFrameCallback((_) => previous?.image.dispose());
  }

  @override
  void dispose() {
    _picture?.image.dispose();
    super.dispose();
  }

  double _limitFor(_Picture picture, ColorScheme scheme, Color base) {
    final key = (picture, scheme, widget.liquidGlass);
    if (key != _limitKey) {
      _limitKey = key;
      _limit = legibleOpacityLimit(
        samples: picture.samples,
        base: base,
        scheme: scheme,
      );
    }
    return _limit;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final picture = _picture;
    final base =
        pageBaseColor(theme.colorScheme, liquidGlass: widget.liquidGlass);
    return _BackgroundScope(
      image: picture?.image,
      base: base,
      // Scaled instead of clamped, so the whole slider range has an effect.
      opacity: picture == null
          ? 0
          : widget.opacity *
              _limitFor(picture, theme.colorScheme, base) /
              maxBackgroundOpacity,
      child: Theme(
        data: picture == null
            ? theme
            : theme.copyWith(
                // Some hints use the outline colour, too faint on a picture.
                colorScheme: theme.colorScheme.copyWith(
                  outline: theme.colorScheme.onSurfaceVariant,
                ),
                scaffoldBackgroundColor: Colors.transparent,
                pageTransitionsTheme: _pictureTransitions,
              ),
        child: widget.child,
      ),
    );
  }
}

class _Picture {
  const _Picture(this.image, this.samples);

  // About the area of a phone screen at full resolution.
  static const int _maxPixels = 4000000;
  // One sample covers roughly one character of body text.
  static const int _sampleWidth = 40;

  final ui.Image image;

  /// Distinct local colours of the picture.
  final Set<Color> samples;

  static Future<_Picture> decode(Uint8List bytes) async {
    final image = await _decode(bytes, (width, height) {
      final scale = math.min(1.0, math.sqrt(_maxPixels / (width * height)));
      return ui.TargetImageSize(width: math.max(1, (width * scale).round()));
    });
    final small = await _decode(
      bytes,
      (width, _) => ui.TargetImageSize(width: math.min(width, _sampleWidth)),
    );
    final rgba = (await small.toByteData())!.buffer.asUint8List();
    small.dispose();
    return _Picture(image, {
      for (var i = 0; i < rgba.length; i += 4)
        Color.fromARGB(255, rgba[i], rgba[i + 1], rgba[i + 2]),
    });
  }

  static Future<ui.Image> _decode(
    Uint8List bytes,
    ui.TargetImageSizeCallback size,
  ) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: size,
    );
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }
}

class _BackgroundScope extends InheritedWidget {
  const _BackgroundScope({
    required this.image,
    required this.base,
    required this.opacity,
    required super.child,
  });

  final ui.Image? image;
  final Color base;
  final double opacity;

  @override
  bool updateShouldNotify(_BackgroundScope oldWidget) =>
      image != oldWidget.image ||
      base != oldWidget.base ||
      opacity != oldWidget.opacity;
}

class _PageBackdrop extends StatelessWidget {
  const _PageBackdrop();

  @override
  Widget build(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<_BackgroundScope>()!;
    return RepaintBoundary(
      child: ColoredBox(
        color: scope.base,
        child: RawImage(
          image: scope.image,
          fit: BoxFit.cover,
          // Not `opacity`: that one is for animations and does not repaint
          // when it is given a new value.
          color: Colors.white.withValues(alpha: scope.opacity),
          colorBlendMode: BlendMode.modulate,
        ),
      ),
    );
  }
}

// Same transitions as the Material defaults, with the picture under each page.
final _pictureTransitions = PageTransitionsTheme(
  builders: {
    for (final entry in const PageTransitionsTheme().builders.entries)
      entry.key: _BackdropTransitions(entry.value),
  },
);

class _BackdropTransitions extends PageTransitionsBuilder {
  const _BackdropTransitions(this._inner);

  final PageTransitionsBuilder _inner;

  @override
  Duration get transitionDuration => _inner.transitionDuration;

  @override
  Duration get reverseTransitionDuration => _inner.reverseTransitionDuration;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      _inner.delegatedTransition;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return _inner.buildTransitions<T>(
      route,
      context,
      animation,
      secondaryAnimation,
      Stack(
        fit: StackFit.expand,
        children: [const _PageBackdrop(), child],
      ),
    );
  }
}
