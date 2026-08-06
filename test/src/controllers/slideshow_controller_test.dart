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

    test('ループ再生では最後の画像の次は先頭に戻る', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(loopPlayback: true),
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

  group('SlideshowController 開始位置の指定', () {
    test('initialIndexで指定した画像から始まる', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
        initialIndex: 2,
      );

      expect(sut.currentIndex, 2);
    });

    test('指定位置の次の画像へ進む', () {
      final sut = SlideshowController(
        imageCount: 4,
        settings: SlideshowSettings(),
        initialIndex: 1,
      );

      sut.advance();

      expect(sut.currentIndex, 2);
    });

    test('末尾から始めると次は先頭に戻る', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
        initialIndex: 2,
      );

      sut.advance();

      expect(sut.currentIndex, 0);
    });

    test('1サイクルですべての画像が1回ずつ表示される', () {
      final sut = SlideshowController(
        imageCount: 4,
        settings: SlideshowSettings(),
        initialIndex: 2,
      );

      final shown = [sut.currentIndex];
      for (var i = 0; i < 3; i++) {
        shown.add(sut.advance());
      }

      expect(shown, [2, 3, 0, 1]);
    });

    test('ランダム再生でも指定した画像から始まる', () {
      final sut = SlideshowController(
        imageCount: 5,
        settings: SlideshowSettings(shuffleOrder: true),
        initialIndex: 3,
        random: Random(42),
      );

      expect(sut.currentIndex, 3);
    });

    test('ランダム再生でも1サイクルですべての画像が1回ずつ表示される', () {
      final sut = SlideshowController(
        imageCount: 5,
        settings: SlideshowSettings(shuffleOrder: true),
        initialIndex: 3,
        random: Random(42),
      );

      final shown = <int>{sut.currentIndex};
      for (var i = 0; i < 4; i++) {
        shown.add(sut.advance());
      }

      expect(shown, {0, 1, 2, 3, 4});
    });

    test('開始直後は巻き戻せない', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
        initialIndex: 2,
      );

      expect(sut.canGoBack, isFalse);
    });

    test('画像枚数以上のinitialIndexではRangeError', () {
      expect(
        () => SlideshowController(
          imageCount: 3,
          settings: SlideshowSettings(),
          initialIndex: 3,
        ),
        throwsRangeError,
      );
    });

    test('負のinitialIndexではRangeError', () {
      expect(
        () => SlideshowController(
          imageCount: 3,
          settings: SlideshowSettings(),
          initialIndex: -1,
        ),
        throwsRangeError,
      );
    });
  });

  group('SlideshowController ループ再生', () {
    test('途中の画像ではhasNextがtrue', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );

      expect(sut.hasNext, isTrue);
    });

    test('ループがオフのとき最後の画像でhasNextがfalseになる', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );

      sut.advance();
      sut.advance();

      expect(sut.hasNext, isFalse);
    });

    test('ループがオフのとき最後の画像からadvanceしても進まない', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );
      sut.advance();
      sut.advance();

      sut.advance();

      expect(sut.currentIndex, 2);
    });

    test('ループがオンのとき最後の画像でもhasNextはtrue', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(loopPlayback: true),
      );

      sut.advance();
      sut.advance();

      expect(sut.hasNext, isTrue);
    });

    test('ループがオフでも巻き戻した後は再前進できる', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );
      sut.advance();
      sut.advance();
      sut.goBack();

      expect(sut.hasNext, isTrue);
    });

    test('ループがオフのとき末尾のnextIndexは現在の画像のまま', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );
      sut.advance();
      sut.advance();

      expect(sut.nextIndex, 2);
    });

    test('ループがオフのときnextIndexを読んでも再生は再開しない', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );
      sut.advance();
      sut.advance();

      sut.nextIndex;

      expect(sut.hasNext, isFalse);
    });

    test('ランダム再生でもループがオフなら1サイクルで止まる', () {
      final sut = SlideshowController(
        imageCount: 4,
        settings: SlideshowSettings(shuffleOrder: true),
        random: Random(42),
      );

      for (var i = 0; i < 3; i++) {
        sut.advance();
      }

      expect(sut.hasNext, isFalse);
    });

    test('ループがオフのとき最後の画像を削除すると直前の画像に戻る', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );
      sut.advance();
      sut.advance();

      sut.removeCurrent();

      expect(sut.currentIndex, 1);
    });
  });

  group('SlideshowController ランダム再生順', () {
    test('並び順とは異なる順序で再生される', () {
      // Play 10 images with several seeds and confirm the order is not
      // always 0,1,2,... (i.e. shuffling actually happens)
      final orders = <List<int>>[];
      for (final seed in [1, 2, 3]) {
        final sut = SlideshowController(
          imageCount: 10,
          settings: SlideshowSettings(shuffleOrder: true),
          random: Random(seed),
        );
        final order = [sut.currentIndex];
        for (var i = 0; i < 9; i++) {
          order.add(sut.advance());
        }
        orders.add(order);
      }

      expect(
        orders,
        isNot(everyElement(orderedEquals([0, 1, 2, 3, 4, 5, 6, 7, 8, 9]))),
      );
    });

    test('1サイクルですべての画像が1回ずつ表示される', () {
      final sut = SlideshowController(
        imageCount: 5,
        settings: SlideshowSettings(shuffleOrder: true),
        random: Random(42),
      );

      final shown = <int>{sut.currentIndex};
      for (var i = 0; i < 4; i++) {
        shown.add(sut.advance());
      }

      expect(shown, {0, 1, 2, 3, 4});
    });

    test('2サイクル目も重複なくすべての画像が表示される', () {
      final sut = SlideshowController(
        imageCount: 5,
        settings: SlideshowSettings(shuffleOrder: true, loopPlayback: true),
        random: Random(42),
      );
      for (var i = 0; i < 4; i++) {
        sut.advance();
      }

      final secondCycle = <int>{};
      for (var i = 0; i < 5; i++) {
        secondCycle.add(sut.advance());
      }

      expect(secondCycle, {0, 1, 2, 3, 4});
    });

    test('サイクルの境目で同じ画像が連続しない', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(shuffleOrder: true, loopPlayback: true),
        random: Random(7),
      );

      var previous = sut.currentIndex;
      for (var i = 0; i < 60; i++) {
        final current = sut.advance();

        expect(current, isNot(previous));
        previous = current;
      }
    });

    test('再生中にランダム順へ切り替えても表示中の画像は変わらない', () {
      final sut = SlideshowController(
        imageCount: 5,
        settings: SlideshowSettings(),
        random: Random(42),
      );
      sut.advance();
      final displayed = sut.currentIndex;

      sut.settings = SlideshowSettings(shuffleOrder: true);

      expect(sut.currentIndex, displayed);
    });

    test('ランダム順を無効に戻すと並び順の再生になる', () {
      final sut = SlideshowController(
        imageCount: 5,
        settings: SlideshowSettings(shuffleOrder: true),
        random: Random(42),
      );
      sut.advance();

      sut.settings = SlideshowSettings();
      final current = sut.currentIndex;

      expect(sut.advance(), (current + 1) % 5);
    });
  });

  group('SlideshowController 履歴巻き戻し', () {
    test('初期状態では巻き戻せない', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );

      expect(sut.canGoBack, isFalse);
    });

    test('advance後は巻き戻せる', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );

      sut.advance();

      expect(sut.canGoBack, isTrue);
    });

    test('goBackで直前に表示した画像に戻る', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );
      sut.advance();

      final result = sut.goBack();

      expect(result, 0);
    });

    test('goBackを繰り返すと最初の画像まで戻れる', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );
      sut.advance();
      sut.advance();

      sut.goBack();
      sut.goBack();

      expect(sut.currentIndex, 0);
      expect(sut.canGoBack, isFalse);
    });

    test('巻き戻せない状態でgoBackするとStateError', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );

      expect(sut.goBack, throwsStateError);
    });

    test('シャッフル時は実際に表示した順の逆順で戻る', () {
      final sut = SlideshowController(
        imageCount: 5,
        settings: SlideshowSettings(shuffleOrder: true),
        random: Random(42),
      );
      final shown = [sut.currentIndex, sut.advance(), sut.advance()];

      expect(sut.goBack(), shown[1]);
      expect(sut.goBack(), shown[0]);
    });

    test('巻き戻した後のadvanceは表示した履歴どおりに再前進する', () {
      final sut = SlideshowController(
        imageCount: 5,
        settings: SlideshowSettings(shuffleOrder: true),
        random: Random(42),
      );
      final shown = [sut.currentIndex, sut.advance(), sut.advance()];
      sut.goBack();
      sut.goBack();

      expect(sut.advance(), shown[1]);
      expect(sut.advance(), shown[2]);
    });

    test('履歴の先端まで進んだ後のadvanceは次の新しい画像に進む', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );
      sut.advance();
      sut.goBack();
      sut.advance();

      expect(sut.advance(), 2);
    });
  });

  group('SlideshowController 先読みインデックス', () {
    test('nextIndexは次にadvanceで表示されるインデックスを返す', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );

      expect(sut.nextIndex, 1);
    });

    test('ループ再生では末尾のnextIndexは先頭に戻る', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(loopPlayback: true),
      );
      sut.advance();
      sut.advance();

      expect(sut.nextIndex, 0);
    });

    test('巻き戻し中のnextIndexは履歴上の次を返す', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );
      sut.advance();
      sut.goBack();

      expect(sut.nextIndex, 1);
    });

    test('シャッフル時もnextIndexはadvanceの結果と一致する', () {
      final sut = SlideshowController(
        imageCount: 5,
        settings: SlideshowSettings(shuffleOrder: true),
        random: Random(42),
      );

      for (var i = 0; i < 12; i++) {
        final peeked = sut.nextIndex;

        expect(sut.advance(), peeked);
      }
    });

    test('nextIndexを読んでも再生順は変わらない', () {
      final plain = SlideshowController(
        imageCount: 5,
        settings: SlideshowSettings(shuffleOrder: true),
        random: Random(7),
      );
      final peeking = SlideshowController(
        imageCount: 5,
        settings: SlideshowSettings(shuffleOrder: true),
        random: Random(7),
      );

      for (var i = 0; i < 12; i++) {
        peeking.nextIndex;

        expect(peeking.advance(), plain.advance());
      }
    });

    test('previousIndexは直前に表示した画像を返す', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );
      sut.advance();

      expect(sut.previousIndex, 0);
    });

    test('履歴がないときpreviousIndexはnull', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );

      expect(sut.previousIndex, isNull);
    });
  });

  group('SlideshowController 画像削除', () {
    test('removeCurrentで画像数が1減る', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );

      sut.removeCurrent();

      expect(sut.imageCount, 2);
    });

    test('removeCurrentで次の画像に進む（後続のインデックスは詰められる）', () {
      // Remove 0 from [0,1,2] -> show the head of the remaining [old 1, old 2] (new 0)
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );

      sut.removeCurrent();

      expect(sut.currentIndex, 0);
      expect(sut.advance(), 1);
    });

    test('削除した画像は履歴からも除かれgoBackで戻らない', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );
      sut.advance();

      sut.removeCurrent();

      // Showing old 2 (new 1). goBack returns to old 0, not old 1
      expect(sut.currentIndex, 1);
      expect(sut.goBack(), 0);
      expect(sut.canGoBack, isFalse);
    });

    test('巻き戻し中に削除すると履歴上の次の画像に進む', () {
      final sut = SlideshowController(
        imageCount: 3,
        settings: SlideshowSettings(),
      );
      sut.advance();
      sut.advance();
      sut.goBack();

      // Delete while showing old 1 -> show old 2 (new 1), which was next in the history
      sut.removeCurrent();

      expect(sut.currentIndex, 1);
    });

    test('最後の1枚を削除するとisEmptyになる', () {
      final sut = SlideshowController(
        imageCount: 1,
        settings: SlideshowSettings(),
      );

      sut.removeCurrent();

      expect(sut.isEmpty, isTrue);
    });

    test('削除するまではisEmptyではない', () {
      final sut = SlideshowController(
        imageCount: 1,
        settings: SlideshowSettings(),
      );

      expect(sut.isEmpty, isFalse);
    });

    test('シャッフル時も削除後の1サイクルに重複がない', () {
      final sut = SlideshowController(
        imageCount: 5,
        settings: SlideshowSettings(shuffleOrder: true),
        random: Random(42),
      );

      sut.removeCurrent();

      final shown = <int>{sut.currentIndex};
      for (var i = 0; i < 3; i++) {
        shown.add(sut.advance());
      }
      expect(shown, {0, 1, 2, 3});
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
