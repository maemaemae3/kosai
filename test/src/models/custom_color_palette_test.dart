// Tests for the custom background color palette
//
// Under test: CustomColorPalette / formatColorCode
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/models/custom_color_palette.dart';

void main() {
  group('CustomColorPalette.add', () {
    test('空のパレットに色を追加できる', () {
      final sut = CustomColorPalette();

      final result = sut.add(0xFF123456);

      expect(result.colors, [0xFF123456]);
    });

    test('新しい色は先頭に追加される', () {
      final sut = CustomColorPalette([0xFF111111]);

      final result = sut.add(0xFF222222);

      expect(result.colors, [0xFF222222, 0xFF111111]);
    });

    test('既存の色を追加すると重複せず先頭に移動する', () {
      final sut = CustomColorPalette([0xFF111111, 0xFF222222, 0xFF333333]);

      final result = sut.add(0xFF222222);

      expect(result.colors, [0xFF222222, 0xFF111111, 0xFF333333]);
    });

    test('上限の20個を超えると最も古い色が消える', () {
      var sut = CustomColorPalette();
      for (var i = 1; i <= 20; i++) {
        sut = sut.add(0xFF000000 + i);
      }

      final result = sut.add(0xFF000015);

      expect(result.colors, hasLength(20));
      expect(result.colors.first, 0xFF000015);
      expect(result.colors.contains(0xFF000001), isFalse);
    });

    test('元のパレットは変更されない', () {
      final sut = CustomColorPalette([0xFF111111]);

      sut.add(0xFF222222);

      expect(sut.colors, [0xFF111111]);
    });
  });

  group('CustomColorPalette シリアライズ', () {
    test('toJsonListとfromJsonListで往復できる', () {
      final original = CustomColorPalette([0xFF111111, 0xFF222222]);

      final result = CustomColorPalette.fromJsonList(original.toJsonList());

      expect(result.colors, original.colors);
    });

    test('不正な要素を含むリストからは数値だけが復元される', () {
      final result = CustomColorPalette.fromJsonList([0xFF111111, 'oops']);

      expect(result.colors, [0xFF111111]);
    });

    test('20個を超えるリストからは先頭20個だけが復元される', () {
      final list = [for (var i = 1; i <= 25; i++) 0xFF000000 + i];

      final result = CustomColorPalette.fromJsonList(list);

      expect(result.colors, hasLength(20));
    });
  });

  group('formatColorCode 色コード表示', () {
    test('白は#FFFFFFになる', () {
      expect(formatColorCode(0xFFFFFFFF), '#FFFFFF');
    });

    test('黒は#000000になる', () {
      expect(formatColorCode(0xFF000000), '#000000');
    });

    test('16進の英字は大文字で表示される', () {
      expect(formatColorCode(0xFF12abEF), '#12ABEF');
    });
  });
}
