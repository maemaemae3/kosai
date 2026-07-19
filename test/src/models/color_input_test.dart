// Tests for color numeric input (RGB text) conversion
//
// Under test: colorFromRgbTexts / rgbTextsOf
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/models/color_input.dart';

void main() {
  group('colorFromRgbTexts RGB文字列からの変換', () {
    test('10進の各チャンネル値から色を作れる', () {
      final result = colorFromRgbTexts('18', '52', '86');

      expect(result, const Color(0xFF123456));
    });

    test('全チャンネル0は黒になる', () {
      final result = colorFromRgbTexts('0', '0', '0');

      expect(result, const Color(0xFF000000));
    });

    test('全チャンネル255は白になる', () {
      final result = colorFromRgbTexts('255', '255', '255');

      expect(result, const Color(0xFFFFFFFF));
    });

    test('256は範囲外でnullになる', () {
      expect(colorFromRgbTexts('256', '0', '0'), isNull);
    });

    test('負の値はnullになる', () {
      expect(colorFromRgbTexts('-1', '0', '0'), isNull);
    });

    test('数値でない文字列はnullになる', () {
      expect(colorFromRgbTexts('ab', '0', '0'), isNull);
    });

    test('空文字はnullになる', () {
      expect(colorFromRgbTexts('', '0', '0'), isNull);
    });
  });

  group('rgbTextsOf RGB表示文字列', () {
    test('各チャンネルが10進文字列になる', () {
      final result = rgbTextsOf(const Color(0xFF123456));

      expect(result, (r: '18', g: '52', b: '86'));
    });

    test('黒はすべて0になる', () {
      final result = rgbTextsOf(const Color(0xFF000000));

      expect(result, (r: '0', g: '0', b: '0'));
    });
  });
}
