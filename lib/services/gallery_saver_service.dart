import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';

class GallerySaveResult {
  const GallerySaveResult({
    required this.saved,
    required this.message,
    this.location = '',
  });

  final bool saved;
  final String message;
  final String location;
}

/// Saves image bytes to the Android MediaStore Pictures gallery via native channel.
class GallerySaverService {
  const GallerySaverService._();

  static const MethodChannel _channel = MethodChannel(
    'com.junjie.jjyylesson/updater',
  );

  static Future<GallerySaveResult> saveImage({
    required Uint8List bytes,
    required String fileName,
    String mimeType = 'image/jpeg',
  }) async {
    if (bytes.isEmpty) {
      return GallerySaveResult(saved: false, message: appL10n.gallerySaveEmpty);
    }
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return GallerySaveResult(
        saved: false,
        message: appL10n.gallerySaveAndroidOnly,
      );
    }

    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'saveImageToGallery',
        <String, dynamic>{
          'bytes': bytes,
          'fileName': fileName,
          'mimeType': mimeType,
        },
      );
      final saved = res?['saved'] == true;
      final location = (res?['location'] ?? '').toString().trim();
      if (saved) {
        return GallerySaveResult(
          saved: true,
          location: location,
          message: location.isNotEmpty
              ? appL10n.gallerySavedTo(location)
              : appL10n.gallerySaved,
        );
      }
      return GallerySaveResult(saved: false, message: appL10n.gallerySaveFailed);
    } on PlatformException catch (e) {
      return GallerySaveResult(
        saved: false,
        message: appL10n.gallerySaveFailedDetail(e.message ?? e.code),
      );
    } catch (e) {
      return GallerySaveResult(
        saved: false,
        message: appL10n.gallerySaveFailedDetail('$e'),
      );
    }
  }
}
