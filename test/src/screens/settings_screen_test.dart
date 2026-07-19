// Tests for the settings screen
//
// Under test: SettingsScreen
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/controllers/theme_controller.dart';
import 'package:kosai/src/models/app_theme_mode.dart';
import 'package:kosai/src/models/slideshow_settings.dart';
import 'package:kosai/src/screens/settings_screen.dart';
import 'package:kosai/src/services/settings_repository.dart';
import 'package:kosai/src/widgets/color_editor.dart';

import '../../helpers/in_memory_key_value_store.dart';

void main() {
  Future<SettingsRepository> pumpScreen(
    WidgetTester tester,
    SettingsRepository repository, {
    ThemeController? themeController,
  }) async {
    final controller = themeController ?? ThemeController(repository);
    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          repository: repository,
          themeController: controller,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return repository;
  }

  // Scroll to and open the advanced settings
  Future<void> openAdvanced(WidgetTester tester) async {
    // With ListView(children:) the off-screen children are already built, so scrollUntilVisible
    // does not scroll; use ensureVisible to reliably bring the target on screen
    await tester.ensureVisible(find.text('高度な設定'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('高度な設定'));
    await tester.pumpAndSettle();
  }

  group('SettingsScreen 表示', () {
    testWidgets('保存済みの秒数が表示される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await repository.save(SlideshowSettings(intervalSeconds: 30));

      await pumpScreen(tester, repository);

      expect(find.text('30秒'), findsOneWidget);
    });

    testWidgets('ランダム無効時は固定秒数のスライダーが表示される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());

      await pumpScreen(tester, repository);

      expect(find.byType(Slider), findsOneWidget);
      expect(find.byType(RangeSlider), findsNothing);
    });

    testWidgets('ランダム有効時は範囲スライダーが表示される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await repository.save(SlideshowSettings(useRandomInterval: true));

      await pumpScreen(tester, repository);

      expect(find.byType(RangeSlider), findsOneWidget);
    });
  });

  group('SettingsScreen 変更の保存', () {
    testWidgets('ランダム切替が保存される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await pumpScreen(tester, repository);

      await tester.tap(find.byKey(SettingsScreen.randomSwitchKey));
      await tester.pumpAndSettle();

      final saved = await repository.load();
      expect(saved.useRandomInterval, isTrue);
    });

    testWidgets('フルスクリーン切替が保存される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await pumpScreen(tester, repository);
      await openAdvanced(tester);

      await tester.ensureVisible(
        find.byKey(SettingsScreen.fullscreenSwitchKey),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(SettingsScreen.fullscreenSwitchKey));
      await tester.pumpAndSettle();

      final saved = await repository.load();
      expect(saved.imageFit, ImageFit.cover);
    });

    testWidgets('遷移エフェクトの変更が保存される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await pumpScreen(tester, repository);

      await tester.tap(find.byKey(SettingsScreen.transitionDropdownKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('スライド').last);
      await tester.pumpAndSettle();

      final saved = await repository.load();
      expect(saved.transitionEffect, TransitionEffect.slide);
    });

    testWidgets('再生順のランダム切替が保存される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await pumpScreen(tester, repository);

      await tester.tap(find.byKey(SettingsScreen.shuffleSwitchKey));
      await tester.pumpAndSettle();

      final saved = await repository.load();
      expect(saved.shuffleOrder, isTrue);
    });

    testWidgets('背景色の変更が保存される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await pumpScreen(tester, repository);
      await openAdvanced(tester);

      await tester.ensureVisible(find.text('白'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('白'));
      await tester.pumpAndSettle();

      final saved = await repository.load();
      expect(saved.backgroundColorValue, 0xFFFFFFFF);
    });

    testWidgets('背景色にシステムカラーを選ぶと保存される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await pumpScreen(tester, repository);
      await openAdvanced(tester);

      await tester.ensureVisible(find.text('システムカラー'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('システムカラー'));
      await tester.pumpAndSettle();

      final saved = await repository.load();
      expect(
        saved.backgroundColorValue,
        SlideshowSettings.systemBackgroundColorValue,
      );
    });
  });

  group('SettingsScreen 高度な設定', () {
    testWidgets('開くまではフルスクリーン・テーマ・背景色は表示されない', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());

      await pumpScreen(tester, repository);

      expect(find.byKey(SettingsScreen.fullscreenSwitchKey), findsNothing);
      expect(find.byKey(SettingsScreen.themeModeSelectorKey), findsNothing);
      expect(find.text('背景色'), findsNothing);
    });

    testWidgets('開くと各項目が表示される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await pumpScreen(tester, repository);

      await openAdvanced(tester);

      expect(find.text('500MB'), findsOneWidget);
      expect(find.text('500ms'), findsOneWidget);
      expect(find.byKey(SettingsScreen.fullscreenSwitchKey), findsOneWidget);
      expect(find.byKey(SettingsScreen.themeModeSelectorKey), findsOneWidget);
    });

    testWidgets('キャッシュサイズの変更が保存される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await pumpScreen(tester, repository);
      await openAdvanced(tester);

      await tester.ensureVisible(
        find.byKey(SettingsScreen.cacheSizeSliderKey),
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(SettingsScreen.cacheSizeSliderKey),
        const Offset(600, 0),
      );
      await tester.pumpAndSettle();

      final saved = await repository.load();
      expect(saved.imageCacheMegabytes, SlideshowSettings.maxCacheMegabytes);
    });

    testWidgets('エフェクト時間の変更が保存される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await pumpScreen(tester, repository);
      await openAdvanced(tester);

      await tester.ensureVisible(
        find.byKey(SettingsScreen.transitionMillisSliderKey),
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(SettingsScreen.transitionMillisSliderKey),
        const Offset(600, 0),
      );
      await tester.pumpAndSettle();

      final saved = await repository.load();
      expect(saved.transitionMillis, SlideshowSettings.maxTransitionMillis);
    });
  });

  group('SettingsScreen カスタム背景色', () {
    // Open the advanced settings and scroll to the given widget
    Future<void> scrollTo(WidgetTester tester, Finder finder) async {
      await openAdvanced(tester);
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('保存済みのカスタム色が表示される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await repository.addCustomColor(0xFF123456);

      await pumpScreen(tester, repository);
      await openAdvanced(tester);

      expect(find.byKey(const Key('custom_color_#123456')), findsOneWidget);
    });

    testWidgets('選択中のカスタム色には色コードが表示される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await repository.addCustomColor(0xFF123456);
      await repository.save(
        SlideshowSettings(backgroundColorValue: 0xFF123456),
      );

      await pumpScreen(tester, repository);
      await openAdvanced(tester);

      expect(find.text('#123456'), findsOneWidget);
    });

    testWidgets('未選択のカスタム色には色コードが表示されない', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await repository.addCustomColor(0xFF123456);

      await pumpScreen(tester, repository);
      await openAdvanced(tester);

      expect(find.text('#123456'), findsNothing);
    });

    testWidgets('カスタム色をタップすると背景色として保存される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await repository.addCustomColor(0xFF123456);
      await pumpScreen(tester, repository);
      await scrollTo(tester, find.byKey(const Key('custom_color_#123456')));

      await tester.tap(find.byKey(const Key('custom_color_#123456')));
      await tester.pumpAndSettle();

      final saved = await repository.load();
      expect(saved.backgroundColorValue, 0xFF123456);
    });

    testWidgets('色を追加ボタンでカラーピッカーが開く', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await pumpScreen(tester, repository);
      await scrollTo(tester, find.byKey(SettingsScreen.addColorButtonKey));

      await tester.tap(find.byKey(SettingsScreen.addColorButtonKey));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('RGBを直接入力して作成した色が保存される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await pumpScreen(tester, repository);
      await scrollTo(tester, find.byKey(SettingsScreen.addColorButtonKey));
      await tester.tap(find.byKey(SettingsScreen.addColorButtonKey));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(ColorEditor.redFieldKey), '18');
      await tester.enterText(find.byKey(ColorEditor.greenFieldKey), '52');
      await tester.enterText(find.byKey(ColorEditor.blueFieldKey), '86');
      await tester.tap(find.byKey(SettingsScreen.colorPickerApplyKey));
      await tester.pumpAndSettle();

      final saved = await repository.load();
      expect(saved.backgroundColorValue, 0xFF123456);
    });

    testWidgets('ピッカーで決定した色が履歴に追加され背景色になる', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await pumpScreen(tester, repository);
      await scrollTo(tester, find.byKey(SettingsScreen.addColorButtonKey));

      await tester.tap(find.byKey(SettingsScreen.addColorButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(SettingsScreen.colorPickerApplyKey));
      await tester.pumpAndSettle();

      final palette = await repository.loadCustomColors();
      final saved = await repository.load();
      expect(palette.colors, hasLength(1));
      expect(saved.backgroundColorValue, palette.colors.single);
    });
  });

  group('SettingsScreen テーマ', () {
    // Open the advanced settings and scroll to the theme selector
    Future<void> scrollToThemeSection(WidgetTester tester) async {
      await openAdvanced(tester);
      await tester.ensureVisible(
        find.byKey(SettingsScreen.themeModeSelectorKey),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('テーマの選択肢（システム/ライト/ダーク）が表示される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());

      await pumpScreen(tester, repository);
      await scrollToThemeSection(tester);

      expect(find.text('システム'), findsOneWidget);
      expect(find.text('ライト'), findsOneWidget);
      expect(find.text('ダーク'), findsOneWidget);
    });

    testWidgets('保存済みのテーマモードが選択されている', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await repository.saveThemeMode(AppThemeMode.dark);

      await pumpScreen(tester, repository);
      await scrollToThemeSection(tester);

      final button = tester.widget<SegmentedButton<AppThemeMode>>(
        find.byKey(SettingsScreen.themeModeSelectorKey),
      );
      expect(button.selected, {AppThemeMode.dark});
    });

    testWidgets('ダークを選ぶとテーマモードが保存される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await pumpScreen(tester, repository);
      await scrollToThemeSection(tester);

      await tester.tap(find.text('ダーク'));
      await tester.pumpAndSettle();

      expect(await repository.loadThemeMode(), AppThemeMode.dark);
    });

    testWidgets('ダークを選ぶとコントローラのモードが変わる', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      final controller = ThemeController(repository);
      await pumpScreen(tester, repository, themeController: controller);
      await scrollToThemeSection(tester);

      await tester.tap(find.text('ダーク'));
      await tester.pumpAndSettle();

      expect(controller.mode, AppThemeMode.dark);
    });
  });
}
