// Tests for the slideshow progression logic
//
// Under test: SlideshowController
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/controllers/slideshow_controller.dart';
import 'package:kosai/src/models/slideshow_settings.dart';

/// Fake Random whose nextInt always returns a fixed value
class FixedRandom implements Random {
  FixedRandom(this.fixedValue);

  final int fixedValue;

  @override
  int nextInt(int max) => fixedValue;

  @override
  double nextDouble() => 0.0;

  @override
  bool nextBool() => false;
}

void main() {
  group('SlideshowController 進行', () {
    test('初期状態は先頭の画像を指す', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );

      expect(sut.currentIndex, 0);
    });

    test('advanceで次のインデックスに進む', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );

      sut.advance();

      expect(sut.currentIndex, 1);
    });

    test('最後の画像の次は先頭に戻る', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );

      sut.advance();
      sut.advance();
      sut.advance();

      expect(sut.currentIndex, 0);
    });

    test('画像が1枚のときは常に先頭のまま', () {
      final sut = SlideshowController(
        imageCount: 1,
        settings: SlideshowSettings(),
      );

      sut.advance();

      expect(sut.currentIndex, 0);
    });

    test('画像0枚ではArgumentError', () {
      expect(
        () => SlideshowController(imageCount: 0, settings: SlideshowSettings()),
        throwsArgumentError,
      );
    });
  });

  group('SlideshowController 表示間隔', () {
    test('固定間隔では設定した秒数を返す', () {
      final sut = SlideshowController(
        imageCount: 2,
        settings: SlideshowSettings(intervalSeconds: 40),
      );

      expect(sut.nextInterval(), const Duration(seconds: 40));
    });

    test('ランダム間隔では範囲内の秒数を返す', () {
      final sut = SlideshowController(
        imageCount: 2,
        settings: SlideshowSettings(
          useRandomInterval: true,
          randomMinSeconds: 2,
          randomMaxSeconds: 8,
        ),
        random: FixedRandom(3),
      );

      expect(sut.nextInterval(), const Duration(seconds: 5));
    });

    test('設定を差し替えると次の間隔に反映される', () {
      final sut = SlideshowController(
        imageCount: 2,
        settings: SlideshowSettings(intervalSeconds: 10),
      );

      sut.settings = SlideshowSettings(intervalSeconds: 20);

      expect(sut.nextInterval(), const Duration(seconds: 20));
    });
  });
}
