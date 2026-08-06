import 'dart:math';

import 'image_effect.dart';

/// Transition effect used when switching slides.
enum TransitionEffect {
  none('なし'),
  fade('フェード'),

  /// The screen flows left: the old image exits left, the new one enters from the right.
  slideLeft('スライド (左)'),

  /// The screen flows right: the old image exits right, the new one enters from the left.
  slideRight('スライド (右)'),
  zoom('ズーム');

  const TransitionEffect(this.label);

  /// Display name on the settings screen.
  final String label;
}

/// Easing (speed change) presets for the transition effect.
///
/// The mapping to Flutter's Curve lives on the widget side
/// (the extension in widgets/curve_preview.dart); the model only holds the name.
enum TransitionCurve {
  /// Constant speed.
  linear('リニア'),

  /// Starts slowly and speeds up in the second half.
  easeIn('加速'),

  /// Starts fast and slows down in the second half.
  easeOut('減速'),

  /// Starts slowly, speeds up midway, and slows down again at the end.
  easeInOut('緩急'),

  /// Overshoots, then comes back and settles.
  easeOutBack('オーバーシュート');

  const TransitionCurve(this.label);

  /// Display name on the settings screen.
  final String label;
}

/// How images are displayed in the slideshow.
enum ImageFit {
  /// Fits the image's long side within the screen (the whole image is visible).
  contain('長辺を画面に収める'),

  /// Covers the entire screen (overflowing parts are cropped).
  cover('フルスクリーン');

  const ImageFit(this.label);

  /// Display name on the settings screen.
  final String label;
}

/// Behavior settings for the slideshow.
///
/// The display interval has a fixed-seconds mode ([intervalSeconds]) and a mode
/// that picks randomly within a range ([useRandomInterval] + [randomMinSeconds]-[randomMaxSeconds]).
/// Any seconds value outside [minSeconds]-[maxSeconds] throws [ArgumentError].
class SlideshowSettings {
  SlideshowSettings({
    this.intervalSeconds = 5,
    this.useRandomInterval = false,
    this.randomMinSeconds = 3,
    this.randomMaxSeconds = 10,
    this.transitionEffect = TransitionEffect.fade,
    this.transitionCurve = TransitionCurve.linear,
    this.backgroundColorValue = systemBackgroundColorValue,
    this.imageFit = ImageFit.contain,
    this.shuffleOrder = false,
    this.loopPlayback = false,
    this.imageCacheMegabytes = 500,
    this.transitionMillis = 500,
    this.imageEffect = ImageEffect.none,
  }) {
    _checkRange('intervalSeconds', intervalSeconds);
    _checkRange('randomMinSeconds', randomMinSeconds);
    _checkRange('randomMaxSeconds', randomMaxSeconds);
    if (randomMinSeconds > randomMaxSeconds) {
      throw ArgumentError.value(
        randomMinSeconds,
        'randomMinSeconds',
        'must not exceed randomMaxSeconds ($randomMaxSeconds)',
      );
    }
    if (imageCacheMegabytes < minCacheMegabytes ||
        imageCacheMegabytes > maxCacheMegabytes) {
      throw ArgumentError.value(
        imageCacheMegabytes,
        'imageCacheMegabytes',
        'must be between $minCacheMegabytes and $maxCacheMegabytes',
      );
    }
    if (transitionMillis < minTransitionMillis ||
        transitionMillis > maxTransitionMillis) {
      throw ArgumentError.value(
        transitionMillis,
        'transitionMillis',
        'must be between $minTransitionMillis and $maxTransitionMillis',
      );
    }
  }

