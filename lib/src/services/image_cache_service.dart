import 'package:flutter/painting.dart';

/// External boundary for configuring the image cache limit.
///
/// [PaintingImageCacheService] in production; replaced with a spy in tests.
abstract interface class ImageCacheService {
  /// Sets the cache size limit in megabytes.
  void setMaximumSizeMegabytes(int megabytes);
}

/// Implementation that applies to [PaintingBinding]'s global [ImageCache].
class PaintingImageCacheService implements ImageCacheService {
  const PaintingImageCacheService();

  @override
  void setMaximumSizeMegabytes(int megabytes) {
    PaintingBinding.instance.imageCache.maximumSizeBytes =
        megabytes * 1024 * 1024;
  }
}
