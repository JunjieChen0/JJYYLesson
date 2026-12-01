import 'dart:io';

import 'package:flutter/widgets.dart';

Widget? buildLocalBackgroundImage(String? path, double opacity) {
  if (path == null || path.isEmpty) return null;
  final file = File(path);
  if (!file.existsSync()) return null;
  return Positioned.fill(
    child: Opacity(
      opacity: opacity,
      child: Image.file(
        file,
        fit: BoxFit.cover,
      ),
    ),
  );
}
