/// Formats a background color's ARGB value as uppercase "#RRGGBB".
String formatColorCode(int colorValue) {
  final rgb = colorValue & 0xFFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

/// History of custom background colors created by the user.
///
/// Newer colors come first; once [maxColors] is exceeded, the oldest colors are dropped.
/// Immutable: [add] returns a new palette.
class CustomColorPalette {
  CustomColorPalette([List<int> colors = const []])
      : colors = List.unmodifiable(colors.take(maxColors));

  /// Restores from a JSON list representation. Non-integer elements are ignored.
  factory CustomColorPalette.fromJsonList(List<Object?> list) =>
      CustomColorPalette(list.whereType<int>().toList());

  /// Maximum number of colors that can be stored.
  static const int maxColors = 20;

  /// The colors' ARGB values, newest first.
  final List<int> colors;

  /// Returns a new palette with [colorValue] prepended.
  ///
  /// An existing occurrence moves to the front; entries beyond [maxColors] are dropped from the end.
  CustomColorPalette add(int colorValue) => CustomColorPalette([
        colorValue,
        ...colors.where((c) => c != colorValue),
      ]);

  /// Converts to a JSON-encodable list. Pairs with [CustomColorPalette.fromJsonList].
  List<Object?> toJsonList() => colors;
}
