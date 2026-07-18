import 'dart:math';

/// Transition effect used when switching slides.
enum TransitionEffect {
  none('なし'),
  fade('フェード'),
  slide('スライド'),
  zoom('ズーム');

  const TransitionEffect(this.label);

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
    this.backgroundColorValue = 0xFF000000,
    this.imageFit = ImageFit.contain,
    this.shuffleOrder = false,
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
        transitionEffect: TransitionEffect.values
                .asNameMap()[map['transitionEffect'] as String? ?? ''] ??
            TransitionEffect.fade,
        backgroundColorValue: _readInt(map, 'backgroundColor', 0xFF000000),
        imageFit:
            ImageFit.values.asNameMap()[map['imageFit'] as String? ?? ''] ??
                ImageFit.contain,
        shuffleOrder: map['shuffleOrder'] as bool? ?? false,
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

  /// Background color of the slideshow screen (ARGB value).
  final int backgroundColorValue;

  /// How images are displayed.
  final ImageFit imageFit;

  /// Whether the playback order is shuffled.
  final bool shuffleOrder;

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
        'backgroundColor': backgroundColorValue,
        'imageFit': imageFit.name,
        'shuffleOrder': shuffleOrder,
      };

  /// Returns a copy with only the given fields changed. Values are validated.
  SlideshowSettings copyWith({
    int? intervalSeconds,
    bool? useRandomInterval,
    int? randomMinSeconds,
    int? randomMaxSeconds,
    TransitionEffect? transitionEffect,
    int? backgroundColorValue,
    ImageFit? imageFit,
    bool? shuffleOrder,
  }) {
    return SlideshowSettings(
      intervalSeconds: intervalSeconds ?? this.intervalSeconds,
      useRandomInterval: useRandomInterval ?? this.useRandomInterval,
      randomMinSeconds: randomMinSeconds ?? this.randomMinSeconds,
      randomMaxSeconds: randomMaxSeconds ?? this.randomMaxSeconds,
      transitionEffect: transitionEffect ?? this.transitionEffect,
      backgroundColorValue: backgroundColorValue ?? this.backgroundColorValue,
      imageFit: imageFit ?? this.imageFit,
      shuffleOrder: shuffleOrder ?? this.shuffleOrder,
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

  @override
  bool operator ==(Object other) =>
      other is SlideshowSettings &&
      other.intervalSeconds == intervalSeconds &&
      other.useRandomInterval == useRandomInterval &&
      other.randomMinSeconds == randomMinSeconds &&
      other.randomMaxSeconds == randomMaxSeconds &&
      other.transitionEffect == transitionEffect &&
      other.backgroundColorValue == backgroundColorValue &&
      other.imageFit == imageFit &&
      other.shuffleOrder == shuffleOrder;

  @override
  int get hashCode => Object.hash(
        intervalSeconds,
        useRandomInterval,
        randomMinSeconds,
        randomMaxSeconds,
        transitionEffect,
        backgroundColorValue,
        imageFit,
        shuffleOrder,
      );
}
