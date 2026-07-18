import 'dart:math';

import '../models/slideshow_settings.dart';

/// Manages slideshow progression (current position and next display interval).
///
/// Does not touch the actual images; it only computes indices and intervals.
class SlideshowController {
  SlideshowController({
    required this.imageCount,
    required this.settings,
    Random? random,
  }) : _random = random ?? Random() {
    if (imageCount < 1) {
      throw ArgumentError.value(imageCount, 'imageCount', 'must be at least 1');
    }
  }

  /// Number of images in the slideshow.
  final int imageCount;

  /// The current settings. Replaced when returning from the settings screen.
  SlideshowSettings settings;

  final Random _random;

  int _currentIndex = 0;

  /// Index of the currently displayed image.
  int get currentIndex => _currentIndex;

  /// Advances to the next image and returns its index. After the last comes the first again.
  int advance() => _currentIndex = (_currentIndex + 1) % imageCount;

  /// Returns the display interval until the next slide.
  Duration nextInterval() => settings.intervalFor(_random);
}
