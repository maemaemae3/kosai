import 'dart:math';

import '../models/slideshow_settings.dart';

/// Manages slideshow progression (current position and next display interval).
///
/// Does not touch the actual images; it only computes indices and intervals.
/// Keeps the display order as history: [goBack] rewinds, [advance]
/// re-advances through the history before moving on to a new image, and [removeCurrent]
/// can remove the current image from playback.
/// Playback order follows [SlideshowSettings.shuffleOrder]; even when
/// shuffled, each cycle shows every image exactly once.
class SlideshowController {
  SlideshowController({
    required this._imageCount,
    required this._settings,
    int initialIndex = 0,
    Random? random,
  }) : _random = random ?? Random() {
    if (_imageCount < 1) {
      throw ArgumentError.value(
        _imageCount,
        'imageCount',
        'must be at least 1',
      );
    }
    if (initialIndex < 0 || initialIndex >= _imageCount) {
      throw RangeError.range(initialIndex, 0, _imageCount - 1, 'initialIndex');
    }
    _upcoming = _newCycle()..remove(initialIndex);
    if (!_settings.shuffleOrder) {
      // Rotate so sequential playback continues forward from the initial
      // image and wraps around, instead of restarting at the first image.
      _upcoming = [
        ..._upcoming.sublist(initialIndex),
        ..._upcoming.sublist(0, initialIndex),
      ];
    }
    _history.add(initialIndex);
  }

  int _imageCount;

  /// Number of images in the slideshow. Decreases via [removeCurrent].
  int get imageCount => _imageCount;

  final Random _random;

  SlideshowSettings _settings;

  /// The current settings.
  SlideshowSettings get settings => _settings;

  /// Replaces the settings. When shuffle mode changes, the upcoming playback
  /// queue is rebuilt while keeping the currently displayed image.
  set settings(SlideshowSettings value) {
    final shuffleChanged = value.shuffleOrder != _settings.shuffleOrder;
    _settings = value;
    if (!shuffleChanged || isEmpty) {
      return;
    }
    if (_settings.shuffleOrder) {
      _upcoming = _newCycle()..remove(currentIndex);
    } else {
      _upcoming = [for (var i = currentIndex + 1; i < _imageCount; i++) i];
    }
  }

  /// History of displayed image indices. [_cursor] is the current position.
  final List<int> _history = [];
  int _cursor = 0;

  /// Queue of image indices still to be shown in the current cycle.
  List<int> _upcoming = [];

  /// Whether every image has been removed and nothing can be displayed.
  bool get isEmpty => _imageCount == 0;

  /// Index of the currently displayed image.
  int get currentIndex => _history[_cursor];

  /// Whether there is history to rewind to.
  bool get canGoBack => _cursor > 0;

  /// Whether another image can be shown. Always true while looping; with
  /// [SlideshowSettings.loopPlayback] off it turns false on the last image
  /// of the cycle, which stops playback there.
  bool get hasNext =>
      _settings.loopPlayback ||
      _cursor < _history.length - 1 ||
      _upcoming.isNotEmpty;

  /// Index of the previously displayed image, or null without history.
  ///
  /// Used for image pre-caching.
  int? get previousIndex => canGoBack ? _history[_cursor - 1] : null;

  /// Index of the image that the next [advance] will display.
  ///
  /// Used for image pre-caching. When needed, the next cycle is fixed at this
  /// point, so reading it early does not change the playback order.
  ///
  /// Returns [currentIndex] once playback has stopped on the last image
  /// (see [hasNext]), so that merely reading it cannot restart the show.
  int get nextIndex {
    if (!hasNext) {
      return currentIndex;
    }
    if (_cursor < _history.length - 1) {
      return _history[_cursor + 1];
    }
    if (_upcoming.isEmpty) {
      _upcoming = _newCycle(previous: _history.last);
    }
    return _upcoming.first;
  }

  /// Goes back to the previously displayed image and returns its index.
  ///
  /// Throws a [StateError] when there is no history.
  int goBack() {
    if (!canGoBack) {
      throw StateError('no history to go back to');
    }
    _cursor--;
    return currentIndex;
  }

  /// Advances to the next image and returns its index.
  ///
  /// While rewound, this re-advances through the history. At the tip of the history it
  /// creating the next cycle once the current one is exhausted. When shuffled,
  /// so the same image is not shown twice in a row across the cycle boundary.
  ///
  /// Stays on the current image once [hasNext] is false (looping off).
  int advance() {
    if (!hasNext) {
      return currentIndex;
    }
    if (_cursor < _history.length - 1) {
      _cursor++;
      return currentIndex;
    }
    if (_upcoming.isEmpty) {
      _upcoming = _newCycle(previous: _history.last);
    }
    _history.add(_upcoming.removeAt(0));
    _cursor++;
    return currentIndex;
  }

  /// Removes the current image from playback and history, then advances.
  ///
  /// Indices after the removed image shift down by one (the caller stays
  /// consistent by deleting the same position from its path list).
  /// Removing the last image makes [isEmpty] true.
  void removeCurrent() {
    final removed = currentIndex;
    _imageCount--;
    int remap(int i) => i > removed ? i - 1 : i;
    _upcoming = [
      for (final i in _upcoming)
        if (i != removed) remap(i),
    ];
    final kept = <int>[];
    var cursor = 0;
    for (var i = 0; i < _history.length; i++) {
      if (_history[i] == removed) {
        continue;
      }
      if (i < _cursor) {
        cursor++;
      }
      kept.add(remap(_history[i]));
    }
    _history
      ..clear()
      ..addAll(kept);
    _cursor = cursor;
    if (isEmpty) {
      return;
    }
    if (_cursor >= _history.length) {
      // Deleting the image playback stopped on: without looping there is no
      // next cycle to pull from, so fall back to the one shown before it.
      if (!_settings.loopPlayback && _upcoming.isEmpty && _history.isNotEmpty) {
        _cursor = _history.length - 1;
        return;
      }
      if (_upcoming.isEmpty) {
        _upcoming = _newCycle(
          previous: _history.isEmpty ? null : _history.last,
        );
      }
      _history.add(_upcoming.removeAt(0));
      _cursor = _history.length - 1;
    }
  }

  /// Returns the display interval until the next slide.
  Duration nextInterval() => _settings.intervalFor(_random);

  /// Builds the playback order for one cycle. When shuffled, [previous] (the
  /// image shown last) is swapped away from the front to prevent a repeat across the boundary.
  List<int> _newCycle({int? previous}) {
    final order = List.generate(_imageCount, (i) => i);
    if (_settings.shuffleOrder) {
      order.shuffle(_random);
      if (previous != null && _imageCount > 1 && order.first == previous) {
        order[0] = order[_imageCount - 1];
        order[_imageCount - 1] = previous;
      }
    }
    return order;
  }
}