  /// Restores from a map saved by [toMap].
  ///
  /// Returns the default settings if any value is missing or invalid.
  factory SlideshowSettings.fromMap(Map<String, Object?> map) {
    try {
      return SlideshowSettings(
        intervalSeconds: _readInt(map, 'intervalSeconds', 5),
        useRandomInterval: map['useRandomInterval'] as bool? ?? false,
        randomMinSeconds: _readInt(map, 'randomMinSeconds', 3),
        randomMaxSeconds: _readInt(map, 'randomMaxSeconds', 10),
        transitionEffect: _readTransitionEffect(map['transitionEffect']),
        transitionCurve: TransitionCurve.values
                .asNameMap()[map['transitionCurve'] as String? ?? ''] ??
            TransitionCurve.linear,
        backgroundColorValue:
            _readInt(map, 'backgroundColor', systemBackgroundColorValue),
        imageFit:
            ImageFit.values.asNameMap()[map['imageFit'] as String? ?? ''] ??
                ImageFit.contain,
        shuffleOrder: map['shuffleOrder'] as bool? ?? false,
        loopPlayback: map['loopPlayback'] as bool? ?? false,
        imageCacheMegabytes: _readInt(map, 'imageCacheMegabytes', 500),
        transitionMillis: _readInt(map, 'transitionMillis', 500),
        imageEffect:
            ImageEffect.values.asNameMap()[map['imageEffect'] as String? ?? ''] ??
                ImageEffect.none,
      );
    } on ArgumentError {
      return SlideshowSettings();
    } on TypeError {
      return SlideshowSettings();
    }
  }

  /// Minimum configurable seconds.
  static const int minSeconds = 1;

  /// Maximum configurable seconds.
  static const int maxSeconds = 600;

  /// Lower bound of the configurable image cache size (MB).
  static const int minCacheMegabytes = 50;

  /// Upper bound of the configurable image cache size (MB).
  static const int maxCacheMegabytes = 1000;

  /// Lower bound of the configurable transition duration (milliseconds).
  static const int minTransitionMillis = 100;

  /// Upper bound of the configurable transition duration (milliseconds).
  static const int maxTransitionMillis = 2000;

  /// Sentinel meaning the theme's background color (system color) is used.
  /// Transparent (alpha 0) cannot be chosen as a normal background color, so it works as a sentinel.
  static const int systemBackgroundColorValue = 0x00000000;

  /// Display interval in fixed mode (seconds).
  final int intervalSeconds;

  /// Whether the display interval is randomized.
  final bool useRandomInterval;

  /// Lower bound of the interval in random mode (seconds).
  final int randomMinSeconds;

  /// Upper bound of the interval in random mode (seconds).
  final int randomMaxSeconds;

  /// Transition effect used when switching slides.
  final TransitionEffect transitionEffect;

  /// Easing of the transition effect.
  final TransitionCurve transitionCurve;

  /// Background color of the slideshow screen (ARGB value).
  final int backgroundColorValue;

  /// How images are displayed.
  final ImageFit imageFit;

  /// Whether the playback order is shuffled.
  final bool shuffleOrder;

  /// Whether playback returns to the first image after the last one.
  /// When off, the slideshow stops on the last image.
  final bool loopPlayback;

  /// Upper limit of the image cache (MB). Affects how many pre-cached images are retained.
  final int imageCacheMegabytes;

  /// Duration of the transition effect (milliseconds).
  final int transitionMillis;

  /// Color effect applied to the image at display time.
  /// The image files themselves are never modified.
  final ImageEffect imageEffect;

  /// Duration of the transition effect. Zero for [TransitionEffect.none].
  Duration get transitionDuration => transitionEffect == TransitionEffect.none
      ? Duration.zero
      : Duration(milliseconds: transitionMillis);

  /// Returns the display interval until the next slide.
  ///
  /// In random mode, picks from [randomMinSeconds]-[randomMaxSeconds]
  /// (inclusive on both ends) using [random].
  Duration intervalFor(Random random) {
    if (!useRandomInterval) {
      return Duration(seconds: intervalSeconds);
    }
    final range = randomMaxSeconds - randomMinSeconds + 1;
    return Duration(seconds: randomMinSeconds + random.nextInt(range));
  }

