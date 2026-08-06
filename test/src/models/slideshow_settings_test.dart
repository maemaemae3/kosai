// Tests for the slideshow settings model
//
// Under test: SlideshowSettings / TransitionEffect / ImageFit
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/models/image_effect.dart';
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
  group('SlideshowSettings デフォルト値', () {
    test('間隔は5秒', () {
      final sut = SlideshowSettings();

      expect(sut.intervalSeconds, 5);
    });

    test('ランダム間隔は無効', () {
      final sut = SlideshowSettings();

      expect(sut.useRandomInterval, isFalse);
    });

    test('遷移エフェクトはフェード', () {
      final sut = SlideshowSettings();

      expect(sut.transitionEffect, TransitionEffect.fade);
    });

    test('背景色はシステムカラー', () {
      final sut = SlideshowSettings();

      expect(
        sut.backgroundColorValue,
        SlideshowSettings.systemBackgroundColorValue,
      );
    });

    test('画像フィットは長辺が収まるモード', () {
      final sut = SlideshowSettings();

      expect(sut.imageFit, ImageFit.contain);
    });

    test('再生順のランダムは無効', () {
      final sut = SlideshowSettings();

      expect(sut.shuffleOrder, isFalse);
    });

    test('ループ再生は無効', () {
      final sut = SlideshowSettings();

      expect(sut.loopPlayback, isFalse);
    });

    test('画像キャッシュサイズは500MB', () {
      final sut = SlideshowSettings();

      expect(sut.imageCacheMegabytes, 500);
    });

    test('遷移エフェクト時間は500ミリ秒', () {
      final sut = SlideshowSettings();

      expect(sut.transitionMillis, 500);
    });

    test('イージングはリニア（従来と同じ動き）', () {
      final sut = SlideshowSettings();

      expect(sut.transitionCurve, TransitionCurve.linear);
    });

    test('画像エフェクトはなし', () {
      final sut = SlideshowSettings();

      expect(sut.imageEffect, ImageEffect.none);
    });
  });

  group('SlideshowSettings 境界値検証', () {
    test('間隔1秒は許容される', () {
      final sut = SlideshowSettings(intervalSeconds: 1);

      expect(sut.intervalSeconds, 1);
    });

    test('間隔600秒は許容される', () {
      final sut = SlideshowSettings(intervalSeconds: 600);

      expect(sut.intervalSeconds, 600);
    });

    test('間隔0秒でArgumentError', () {
      expect(
        () => SlideshowSettings(intervalSeconds: 0),
        throwsArgumentError,
      );
    });

    test('間隔601秒でArgumentError', () {
      expect(
        () => SlideshowSettings(intervalSeconds: 601),
        throwsArgumentError,
      );
    });

    test('ランダム下限0秒でArgumentError', () {
      expect(
        () => SlideshowSettings(randomMinSeconds: 0),
        throwsArgumentError,
      );
    });

    test('ランダム上限601秒でArgumentError', () {
      expect(
        () => SlideshowSettings(randomMaxSeconds: 601),
        throwsArgumentError,
      );
    });

    test('ランダム下限が上限を超えるとArgumentError', () {
      expect(
        () => SlideshowSettings(randomMinSeconds: 10, randomMaxSeconds: 9),
        throwsArgumentError,
      );
    });

    test('ランダム下限と上限が同値は許容される', () {
      final sut = SlideshowSettings(randomMinSeconds: 7, randomMaxSeconds: 7);

      expect(sut.randomMinSeconds, 7);
    });

    test('キャッシュサイズ50MBは許容される', () {
      final sut = SlideshowSettings(imageCacheMegabytes: 50);

      expect(sut.imageCacheMegabytes, 50);
    });

    test('キャッシュサイズ1000MBは許容される', () {
      final sut = SlideshowSettings(imageCacheMegabytes: 1000);

      expect(sut.imageCacheMegabytes, 1000);
    });

    test('キャッシュサイズ49MBでArgumentError', () {
      expect(
        () => SlideshowSettings(imageCacheMegabytes: 49),
        throwsArgumentError,
      );
    });

    test('キャッシュサイズ1001MBでArgumentError', () {
      expect(
        () => SlideshowSettings(imageCacheMegabytes: 1001),
        throwsArgumentError,
      );
    });

    test('エフェクト時間100ミリ秒は許容される', () {
      final sut = SlideshowSettings(transitionMillis: 100);

      expect(sut.transitionMillis, 100);
    });

    test('エフェクト時間2000ミリ秒は許容される', () {
      final sut = SlideshowSettings(transitionMillis: 2000);

      expect(sut.transitionMillis, 2000);
    });

    test('エフェクト時間99ミリ秒でArgumentError', () {
      expect(
        () => SlideshowSettings(transitionMillis: 99),
        throwsArgumentError,
      );
    });

    test('エフェクト時間2001ミリ秒でArgumentError', () {
      expect(
        () => SlideshowSettings(transitionMillis: 2001),
        throwsArgumentError,
      );
    });
  });

  group('SlideshowSettings.intervalFor 次の表示間隔', () {
    test('ランダム無効時は固定秒数を返す', () {
      final sut = SlideshowSettings(intervalSeconds: 42);

      final result = sut.intervalFor(FixedRandom(0));

      expect(result, const Duration(seconds: 42));
    });

    test('ランダム有効時は下限側の値を返せる', () {
      final sut = SlideshowSettings(
        useRandomInterval: true,
        randomMinSeconds: 3,
        randomMaxSeconds: 10,
      );

      final result = sut.intervalFor(FixedRandom(0));

      expect(result, const Duration(seconds: 3));
    });

    test('ランダム有効時は上限側の値を返せる', () {
      final sut = SlideshowSettings(
        useRandomInterval: true,
        randomMinSeconds: 3,
        randomMaxSeconds: 10,
      );

      final result = sut.intervalFor(FixedRandom(7));

      expect(result, const Duration(seconds: 10));
    });

    test('ランダム有効かつ下限と上限が同値ならその値を返す', () {
      final sut = SlideshowSettings(
        useRandomInterval: true,
        randomMinSeconds: 5,
        randomMaxSeconds: 5,
      );

      final result = sut.intervalFor(Random());

      expect(result, const Duration(seconds: 5));
    });

    test('実際のRandomでも範囲内に収まる', () {
      final sut = SlideshowSettings(
        useRandomInterval: true,
        randomMinSeconds: 1,
        randomMaxSeconds: 600,
      );
      final random = Random(1234);

      for (var i = 0; i < 100; i++) {
        final result = sut.intervalFor(random);

        expect(result.inSeconds, inInclusiveRange(1, 600));
      }
    });
  });

  group('TransitionCurve 表示名', () {
    test('プリセットはリニア・加速・減速・緩急・オーバーシュートの5種類', () {
      expect(
        TransitionCurve.values.map((curve) => curve.label),
        ['リニア', '加速', '減速', '緩急', 'オーバーシュート'],
      );
    });
  });

  group('TransitionEffect 表示名', () {
    test('slideLeftの表示名はスライド (左)', () {
      expect(TransitionEffect.slideLeft.label, 'スライド (左)');
    });

    test('slideRightの表示名はスライド (右)', () {
      expect(TransitionEffect.slideRight.label, 'スライド (右)');
    });
  });

  group('SlideshowSettings シリアライズ', () {
    test('toMapとfromMapで往復できる', () {
      final original = SlideshowSettings(
        intervalSeconds: 30,
        useRandomInterval: true,
        randomMinSeconds: 2,
        randomMaxSeconds: 120,
        transitionEffect: TransitionEffect.slideRight,
        transitionCurve: TransitionCurve.easeOutBack,
        backgroundColorValue: 0xFFFFFFFF,
        imageFit: ImageFit.cover,
        shuffleOrder: true,
        loopPlayback: true,
        imageCacheMegabytes: 300,
        transitionMillis: 800,
        imageEffect: ImageEffect.monochrome,
      );

      final result = SlideshowSettings.fromMap(original.toMap());

      expect(result, original);
    });

    test('空のマップからはデフォルト値になる', () {
      final result = SlideshowSettings.fromMap(const {});

      expect(result, SlideshowSettings());
    });

    test('不正な値を含むマップからはデフォルト値になる', () {
      final result = SlideshowSettings.fromMap(const {
        'intervalSeconds': 9999,
        'transitionEffect': 'unknown',
      });

      expect(result, SlideshowSettings());
    });

    test('旧形式のslideはスライド (左)として復元される', () {
      final result = SlideshowSettings.fromMap(const {
        'transitionEffect': 'slide',
      });

      expect(result.transitionEffect, TransitionEffect.slideLeft);
    });

    test('不明なイージング名はリニアとして復元される', () {
      final result = SlideshowSettings.fromMap(const {
        'transitionCurve': 'unknown',
      });

      expect(result.transitionCurve, TransitionCurve.linear);
    });

    test('不明な画像エフェクト名はなしとして復元される', () {
      final result = SlideshowSettings.fromMap(const {
        'imageEffect': 'unknown',
      });

      expect(result.imageEffect, ImageEffect.none);
    });

    test('画像エフェクトを保存していない旧データはなしとして復元される', () {
      final result = SlideshowSettings.fromMap(const {'intervalSeconds': 10});

      expect(result.imageEffect, ImageEffect.none);
    });
  });

  group('SlideshowSettings.copyWith', () {
    test('指定した項目だけ変更される', () {
      final sut = SlideshowSettings();

      final result = sut.copyWith(intervalSeconds: 60);

      expect(result.intervalSeconds, 60);
    });

    test('未指定の項目は保持される', () {
      final sut = SlideshowSettings(transitionEffect: TransitionEffect.zoom);

      final result = sut.copyWith(intervalSeconds: 60);

      expect(result.transitionEffect, TransitionEffect.zoom);
    });

    test('範囲外の値ではArgumentError', () {
      final sut = SlideshowSettings();

      expect(() => sut.copyWith(intervalSeconds: 601), throwsArgumentError);
    });

    test('再生順のランダムを変更できる', () {
      final sut = SlideshowSettings();

      final result = sut.copyWith(shuffleOrder: true);

      expect(result.shuffleOrder, isTrue);
    });

    test('ループ再生を変更できる', () {
      final sut = SlideshowSettings();

      final result = sut.copyWith(loopPlayback: true);

      expect(result.loopPlayback, isTrue);
    });

    test('画像キャッシュサイズを変更できる', () {
      final sut = SlideshowSettings();

      final result = sut.copyWith(imageCacheMegabytes: 200);

      expect(result.imageCacheMegabytes, 200);
    });

    test('エフェクト時間を変更できる', () {
      final sut = SlideshowSettings();

      final result = sut.copyWith(transitionMillis: 1000);

      expect(result.transitionMillis, 1000);
    });

    test('イージングを変更できる', () {
      final sut = SlideshowSettings();

      final result = sut.copyWith(transitionCurve: TransitionCurve.easeInOut);

      expect(result.transitionCurve, TransitionCurve.easeInOut);
    });

    test('画像エフェクトを変更できる', () {
      final sut = SlideshowSettings();

      final result = sut.copyWith(imageEffect: ImageEffect.sepia);

      expect(result.imageEffect, ImageEffect.sepia);
    });
  });
}
