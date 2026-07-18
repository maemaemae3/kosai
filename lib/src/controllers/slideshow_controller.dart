import 'dart:math';

import '../models/slideshow_settings.dart';

/// Manages slideshow progression (current position and next display interval).
///
/// Does not touch the actual images; it only computes indices and intervals.
/// Playback order follows [SlideshowSettings.shuffleOrder]; even when
/// shuffled, each cycle shows every image exactly once.
class SlideshowController {
  SlideshowController({
    required this.imageCount,
    required this._settings,
    Random? random,
  }) : _random = random ?? Random() {
    if (imageCount < 1) {
      throw ArgumentError.value(imageCount, 'imageCount', 'must be at least 1');
    }
    _order = _newOrder();
  }

  /// Number of images in the slideshow.
  final int imageCount;

  final Random _random;

  SlideshowSettings _settings;

  /// The current settings.
  SlideshowSettings get settings => _settings;

  /// Replaces the settings. When shuffle mode changes, the upcoming playback
  /// rebuilds the playback order while keeping the currently displayed image.
  set settings(SlideshowSettings value) {
    final shuffleChanged = value.shuffleOrder != _settings.shuffleOrder;
    _settings = value;
    if (shuffleChanged) {
      final displayed = currentIndex;
      _order = _newOrder();
      if (_settings.shuffleOrder) {
        // Move the current image to the front and continue cycling from there
        final i = _order.indexOf(displayed);
        _order[i] = _order[0];
        _order[0] = displayed;
        _position = 0;
      } else {
        _position = displayed;
      }
    }
  }

  /// Playback order (the sequence of image indices). Identity 0,1,2,... when shuffle is off.
  late List<int> _order;

  int _position = 0;

  /// Index of the currently displayed image.
  int get currentIndex => _order[_position];

  /// Advances to the next image and returns its index.
  ///
  /// After the last comes the first again. When shuffled, the order is rebuilt each cycle,
  /// so the same image is not shown twice in a row across the boundary.
  int advance() {
    _position++;
    if (_position >= imageCount) {
      final lastShown = _order[imageCount - 1];
      _position = 0;
      if (_settings.shuffleOrder) {
        _order = _newOrder();
        if (imageCount > 1 && _order[0] == lastShown) {
          _order[0] = _order[imageCount - 1];
          _order[imageCount - 1] = lastShown;
        }
      }
    }
    return currentIndex;
  }

  /// Returns the display interval until the next slide.
  Duration nextInterval() => _settings.intervalFor(_random);

  List<int> _newOrder() {
    final order = List.generate(imageCount, (i) => i);
    if (_settings.shuffleOrder) {
      order.shuffle(_random);
    }
    return order;
  }
}