  /// Converts to a map for persistence. Pairs with [SlideshowSettings.fromMap].
  Map<String, Object?> toMap() => {
        'intervalSeconds': intervalSeconds,
        'useRandomInterval': useRandomInterval,
        'randomMinSeconds': randomMinSeconds,
        'randomMaxSeconds': randomMaxSeconds,
        'transitionEffect': transitionEffect.name,
        'transitionCurve': transitionCurve.name,
        'backgroundColor': backgroundColorValue,
        'imageFit': imageFit.name,
        'shuffleOrder': shuffleOrder,
        'loopPlayback': loopPlayback,
        'imageCacheMegabytes': imageCacheMegabytes,
        'transitionMillis': transitionMillis,
        'imageEffect': imageEffect.name,
      };

  /// Returns a copy with only the given fields changed. Values are validated.
  SlideshowSettings copyWith({
    int? intervalSeconds,
    bool? useRandomInterval,
    int? randomMinSeconds,
    int? randomMaxSeconds,
    TransitionEffect? transitionEffect,
    TransitionCurve? transitionCurve,
    int? backgroundColorValue,
    ImageFit? imageFit,
    bool? shuffleOrder,
    bool? loopPlayback,
    int? imageCacheMegabytes,
    int? transitionMillis,
    ImageEffect? imageEffect,
  }) {
    return SlideshowSettings(
      intervalSeconds: intervalSeconds ?? this.intervalSeconds,
      useRandomInterval: useRandomInterval ?? this.useRandomInterval,
      randomMinSeconds: randomMinSeconds ?? this.randomMinSeconds,
      randomMaxSeconds: randomMaxSeconds ?? this.randomMaxSeconds,
      transitionEffect: transitionEffect ?? this.transitionEffect,
      transitionCurve: transitionCurve ?? this.transitionCurve,
      backgroundColorValue: backgroundColorValue ?? this.backgroundColorValue,
      imageFit: imageFit ?? this.imageFit,
      shuffleOrder: shuffleOrder ?? this.shuffleOrder,
      loopPlayback: loopPlayback ?? this.loopPlayback,
      imageCacheMegabytes: imageCacheMegabytes ?? this.imageCacheMegabytes,
      transitionMillis: transitionMillis ?? this.transitionMillis,
      imageEffect: imageEffect ?? this.imageEffect,
    );
  }

  static void _checkRange(String name, int value) {
    if (value < minSeconds || value > maxSeconds) {
      throw ArgumentError.value(
        value,
        name,
        'must be between $minSeconds and $maxSeconds',
      );
    }
  }

  static int _readInt(Map<String, Object?> map, String key, int fallback) =>
      map[key] as int? ?? fallback;

  /// Restores an effect from its saved name.
  /// The old name 'slide' (before the direction split) is read as [TransitionEffect.slideLeft],
  /// which is closest to the old behavior.
  static TransitionEffect _readTransitionEffect(Object? name) {
    if (name == 'slide') {
      return TransitionEffect.slideLeft;
    }
    return TransitionEffect.values.asNameMap()[name as String? ?? ''] ??
        TransitionEffect.fade;
  }

  @override
  bool operator ==(Object other) =>
      other is SlideshowSettings &&
      other.intervalSeconds == intervalSeconds &&
      other.useRandomInterval == useRandomInterval &&
      other.randomMinSeconds == randomMinSeconds &&
      other.randomMaxSeconds == randomMaxSeconds &&
      other.transitionEffect == transitionEffect &&
      other.transitionCurve == transitionCurve &&
      other.backgroundColorValue == backgroundColorValue &&
      other.imageFit == imageFit &&
      other.shuffleOrder == shuffleOrder &&
      other.loopPlayback == loopPlayback &&
      other.imageCacheMegabytes == imageCacheMegabytes &&
      other.transitionMillis == transitionMillis &&
      other.imageEffect == imageEffect;

  @override
  int get hashCode => Object.hash(
        intervalSeconds,
        useRandomInterval,
        randomMinSeconds,
        randomMaxSeconds,
        transitionEffect,
        transitionCurve,
        backgroundColorValue,
        imageFit,
        shuffleOrder,
        loopPlayback,
        imageCacheMegabytes,
        transitionMillis,
        imageEffect,
      );
}
