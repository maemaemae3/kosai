// Tests for the settings screen
//
// Under test: SettingsScreen
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/models/slideshow_settings.dart';
import 'package:kosai/src/screens/settings_screen.dart';
import 'package:kosai/src/services/settings_repository.dart';
import 'package:kosai/src/widgets/color_editor.dart';

import '../../helpers/in_memory_key_value_store.dart';

void main() {
  Future<SettingsRepository> pumpScreen(
    WidgetTester tester,
    SettingsRepository repository,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: SettingsScreen(repository: repository)),
    );
    await tester.pumpAndSettle();
    return repository;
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

      await tester.tap(find.text('白'));
      await tester.pumpAndSettle();

      final saved = await repository.load();
      expect(saved.backgroundColorValue, 0xFFFFFFFF);
    });
  });

  group('SettingsScreen カスタム背景色', () {
    testWidgets('保存済みのカスタム色が表示される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await repository.addCustomColor(0xFF123456);

      await pumpScreen(tester, repository);

      expect(find.byKey(const Key('custom_color_#123456')), findsOneWidget);
    });

    testWidgets('選択中のカスタム色には色コードが表示される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await repository.addCustomColor(0xFF123456);
      await repository.save(
        SlideshowSettings(backgroundColorValue: 0xFF123456),
      );

      await pumpScreen(tester, repository);

      expect(find.text('#123456'), findsOneWidget);
    });

    testWidgets('未選択のカスタム色には色コードが表示されない', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await repository.addCustomColor(0xFF123456);

      await pumpScreen(tester, repository);

      expect(find.text('#123456'), findsNothing);
    });

    testWidgets('カスタム色をタップすると背景色として保存される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await repository.addCustomColor(0xFF123456);
      await pumpScreen(tester, repository);

      await tester.tap(find.byKey(const Key('custom_color_#123456')));
      await tester.pumpAndSettle();

      final saved = await repository.load();
      expect(saved.backgroundColorValue, 0xFF123456);
    });

    testWidgets('色を追加ボタンでカラーピッカーが開く', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await pumpScreen(tester, repository);

      await tester.tap(find.byKey(SettingsScreen.addColorButtonKey));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('RGBを直接入力して作成した色が保存される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await pumpScreen(tester, repository);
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
}
