import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

class ThumbnailResult {
  final Uint8List bytes; // JPEG bytes
  final int width;
  final int height;
  ThumbnailResult({required this.bytes, required this.width, required this.height});
}

class ImageHelper {
  /// 원본 이미지 바이트에서 썸네일 JPEG 생성.
  /// 긴 변이 maxSize를 넘지 않도록 리사이즈, JPEG 70% 품질.
  /// 무거운 작업이라 isolate에서 실행.
  static Future<ThumbnailResult> makeThumbnail(
    Uint8List original, {
    int maxSize = 240,
    int quality = 70,
  }) async {
    return compute(_thumbnailIsolate, _ThumbnailParams(
      bytes: original,
      maxSize: maxSize,
      quality: quality,
    ));
  }

  /// 이미지 디멘션만 추출 (전체 디코드 후, 리사이즈 없이).
  static Future<({int width, int height})?> getDimensions(Uint8List bytes) async {
    return compute(_dimensionsIsolate, bytes);
  }
}

class _ThumbnailParams {
  final Uint8List bytes;
  final int maxSize;
  final int quality;
  _ThumbnailParams({required this.bytes, required this.maxSize, required this.quality});
}

ThumbnailResult _thumbnailIsolate(_ThumbnailParams p) {
  final decoded = img.decodeImage(p.bytes);
  if (decoded == null) {
    throw StateError('이미지 디코딩 실패');
  }
  final w = decoded.width;
  final h = decoded.height;
  final scale = p.maxSize / (w > h ? w : h);
  final resized = scale < 1
      ? img.copyResize(
          decoded,
          width: (w * scale).round(),
          height: (h * scale).round(),
          interpolation: img.Interpolation.linear,
        )
      : decoded;
  final jpegBytes = img.encodeJpg(resized, quality: p.quality);
  return ThumbnailResult(
    bytes: Uint8List.fromList(jpegBytes),
    width: w,
    height: h,
  );
}

({int width, int height})? _dimensionsIsolate(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  return (width: decoded.width, height: decoded.height);
}
