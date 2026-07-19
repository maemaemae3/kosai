import 'package:flutter/painting.dart';

/// Builds a color from per-channel RGB text (decimal 0-255). Null on invalid input.
Color? colorFromRgbTexts(String r, String g, String b) {
  final red = _parseChannel(r);
  final green = _parseChannel(g);
  final blue = _parseChannel(b);
  if (red == null || green == null || blue == null) {
    return null;
  }
  return Color.fromARGB(0xFF, red, green, blue);
}

/// Converts a color to the display strings (decimal) for the RGB input fields.
({String r, String g, String b}) rgbTextsOf(Color color) => (
      r: '${(color.r * 255).round()}',
      g: '${(color.g * 255).round()}',
      b: '${(color.b * 255).round()}',
    );

int? _parseChannel(String text) {
  final value = int.tryParse(text);
  if (value == null || value < 0 || value > 255) {
    return null;
  }
  return value;
}
