// Tests for the slideshow screen
//
// Under test: SlideshowScreen
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/controllers/theme_controller.dart';
import 'package:kosai/src/models/image_effect.dart';
import 'package:kosai/src/models/slideshow_preset.dart';
import 'package:kosai/src/models/slideshow_settings.dart';
import 'package:kosai/src/screens/slideshow_screen.dart';
import 'package:kosai/src/services/image_cache_service.dart';
import 'package:kosai/src/services/image_file_service.dart';
import 'package:kosai/src/services/presets_repository.dart';
import 'package:kosai/src/services/screen_awake_service.dart';
import 'package:kosai/src/services/settings_repository.dart';

import '../../helpers/in_memory_key_value_store.dart';

/// Spy ScreenAwakeService that records enable/disable calls
class SpyScreenAwakeService implements ScreenAwakeService {
  bool enabled = false;

  @override
  Future<void> enable() async {
    enabled = true;
  }

  @override
  Future<void> disable() async {
    enabled = false;
  }
}

/// Spy ImageFileService that records the deleted paths
class SpyImageFileService implements ImageFileService {
  final List<String> deletedPaths = [];

  @override
  Future<void> delete(String path) async {
    deletedPaths.add(path);
  }
}

/// Spy ImageCacheService that records the applied cache sizes
class SpyImageCacheService implements ImageCacheService {
  final List<int> appliedMegabytes = [];

  @override
  void setMaximumSizeMegabytes(int megabytes) {
    appliedMegabytes.add(megabytes);
  }
}

