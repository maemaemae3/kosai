import 'slideshow_settings.dart';

/// Transition interval presets selectable on the settings screen.
const List<({String label, int seconds})> intervalPresets = [
  (label: '5秒', seconds: 5),
  (label: '10秒', seconds: 10),
  (label: '30秒', seconds: 30),
  (label: '1分', seconds: 60),
  (label: '5分', seconds: 300),
];

/// Parses seconds text as a transition interval. Null when out of range or invalid.
int? parseIntervalSeconds(String text) {
  final value = int.tryParse(text);
  if (value == null ||
      value < SlideshowSettings.minSeconds ||
      value > SlideshowSettings.maxSeconds) {
    return null;
  }
  return value;
}

/// Parses min/max text as a random interval range.
/// Null when either is invalid or min exceeds max.
({int min, int max})? parseRandomRange(String minText, String maxText) {
  final min = parseIntervalSeconds(minText);
  final max = parseIntervalSeconds(maxText);
  if (min == null || max == null || min > max) {
    return null;
  }
  return (min: min, max: max);
}
