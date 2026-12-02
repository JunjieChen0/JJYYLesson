import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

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
      return const GallerySaveResult(saved: false, message: '图片数据为空');
    }
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const GallerySaveResult(
        saved: false,
        message: '仅 Android 端支持保存到系统相册',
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
          message: location.isNotEmpty ? '已保存到 $location' : '已保存到系统相册',
        );
      }
      return const GallerySaveResult(saved: false, message: '保存图片失败');
    } on PlatformException catch (e) {
      return GallerySaveResult(
        saved: false,
        message: '保存图片失败: ${e.message ?? e.code}',
      );
    } catch (e) {
      return GallerySaveResult(saved: false, message: '保存图片失败: $e');
    }
  }
}
