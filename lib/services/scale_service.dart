import 'dart:async';

/// Simple in-memory service to store pixel-to-mm scale.
class ScaleService {
  ScaleService._privateConstructor();
  static final ScaleService instance = ScaleService._privateConstructor();

  // millimeters per pixel
  double? mmPerPixel;

  Future<void> setScaleFromPixels(
      {required double objectMmWidth, required double pixelWidth}) async {
    if (pixelWidth <= 0) return;
    mmPerPixel = objectMmWidth / pixelWidth;
  }

  double? convertPixelsToMm(double pixels) {
    if (mmPerPixel == null) return null;
    return pixels * mmPerPixel!;
  }

  void clear() {
    mmPerPixel = null;
  }
}
