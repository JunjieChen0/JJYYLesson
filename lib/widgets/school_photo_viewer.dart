import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../services/gallery_saver_service.dart';

/// Shows a picture from a school site on the whole screen.
void showSchoolPhoto(BuildContext context, Uint8List bytes) {
  showDialog<void>(
    context: context,
    barrierColor: Colors.black87,
    builder: (dialogCtx) => Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(
            minScale: 1.0,
            maxScale: 5.0,
            child: Center(
              child: Image.memory(bytes, fit: BoxFit.contain),
            ),
          ),
          Positioned(
            top: 12,
            right: 12,
            child: SafeArea(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton.filledTonal(
                    tooltip: context.l10n.lostFound16,
                    icon: const Icon(Icons.download_rounded),
                    onPressed: () async {
                      final res = await GallerySaverService.saveImage(
                        bytes: bytes,
                        fileName:
                            'jjyy_swzl_${DateTime.now().millisecondsSinceEpoch}.jpg',
                      );
                      if (dialogCtx.mounted) {
                        ScaffoldMessenger.of(dialogCtx).showSnackBar(
                          SnackBar(content: Text(res.message)),
                        );
                      }
                    },
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: context.l10n.lostFound17,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(dialogCtx).pop(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
