import 'package:material_ui/material_ui.dart';

/// Whether there is room for a second column: a tablet or a browser window,
/// not a phone on its side.
bool isWideLayout(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.width >= 840 && size.height >= 500;
}
