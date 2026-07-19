// Tests for the slideshow screen
//
// Under test: SlideshowScreen
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/controllers/theme_controller.dart';
import 'package:kosai/src/models/slideshow_settings.dart';
import 'package:kosai/src/screens/slideshow_screen.dart';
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

void main() {
  Future<SpyScreenAwakeService> pumpSlideshow(
    WidgetTester tester, {
    List<String> imagePaths = const ['a.jpg', 'b.jpg'],
    SlideshowSettings? settings,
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
          settingsRepository: repository,
          themeController: ThemeController(repository),
          screenAwakeService: screenAwake,
        ),
      ),
    );
    await tester.pump();
    return screenAwake;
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

    testWidgets('最後の画像の次は先頭に戻る', (tester) async {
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

      expect(find.byKey(const ValueKey('a.jpg')), findsOneWidget);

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

      await tester.tap(find.byKey(SlideshowScreen.gestureKey));
      await tester.pump();

      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      expect(find.byIcon(Icons.settings), findsOneWidget);

      await tearDownScreen(tester);
    });
  });
}