void main() {
  Future<SpyScreenAwakeService> pumpSlideshow(
    WidgetTester tester, {
    List<String> imagePaths = const ['a.jpg', 'b.jpg'],
    int initialIndex = 0,
    SlideshowSettings? settings,
    SpyImageFileService? imageFileService,
    List<String>? precachedPaths,
    SpyImageCacheService? imageCacheService,
    String? presetId,
    PresetsRepository? presetsRepository,
  }) async {
    final repository = SettingsRepository(InMemoryKeyValueStore());
    if (settings != null) {
      await repository.save(settings);
    }
    final screenAwake = SpyScreenAwakeService();
    await tester.pumpWidget(
      MaterialApp(
        home: SlideshowScreen(
          imagePaths: imagePaths,
          initialIndex: initialIndex,
          settingsRepository: repository,
          themeController: ThemeController(repository),
          screenAwakeService: screenAwake,
          imageFileService: imageFileService ?? SpyImageFileService(),
          imageCacheService: imageCacheService ?? SpyImageCacheService(),
          imagePrecacher: (context, provider) async {
            precachedPaths?.add((provider as FileImage).file.path);
          },
          presetId: presetId,
          presetsRepository: presetsRepository,
        ),
      ),
    );
    await tester.pump();
    return screenAwake;
  }

  // Tap to show the control buttons
  Future<void> showControls(WidgetTester tester) async {
    await tester.tap(find.byKey(SlideshowScreen.gestureKey));
    await tester.pump();
  }

  // Current zoom scale of the displayed image
  double zoomScaleOf(WidgetTester tester) {
    final viewer = tester.widget<InteractiveViewer>(
      find.byKey(SlideshowScreen.zoomKey),
    );
    return viewer.transformationController!.value.getMaxScaleOnAxis();
  }

  // Pinch outward at the screen center to zoom in
  Future<void> pinchOut(WidgetTester tester) async {
    final center = tester.getCenter(find.byKey(SlideshowScreen.zoomKey));
    final first = await tester.startGesture(center - const Offset(20, 0));
    final second = await tester.startGesture(center + const Offset(20, 0));
    await tester.pump();
    await first.moveBy(const Offset(-80, 0));
    await second.moveBy(const Offset(80, 0));
    await tester.pump();
    await first.up();
    await second.up();
    await tester.pump();
  }

  // Swipe horizontally across the screen. dx < 0 swipes left
  Future<void> swipe(WidgetTester tester, double dx) async {
    await tester.fling(
      find.byKey(SlideshowScreen.gestureKey),
      Offset(dx, 0),
      1000,
    );
    await tester.pump();
  }

  // Dispose the screen to release pending timers
  Future<void> tearDownScreen(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }

  group('SlideshowScreen 表示', () {
    testWidgets('最初の画像が表示される', (tester) async {
      await pumpSlideshow(tester);

      expect(find.byKey(const ValueKey('a.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('設定の背景色が反映される', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(backgroundColorValue: 0xFF123456),
      );

      final background = tester.widget<ColoredBox>(
        find.byKey(SlideshowScreen.backgroundKey),
      );
      expect(background.color, const Color(0xFF123456));

      await tearDownScreen(tester);
    });

    testWidgets('背景色がシステムカラーのときはテーマの背景色になる', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(
          backgroundColorValue: SlideshowSettings.systemBackgroundColorValue,
        ),
      );

      final backgroundFinder = find.byKey(SlideshowScreen.backgroundKey);
      final background = tester.widget<ColoredBox>(backgroundFinder);
      final context = tester.element(backgroundFinder);
      expect(background.color, Theme.of(context).colorScheme.surface);

      await tearDownScreen(tester);
    });
  });

  group('SlideshowScreen 開始位置', () {
    testWidgets('initialIndexで指定した画像が最初に表示される', (tester) async {
      await pumpSlideshow(
        tester,
        imagePaths: const ['a.jpg', 'b.jpg', 'c.jpg'],
        initialIndex: 2,
      );

      expect(find.byKey(const ValueKey('c.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('指定した画像の次から順に再生される', (tester) async {
      await pumpSlideshow(
        tester,
        imagePaths: const ['a.jpg', 'b.jpg', 'c.jpg'],
        initialIndex: 1,
        settings: SlideshowSettings(
          intervalSeconds: 3,
          transitionEffect: TransitionEffect.none,
        ),
      );

      await tester.pump(const Duration(seconds: 3));

      expect(find.byKey(const ValueKey('c.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('画像枚数を超えるinitialIndexでも末尾の画像を表示する', (tester) async {
      await pumpSlideshow(
        tester,
        imagePaths: const ['a.jpg', 'b.jpg'],
        initialIndex: 5,
      );

      expect(find.byKey(const ValueKey('b.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });
  });

  group('SlideshowScreen 画像エフェクト', () {
    // The ColorFiltered applied to the displayed image
    Finder effectFinder() => find.descendant(
          of: find.byKey(SlideshowScreen.backgroundKey),
          matching: find.byType(ColorFiltered),
        );

    testWidgets('エフェクトがなしのときはカラーフィルタを適用しない', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(imageEffect: ImageEffect.none),
      );

      expect(effectFinder(), findsNothing);

      await tearDownScreen(tester);
    });

    testWidgets('モノクロのときはモノクロの行列でカラーフィルタを適用する', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(imageEffect: ImageEffect.monochrome),
      );

      final filtered = tester.widget<ColorFiltered>(effectFinder());
      expect(
        filtered.colorFilter,
        ColorFilter.matrix(ImageEffect.monochrome.colorMatrix!),
      );

      await tearDownScreen(tester);
    });

    testWidgets('エフェクト適用中も画像は元のファイルを読み込む', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(imageEffect: ImageEffect.sepia),
      );

      final image = tester.widget<Image>(
        find.descendant(of: effectFinder(), matching: find.byType(Image)),
      );
      expect((image.image as FileImage).file.path, 'a.jpg');

      await tearDownScreen(tester);
    });

    testWidgets('エフェクト適用中も画像の切り替えは行われる', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(
          intervalSeconds: 5,
          transitionEffect: TransitionEffect.none,
          imageEffect: ImageEffect.monochrome,
        ),
      );

      await tester.pump(const Duration(seconds: 5));
      await tester.pump();

      expect(find.byKey(const ValueKey('b.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });
  });

  group('SlideshowScreen エフェクトの選択', () {
    // The ColorFiltered applied to the displayed image
    Finder effectFinder() => find.descendant(
          of: find.byKey(SlideshowScreen.backgroundKey),
          matching: find.byType(ColorFiltered),
        );

    // Open the controls, then open the effect picker
    Future<void> openEffectMenu(WidgetTester tester) async {
      await showControls(tester);
      await tester.tap(find.byKey(SlideshowScreen.effectMenuButtonKey));
      await tester.pumpAndSettle();
    }

    testWidgets('メニューのエフェクトボタンはエフェクト未設定でも表示される', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(imageEffect: ImageEffect.none),
      );

      await showControls(tester);

      expect(find.byKey(SlideshowScreen.effectMenuButtonKey), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('エフェクトボタンを押すと選択肢が吹き出しで表示される', (tester) async {
      await pumpSlideshow(tester);

      await openEffectMenu(tester);

      // なしを含む全エフェクトが選択肢として並ぶ
      for (final effect in ImageEffect.values) {
        expect(
          find.byKey(SlideshowScreen.effectOptionKey(effect)),
          findsOneWidget,
          reason: effect.name,
        );
      }

      await tearDownScreen(tester);
    });

    testWidgets('選択肢からモノクロを選ぶとエフェクトが適用される', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(imageEffect: ImageEffect.none),
      );

      expect(effectFinder(), findsNothing);

      await openEffectMenu(tester);
      await tester.tap(
        find.byKey(SlideshowScreen.effectOptionKey(ImageEffect.monochrome)),
      );
      await tester.pumpAndSettle();

      final filtered = tester.widget<ColorFiltered>(effectFinder());
      expect(
        filtered.colorFilter,
        ColorFilter.matrix(ImageEffect.monochrome.colorMatrix!),
      );

      await tearDownScreen(tester);
    });

    testWidgets('なしを選ぶとエフェクトが解除される', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(imageEffect: ImageEffect.monochrome),
      );

      expect(effectFinder(), findsOneWidget);

      await openEffectMenu(tester);
      await tester.tap(
        find.byKey(SlideshowScreen.effectOptionKey(ImageEffect.none)),
      );
      await tester.pumpAndSettle();

      expect(effectFinder(), findsNothing);

      await tearDownScreen(tester);
    });

    testWidgets('選択したエフェクトが保存される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await tester.pumpWidget(
        MaterialApp(
          home: SlideshowScreen(
            imagePaths: const ['a.jpg', 'b.jpg'],
            settingsRepository: repository,
            themeController: ThemeController(repository),
            screenAwakeService: SpyScreenAwakeService(),
            imageFileService: SpyImageFileService(),
            imageCacheService: SpyImageCacheService(),
            imagePrecacher: (context, provider) async {},
          ),
        ),
      );
      await tester.pump();

      await openEffectMenu(tester);
      await tester.tap(
        find.byKey(SlideshowScreen.effectOptionKey(ImageEffect.sepia)),
      );
      await tester.pump();

      final saved = await repository.load();
      expect(saved.imageEffect, ImageEffect.sepia);

      await tearDownScreen(tester);
    });

    testWidgets('もう一度ボタンを押すと選択肢が閉じる', (tester) async {
      await pumpSlideshow(tester);

      await openEffectMenu(tester);
      expect(
        find.byKey(SlideshowScreen.effectOptionKey(ImageEffect.none)),
        findsOneWidget,
      );

      await tester.tap(find.byKey(SlideshowScreen.effectMenuButtonKey));
      await tester.pumpAndSettle();

      expect(
        find.byKey(SlideshowScreen.effectOptionKey(ImageEffect.none)),
        findsNothing,
      );

      await tearDownScreen(tester);
    });
  });

  group('SlideshowScreen 自動送り', () {
    testWidgets('設定した秒数の経過で次の画像に切り替わる', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(
          intervalSeconds: 5,
          transitionEffect: TransitionEffect.none,
        ),
      );

      await tester.pump(const Duration(seconds: 5));
      await tester.pump();

      expect(find.byKey(const ValueKey('b.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('ループ再生では最後の画像の次は先頭に戻る', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(
          intervalSeconds: 5,
          transitionEffect: TransitionEffect.none,
          loopPlayback: true,
        ),
      );

      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();

      expect(find.byKey(const ValueKey('a.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('ループがオフのときは最後の画像で止まる', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(
          intervalSeconds: 5,
          transitionEffect: TransitionEffect.none,
        ),
      );

      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();

      expect(find.byKey(const ValueKey('b.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('ループがオフのとき最後の画像では次へボタンが無効になる', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(
          intervalSeconds: 5,
          transitionEffect: TransitionEffect.none,
        ),
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();

      await showControls(tester);

      final button = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.skip_next),
      );
      expect(button.onPressed, isNull);

      await tearDownScreen(tester);
    });
  });

  group('SlideshowScreen 画面消灯防止', () {
    testWidgets('表示中はスクリーン維持が有効になる', (tester) async {
      final screenAwake = await pumpSlideshow(tester);

      expect(screenAwake.enabled, isTrue);

      await tearDownScreen(tester);
    });

    testWidgets('画面を閉じるとスクリーン維持が解除される', (tester) async {
      final screenAwake = await pumpSlideshow(tester);

      await tearDownScreen(tester);

      expect(screenAwake.enabled, isFalse);
    });
  });

  group('SlideshowScreen 操作', () {
    testWidgets('タップで戻る・設定ボタンが表示される', (tester) async {
      await pumpSlideshow(tester);

      await showControls(tester);

      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      expect(find.byIcon(Icons.settings), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('タップで前へ・一時停止・次へ・削除ボタンが表示される', (tester) async {
      await pumpSlideshow(tester);

      await showControls(tester);

      expect(find.byIcon(Icons.skip_previous), findsOneWidget);
      expect(find.byIcon(Icons.pause), findsOneWidget);
      expect(find.byIcon(Icons.skip_next), findsOneWidget);
      expect(find.byIcon(Icons.delete), findsOneWidget);

      await tearDownScreen(tester);
    });
  });

  group('SlideshowScreen 一時停止', () {
    testWidgets('一時停止すると自動送りが止まる', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(
          intervalSeconds: 5,
          transitionEffect: TransitionEffect.none,
        ),
      );
      await showControls(tester);

      await tester.tap(find.byIcon(Icons.pause));
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));

      expect(find.byKey(const ValueKey('a.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('一時停止中は再生ボタンが表示される', (tester) async {
      await pumpSlideshow(tester);
      await showControls(tester);

      await tester.tap(find.byIcon(Icons.pause));
      await tester.pump();

      expect(find.byIcon(Icons.play_arrow), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('再開すると自動送りが再び動く', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(
          intervalSeconds: 5,
          transitionEffect: TransitionEffect.none,
        ),
      );
      await showControls(tester);
      await tester.tap(find.byIcon(Icons.pause));
      await tester.pump();

      await tester.tap(find.byIcon(Icons.play_arrow));
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();

      expect(find.byKey(const ValueKey('b.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });
  });

  group('SlideshowScreen 巻き戻し・送り', () {
    testWidgets('前へボタンで直前に表示した画像に戻る', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(
          intervalSeconds: 5,
          transitionEffect: TransitionEffect.none,
        ),
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      await showControls(tester);

      await tester.tap(find.byIcon(Icons.skip_previous));
      await tester.pump();

      expect(find.byKey(const ValueKey('a.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('履歴がないとき前へボタンは無効', (tester) async {
      await pumpSlideshow(tester);
      await showControls(tester);

      final button = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.skip_previous),
      );

      expect(button.onPressed, isNull);

      await tearDownScreen(tester);
    });

    testWidgets('次へボタンで次の画像に進む', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(transitionEffect: TransitionEffect.none),
      );
      await showControls(tester);

      await tester.tap(find.byIcon(Icons.skip_next));
      await tester.pump();

      expect(find.byKey(const ValueKey('b.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('次へボタンはエフェクトなしで即座に切り替わる', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(transitionEffect: TransitionEffect.fade),
      );
      await showControls(tester);

      await tester.tap(find.byIcon(Icons.skip_next));
      await tester.pump();

      // With an effect the old image would linger mid-fade; without one it disappears immediately
      expect(find.byKey(const ValueKey('b.jpg')), findsOneWidget);
      expect(find.byKey(const ValueKey('a.jpg')), findsNothing);

      await tearDownScreen(tester);
    });

    testWidgets('前へボタンはエフェクトなしで即座に切り替わる', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(transitionEffect: TransitionEffect.fade),
      );
      await showControls(tester);
      await tester.tap(find.byIcon(Icons.skip_next));
      await tester.pump();

      await tester.tap(find.byIcon(Icons.skip_previous));
      await tester.pump();

      expect(find.byKey(const ValueKey('a.jpg')), findsOneWidget);
      expect(find.byKey(const ValueKey('b.jpg')), findsNothing);

      await tearDownScreen(tester);
    });

    testWidgets('手動送りの後の自動送りではエフェクトが再び適用される', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(
          intervalSeconds: 5,
          transitionEffect: TransitionEffect.fade,
          loopPlayback: true,
        ),
      );
      await showControls(tester);
      await tester.tap(find.byIcon(Icons.skip_next));
      await tester.pump();

      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Both the old and new images exist in the tree while fading
      expect(find.byKey(const ValueKey('a.jpg')), findsOneWidget);
      expect(find.byKey(const ValueKey('b.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });
  });

  group('SlideshowScreen キャッシュサイズ', () {
    testWidgets('設定のキャッシュサイズが表示開始時に適用される', (tester) async {
      final cacheService = SpyImageCacheService();
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(imageCacheMegabytes: 300),
        imageCacheService: cacheService,
      );

      expect(cacheService.appliedMegabytes, contains(300));

      await tearDownScreen(tester);
    });
  });

  group('SlideshowScreen エフェクト時間', () {
    testWidgets('設定したエフェクト時間でアニメーションする', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(
          intervalSeconds: 5,
          transitionEffect: TransitionEffect.fade,
          transitionMillis: 1000,
        ),
      );

      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));

      // At the default 500 ms the fade would already be over, but with the
      // both the old and new images still exist
      expect(find.byKey(const ValueKey('a.jpg')), findsOneWidget);
      expect(find.byKey(const ValueKey('b.jpg')), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byKey(const ValueKey('a.jpg')), findsNothing);

      await tearDownScreen(tester);
    });
  });

  group('SlideshowScreen イージング', () {
    testWidgets('設定したイージングが遷移に適用される', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(
          transitionEffect: TransitionEffect.fade,
          transitionCurve: TransitionCurve.easeInOut,
        ),
      );

      final switcher = tester.widget<AnimatedSwitcher>(
        find.byType(AnimatedSwitcher),
      );
      expect(switcher.switchInCurve, Curves.easeInOut);
      expect(switcher.switchOutCurve, Curves.easeInOut);

      await tearDownScreen(tester);
    });

    testWidgets('オーバーシュートとフェードの組み合わせでもエラーにならない', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(
          intervalSeconds: 5,
          transitionEffect: TransitionEffect.fade,
          transitionCurve: TransitionCurve.easeOutBack,
        ),
      );

      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      // Advance to the late phase of the transition where overshoot pushes the value past 1
      await tester.pump(const Duration(milliseconds: 450));

      expect(tester.takeException(), isNull);

      await tearDownScreen(tester);
    });
  });

  group('SlideshowScreen スライド方向', () {
    // Current position (as a fraction of screen width) of the SlideTransition moving the given image
    Offset slideOffsetOf(WidgetTester tester, String path) {
      final transition = tester.widget<SlideTransition>(
        find
            .ancestor(
              of: find.byKey(ValueKey(path)),
              matching: find.byType(SlideTransition),
            )
            .first,
      );
      return transition.position.value;
    }

    testWidgets('スライド (左) では新画像が右から入り旧画像が左へ抜ける', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(
          intervalSeconds: 5,
          transitionEffect: TransitionEffect.slideLeft,
        ),
      );

      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // Mid-transition: the new image is on the right (dx > 0) and the old one on the left (dx < 0),
      // the two flowing left as one
      expect(slideOffsetOf(tester, 'b.jpg').dx, greaterThan(0));
      expect(slideOffsetOf(tester, 'a.jpg').dx, lessThan(0));

      await tearDownScreen(tester);
    });

    testWidgets('スライド (右) では新画像が左から入り旧画像が右へ抜ける', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(
          intervalSeconds: 5,
          transitionEffect: TransitionEffect.slideRight,
        ),
      );

      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(slideOffsetOf(tester, 'b.jpg').dx, lessThan(0));
      expect(slideOffsetOf(tester, 'a.jpg').dx, greaterThan(0));

      await tearDownScreen(tester);
    });

    testWidgets('進むスワイプでは自動送りと同じ向きにスライドする', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(
          transitionEffect: TransitionEffect.slideLeft,
        ),
      );

      await swipe(tester, -300);
      await tester.pump(const Duration(milliseconds: 250));

      expect(slideOffsetOf(tester, 'b.jpg').dx, greaterThan(0));
      expect(slideOffsetOf(tester, 'a.jpg').dx, lessThan(0));

      await tearDownScreen(tester);
    });

    testWidgets('戻るスワイプではスライドの向きが反転する', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(
          transitionEffect: TransitionEffect.slideLeft,
        ),
      );
      await swipe(tester, -300);
      await tester.pump(const Duration(milliseconds: 600));

      await swipe(tester, 300);
      await tester.pump(const Duration(milliseconds: 250));

      // Rewinding flows the other way: the returning image enters from the left
      // and the one being left behind exits to the right
      expect(slideOffsetOf(tester, 'a.jpg').dx, lessThan(0));
      expect(slideOffsetOf(tester, 'b.jpg').dx, greaterThan(0));

      await tearDownScreen(tester);
    });

    testWidgets('戻った後に進むスワイプをすると向きが元に戻る', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(
          transitionEffect: TransitionEffect.slideLeft,
        ),
      );
      await swipe(tester, -300);
      await tester.pump(const Duration(milliseconds: 600));
      await swipe(tester, 300);
      await tester.pump(const Duration(milliseconds: 600));

      await swipe(tester, -300);
      await tester.pump(const Duration(milliseconds: 250));

      expect(slideOffsetOf(tester, 'b.jpg').dx, greaterThan(0));
      expect(slideOffsetOf(tester, 'a.jpg').dx, lessThan(0));

      await tearDownScreen(tester);
    });
  });

  group('SlideshowScreen 画像の先読み', () {
    testWidgets('表示開始時に次の画像が先読みされる', (tester) async {
      final precached = <String>[];
      await pumpSlideshow(
        tester,
        imagePaths: const ['a.jpg', 'b.jpg', 'c.jpg'],
        precachedPaths: precached,
      );

      expect(precached, contains('b.jpg'));

      await tearDownScreen(tester);
    });

    testWidgets('自動送り後は前後の画像が先読みされる', (tester) async {
      final precached = <String>[];
      await pumpSlideshow(
        tester,
        imagePaths: const ['a.jpg', 'b.jpg', 'c.jpg'],
        settings: SlideshowSettings(
          intervalSeconds: 5,
          transitionEffect: TransitionEffect.none,
        ),
        precachedPaths: precached,
      );
      precached.clear();

      await tester.pump(const Duration(seconds: 5));
      await tester.pump();

      expect(precached, containsAll(['a.jpg', 'c.jpg']));

      await tearDownScreen(tester);
    });

    testWidgets('巻き戻し後も前後の画像が先読みされる', (tester) async {
      final precached = <String>[];
      await pumpSlideshow(
        tester,
        imagePaths: const ['a.jpg', 'b.jpg', 'c.jpg'],
        settings: SlideshowSettings(
          intervalSeconds: 5,
          transitionEffect: TransitionEffect.none,
        ),
        precachedPaths: precached,
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      await showControls(tester);
      precached.clear();

      await tester.tap(find.byIcon(Icons.skip_previous));
      await tester.pump();

      expect(precached, contains('b.jpg'));

      await tearDownScreen(tester);
    });
  });

  group('SlideshowScreen スワイプ', () {
    testWidgets('左へスワイプすると次の画像に進む', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(transitionEffect: TransitionEffect.none),
      );

      await swipe(tester, -300);

      expect(find.byKey(const ValueKey('b.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('右へスワイプすると前の画像に戻る', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(transitionEffect: TransitionEffect.none),
      );
      await swipe(tester, -300);

      await swipe(tester, 300);

      expect(find.byKey(const ValueKey('a.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('最初の画像では右へスワイプしても画像が変わらない', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(transitionEffect: TransitionEffect.none),
      );

      await swipe(tester, 300);

      expect(find.byKey(const ValueKey('a.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('スワイプでの切り替えには設定のエフェクトが適用される', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(transitionEffect: TransitionEffect.fade),
      );

      await swipe(tester, -300);
      await tester.pump(const Duration(milliseconds: 100));

      // Both the old and new images exist in the tree while fading
      expect(find.byKey(const ValueKey('a.jpg')), findsOneWidget);
      expect(find.byKey(const ValueKey('b.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('わずかな横移動では画像が切り替わらない', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(transitionEffect: TransitionEffect.none),
      );

      await tester.drag(
        find.byKey(SlideshowScreen.gestureKey),
        const Offset(-30, 0),
      );
      await tester.pump();

      expect(find.byKey(const ValueKey('a.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('ゆっくり大きく横に動かしても画像が切り替わる', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(transitionEffect: TransitionEffect.none),
      );

      await tester.drag(
        find.byKey(SlideshowScreen.gestureKey),
        const Offset(-200, 0),
      );
      await tester.pump();

      expect(find.byKey(const ValueKey('b.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('遷移アニメーション中でも続けてスワイプできる', (tester) async {
      await pumpSlideshow(
        tester,
        imagePaths: const ['a.jpg', 'b.jpg', 'c.jpg'],
        settings: SlideshowSettings(
          transitionEffect: TransitionEffect.fade,
          transitionMillis: 500,
        ),
      );

      await swipe(tester, -300);
      // Swipe again while the first transition is still running
      await tester.pump(const Duration(milliseconds: 100));
      await swipe(tester, -300);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('c.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('ズーム中はスワイプで画像が切り替わらない', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(transitionEffect: TransitionEffect.none),
      );
      await pinchOut(tester);

      await swipe(tester, -300);

      expect(find.byKey(const ValueKey('a.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('ごくわずかな拡大ではスワイプが無効にならない', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(transitionEffect: TransitionEffect.none),
      );
      // A pinch that barely moved leaves a scale a hair above 1. Treating that
      // as "zoomed in" would silently kill swiping for the rest of the session
      tester
              .widget<InteractiveViewer>(find.byKey(SlideshowScreen.zoomKey))
              .transformationController!
              .value =
          Matrix4.identity()..scaleByDouble(1.001, 1.001, 1.001, 1);
      await tester.pump();

      await swipe(tester, -300);

      expect(find.byKey(const ValueKey('b.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('ズームを戻すと再びスワイプで切り替えられる', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(
          transitionEffect: TransitionEffect.none,
          loopPlayback: true,
        ),
      );
      await pinchOut(tester);
      await showControls(tester);
      await tester.tap(find.byIcon(Icons.skip_next));
      await tester.pump();

      await swipe(tester, -300);

      expect(find.byKey(const ValueKey('a.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

  });

  group('SlideshowScreen ズーム', () {
    testWidgets('初期表示は等倍', (tester) async {
      await pumpSlideshow(tester);

      expect(zoomScaleOf(tester), 1.0);

      await tearDownScreen(tester);
    });

    testWidgets('ピンチ操作で画像を拡大できる', (tester) async {
      await pumpSlideshow(tester);

      await pinchOut(tester);

      expect(zoomScaleOf(tester), greaterThan(1.0));

      await tearDownScreen(tester);
    });

    testWidgets('自動送りで次の画像に切り替わるとズームがリセットされる', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(
          intervalSeconds: 5,
          transitionEffect: TransitionEffect.none,
        ),
      );
      await pinchOut(tester);

      await tester.pump(const Duration(seconds: 5));
      await tester.pump();

      expect(zoomScaleOf(tester), 1.0);

      await tearDownScreen(tester);
    });

    testWidgets('次へボタンで切り替えるとズームがリセットされる', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(transitionEffect: TransitionEffect.none),
      );
      await pinchOut(tester);
      await showControls(tester);

      await tester.tap(find.byIcon(Icons.skip_next));
      await tester.pump();

      expect(zoomScaleOf(tester), 1.0);

      await tearDownScreen(tester);
    });

    testWidgets('前へボタンで戻るとズームがリセットされる', (tester) async {
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(transitionEffect: TransitionEffect.none),
      );
      await showControls(tester);
      await tester.tap(find.byIcon(Icons.skip_next));
      await tester.pump();
      await pinchOut(tester);

      await tester.tap(find.byIcon(Icons.skip_previous));
      await tester.pump();

      expect(zoomScaleOf(tester), 1.0);

      await tearDownScreen(tester);
    });

    testWidgets('画像を削除して次の画像になるとズームがリセットされる', (tester) async {
      await pumpSlideshow(
        tester,
        imagePaths: const ['a.jpg', 'b.jpg', 'c.jpg'],
        settings: SlideshowSettings(transitionEffect: TransitionEffect.none),
      );
      await pinchOut(tester);
      await showControls(tester);
      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();

      await tester.tap(find.text('削除'));
      await tester.pumpAndSettle();

      expect(zoomScaleOf(tester), 1.0);

      await tearDownScreen(tester);
    });

    testWidgets('片方の指を固定したピンチでも拡大できる', (tester) async {
      await pumpSlideshow(tester);
      final center = tester.getCenter(find.byKey(SlideshowScreen.zoomKey));

      // A real pinch rarely moves both fingers at once: one thumb stays put
      // while the other finger slides outward, and they land at different times
      final anchor = await tester.startGesture(center - const Offset(40, 0));
      await tester.pump(const Duration(milliseconds: 30));
      final moving = await tester.startGesture(center + const Offset(40, 0));
      await tester.pump(const Duration(milliseconds: 30));
      for (var i = 0; i < 10; i++) {
        await moving.moveBy(const Offset(20, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await moving.up();
      await anchor.up();
      await tester.pump();

      expect(zoomScaleOf(tester), greaterThan(1.0));

      await tearDownScreen(tester);
    });

    testWidgets('ズーム中でもタップで操作ボタンを表示できる', (tester) async {
      await pumpSlideshow(tester);
      await pinchOut(tester);

      await showControls(tester);

      expect(find.byIcon(Icons.skip_next), findsOneWidget);

      await tearDownScreen(tester);
    });
  });

  group('SlideshowScreen 画像削除', () {
    testWidgets('削除ボタンで確認ダイアログにファイル名が表示される', (tester) async {
      await pumpSlideshow(tester);
      await showControls(tester);

      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();

      expect(find.text('a.jpg'), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('確認ダイアログに画像のプレビューが表示される', (tester) async {
      await pumpSlideshow(tester);
      await showControls(tester);

      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();

      expect(find.byKey(SlideshowScreen.deletePreviewKey), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('キャンセルするとファイルは削除されない', (tester) async {
      final fileService = SpyImageFileService();
      await pumpSlideshow(tester, imageFileService: fileService);
      await showControls(tester);
      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();

      await tester.tap(find.text('キャンセル'));
      await tester.pumpAndSettle();

      expect(fileService.deletedPaths, isEmpty);
      expect(find.byKey(const ValueKey('a.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('削除を確定するとファイルが削除され次の画像が表示される', (tester) async {
      final fileService = SpyImageFileService();
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(transitionEffect: TransitionEffect.none),
        imageFileService: fileService,
      );
      await showControls(tester);
      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();

      await tester.tap(find.text('削除'));
      await tester.pumpAndSettle();

      expect(fileService.deletedPaths, ['a.jpg']);
      expect(find.byKey(const ValueKey('b.jpg')), findsOneWidget);

      await tearDownScreen(tester);
    });

    testWidgets('プリセット情報が無い場合はこのプリセットからのみ削除のチェックボックスは表示されない', (tester) async {
      await pumpSlideshow(tester);
      await showControls(tester);

      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();

      expect(find.byKey(SlideshowScreen.presetOnlyCheckboxKey), findsNothing);

      await tearDownScreen(tester);
    });

    testWidgets('プリセット情報がある場合はチェックボックスが初期状態でオンで表示される', (tester) async {
      final presetsRepository = PresetsRepository(InMemoryKeyValueStore());
      await presetsRepository.saveAll([
        SlideshowPreset(
          id: 'p1',
          name: '旅行',
          items: [PresetItem(type: PresetItemType.image, path: 'a.jpg')],
        ),
      ]);
      await pumpSlideshow(
        tester,
        presetId: 'p1',
        presetsRepository: presetsRepository,
      );
      await showControls(tester);

      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();

      final checkbox = tester.widget<CheckboxListTile>(
        find.byKey(SlideshowScreen.presetOnlyCheckboxKey),
      );
      expect(checkbox.value, isTrue);

      await tearDownScreen(tester);
    });

    testWidgets('チェックしたまま削除すると画像ファイルは削除されずプリセットから項目が消える', (tester) async {
      final fileService = SpyImageFileService();
      final presetsRepository = PresetsRepository(InMemoryKeyValueStore());
      await presetsRepository.saveAll([
        SlideshowPreset(
          id: 'p1',
          name: '旅行',
          items: [PresetItem(type: PresetItemType.image, path: 'a.jpg')],
        ),
      ]);
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(transitionEffect: TransitionEffect.none),
        imageFileService: fileService,
        presetId: 'p1',
        presetsRepository: presetsRepository,
      );
      await showControls(tester);
      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();

      await tester.tap(find.text('削除'));
      await tester.pumpAndSettle();

      expect(fileService.deletedPaths, isEmpty);
      final saved = await presetsRepository.loadAll();
      expect(saved.single.items, isEmpty);

      await tearDownScreen(tester);
    });

    testWidgets('チェックを外して削除すると画像ファイルが削除されプリセットから項目も消える', (tester) async {
      final fileService = SpyImageFileService();
      final presetsRepository = PresetsRepository(InMemoryKeyValueStore());
      await presetsRepository.saveAll([
        SlideshowPreset(
          id: 'p1',
          name: '旅行',
          items: [PresetItem(type: PresetItemType.image, path: 'a.jpg')],
        ),
      ]);
      await pumpSlideshow(
        tester,
        settings: SlideshowSettings(transitionEffect: TransitionEffect.none),
        imageFileService: fileService,
        presetId: 'p1',
        presetsRepository: presetsRepository,
      );
      await showControls(tester);
      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(SlideshowScreen.presetOnlyCheckboxKey));
      await tester.pumpAndSettle();

      await tester.tap(find.text('削除'));
      await tester.pumpAndSettle();

      expect(fileService.deletedPaths, ['a.jpg']);
      final saved = await presetsRepository.loadAll();
      expect(saved.single.items, isEmpty);

      await tearDownScreen(tester);
    });

    testWidgets('最後の1枚を削除すると画面が閉じる', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      final fileService = SpyImageFileService();
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SlideshowScreen(
                    imagePaths: const ['a.jpg'],
                    settingsRepository: repository,
                    themeController: ThemeController(repository),
                    screenAwakeService: SpyScreenAwakeService(),
                    imageFileService: fileService,
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await showControls(tester);
      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();

      await tester.tap(find.text('削除'));
      await tester.pumpAndSettle();

      expect(fileService.deletedPaths, ['a.jpg']);
      expect(find.byType(SlideshowScreen), findsNothing);
    });
  });
}
