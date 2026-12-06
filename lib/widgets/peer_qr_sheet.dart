import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:qr/qr.dart';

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

  @override
  Widget build(BuildContext context) {
    final qrCode = QrCode.fromData(
      data: data,
      errorCorrectLevel: QrErrorCorrectLevel.M,
    );
    final qrImage = QrImage(qrCode);

    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(12),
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
      ..style = PaintingStyle.fill;

    for (var y = 0; y < count; y++) {
      for (var x = 0; x < count; x++) {
        if (qrImage.isDark(y, x)) {
          canvas.drawRect(
            Rect.fromLTWH(
              x * moduleSize,
              y * moduleSize,
              moduleSize + 0.35,
              moduleSize + 0.35,
            ),
            paint,
          );
        }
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
