// Tests for the on-demand image effect model
//
// Under test: ImageEffect
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/models/image_effect.dart';

void main() {
  /// Applies a 4x5 color matrix to an RGB color (alpha fixed at 255)
  /// the same way ColorFilter.matrix does, and returns the result clamped
  /// to 0-255.
  List<int> applyMatrix(List<double> matrix, int r, int g, int b) {
    const a = 255;
    return [
      for (var row = 0; row < 4; row++)
        (matrix[row * 5] * r +
                matrix[row * 5 + 1] * g +
                matrix[row * 5 + 2] * b +
                matrix[row * 5 + 3] * a +
                matrix[row * 5 + 4])
            .round()
            .clamp(0, 255),
    ];
  }

  group('ImageEffect 表示名', () {
    test('なしの表示名はなし', () {
      expect(ImageEffect.none.label, 'なし');
    });

    test('モノクロの表示名はモノクロ', () {
      expect(ImageEffect.monochrome.label, 'モノクロ');
    });

    test('プリセットはなし・モノクロ・セピア・ネガ・鮮やか・寒色・暖色の7種類', () {
      expect(
        ImageEffect.values.map((effect) => effect.label),
        ['なし', 'モノクロ', 'セピア', 'ネガ', '鮮やか', '寒色', '暖色'],
      );
    });
  });

  group('ImageEffect.colorMatrix', () {
    test('なしは行列を持たない（フィルタを適用しない）', () {
      expect(ImageEffect.none.colorMatrix, isNull);
    });

    test('なし以外はすべて20要素の行列を持つ', () {
      for (final effect in ImageEffect.values.where((e) => e.hasFilter)) {
        expect(effect.colorMatrix, hasLength(20), reason: effect.name);
      }
    });

    test('なし以外はすべてアルファ値を変更しない', () {
      for (final effect in ImageEffect.values.where((e) => e.hasFilter)) {
        final matrix = effect.colorMatrix!;

        expect(
          matrix.sublist(15),
          [0.0, 0.0, 0.0, 1.0, 0.0],
          reason: effect.name,
        );
      }
    });
  });

  group('ImageEffect.monochrome 変換結果', () {
    test('赤はRGBが同値のグレーになる', () {
      final result = applyMatrix(ImageEffect.monochrome.colorMatrix!, 255, 0, 0);

      expect(result[0], result[1]);
      expect(result[1], result[2]);
    });

    test('白は白のまま', () {
      final result =
          applyMatrix(ImageEffect.monochrome.colorMatrix!, 255, 255, 255);

      expect(result, [255, 255, 255, 255]);
    });

    test('黒は黒のまま', () {
      final result = applyMatrix(ImageEffect.monochrome.colorMatrix!, 0, 0, 0);

      expect(result, [0, 0, 0, 255]);
    });

    test('緑は赤より明るいグレーになる（輝度の重み付け）', () {
      final green =
          applyMatrix(ImageEffect.monochrome.colorMatrix!, 0, 255, 0);
      final red = applyMatrix(ImageEffect.monochrome.colorMatrix!, 255, 0, 0);

      expect(green[0], greaterThan(red[0]));
    });
  });

  group('ImageEffect.invert 変換結果', () {
    test('黒は白になる', () {
      final result = applyMatrix(ImageEffect.invert.colorMatrix!, 0, 0, 0);

      expect(result, [255, 255, 255, 255]);
    });

    test('白は黒になる', () {
      final result = applyMatrix(ImageEffect.invert.colorMatrix!, 255, 255, 255);

      expect(result, [0, 0, 0, 255]);
    });
  });

  group('ImageEffect.sepia 変換結果', () {
    test('グレーは赤みが青みより強くなる', () {
      final result = applyMatrix(ImageEffect.sepia.colorMatrix!, 128, 128, 128);

      expect(result[0], greaterThan(result[2]));
    });
  });

  group('ImageEffect.warm/cool 変換結果', () {
    test('暖色はグレーの赤が青より強くなる', () {
      final result = applyMatrix(ImageEffect.warm.colorMatrix!, 128, 128, 128);

      expect(result[0], greaterThan(result[2]));
    });

    test('寒色はグレーの青が赤より強くなる', () {
      final result = applyMatrix(ImageEffect.cool.colorMatrix!, 128, 128, 128);

      expect(result[2], greaterThan(result[0]));
    });
  });

  group('ImageEffect.vivid 変換結果', () {
    test('彩度が上がり赤はより赤くなる', () {
      final result = applyMatrix(ImageEffect.vivid.colorMatrix!, 200, 100, 100);

      expect(result[0], greaterThan(200));
      expect(result[1], lessThan(100));
    });

    test('無彩色のグレーは変化しない', () {
      final result = applyMatrix(ImageEffect.vivid.colorMatrix!, 128, 128, 128);

      expect(result[0], closeTo(128, 1));
      expect(result[1], closeTo(128, 1));
      expect(result[2], closeTo(128, 1));
    });
  });

  group('ImageEffect.hasFilter', () {
    test('なしはフィルタを持たない', () {
      expect(ImageEffect.none.hasFilter, isFalse);
    });

    test('モノクロはフィルタを持つ', () {
      expect(ImageEffect.monochrome.hasFilter, isTrue);
    });
  });
}
