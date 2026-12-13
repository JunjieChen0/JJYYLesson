import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../l10n/l10n.dart';

/// Crisp offline QR matrix renderer built on top of `package:qr`.
class QrMatrixWidget extends StatelessWidget {
  const QrMatrixWidget({
    super.key,
    required this.data,
    this.size = 216,
    this.foregroundColor = Colors.black,
    this.backgroundColor = Colors.white,
  });

  final String data;
  final double size;
  final Color foregroundColor;
  final Color backgroundColor;

  /// Builds a [QrImage] preferring ECC-M and falling back to ECC-L when data
  /// approaches Version 40 limits; returns `null` if [data] exceeds QR capacity.
  static QrImage? tryBuildQrImage(String data) {
    for (final level in const [QrErrorCorrectLevel.M, QrErrorCorrectLevel.L]) {
      try {
        final qrCode = QrCode.fromData(
          data: data,
          errorCorrectLevel: level,
        );
        return QrImage(qrCode);
      } catch (_) {
        // Retry with lower error correction or report overflow below.
      }
    }
    return null;
  }

  /// Whether [data] fits within QR Code Version 40 capacity.
  static bool canEncode(String data) => tryBuildQrImage(data) != null;

  /// ISO/IEC 18004 recommends at least a 4-module quiet zone around the matrix.
  @visibleForTesting
  static double computeQuietPadding(double size, int moduleCount) {
    if (size <= 0 || moduleCount <= 0) return 12.0;
    return math.max(12.0, size * 4.0 / (moduleCount + 8));
  }

  @override
  Widget build(BuildContext context) {
    final qrImage = tryBuildQrImage(data);
    if (qrImage == null) {
      return Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.qr_code_2_rounded,
              size: 40,
              color: Colors.black45,
            ),
            const SizedBox(height: 10),
            Text(
              context.l10n.peerQrOverflowHint,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black87,
                height: 1.35,
              ),
            ),
          ],
        ),
      );
    }

    final quietPadding = computeQuietPadding(size, qrImage.moduleCount);
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(quietPadding),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: CustomPaint(
        painter: _QrCodePainter(
          qrImage: qrImage,
          foregroundColor: foregroundColor,
        ),
      ),
    );
  }
}

class _QrCodePainter extends CustomPainter {
  const _QrCodePainter({
    required this.qrImage,
    required this.foregroundColor,
  });

  final QrImage qrImage;
  final Color foregroundColor;

  @override
  void paint(Canvas canvas, Size size) {
    final count = qrImage.moduleCount;
    if (count <= 0) return;
    final moduleSize = size.width / count;
    final paint = Paint()
      ..color = foregroundColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;

    for (var y = 0; y < count; y++) {
      final top = y * moduleSize;
      final bottom = (y + 1) * moduleSize;
      var x = 0;
      while (x < count) {
        if (!qrImage.isDark(y, x)) {
          x++;
          continue;
        }
        final startX = x;
        while (x < count && qrImage.isDark(y, x)) {
          x++;
        }
        canvas.drawRect(
          Rect.fromLTRB(startX * moduleSize, top, x * moduleSize, bottom),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrCodePainter oldDelegate) =>
      oldDelegate.qrImage != qrImage ||
      oldDelegate.foregroundColor != foregroundColor;
}

/// Captures a [RepaintBoundary] widget to PNG bytes for gallery export.
Future<List<int>?> captureBoundaryPngBytes(
  GlobalKey boundaryKey, {
  double pixelRatio = 3.0,
}) async {
  final ctx = boundaryKey.currentContext;
  if (ctx == null) return null;
  final boundary = ctx.findRenderObject() as RenderRepaintBoundary?;
  if (boundary == null) return null;
  final image = await boundary.toImage(pixelRatio: pixelRatio);
  try {
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}
