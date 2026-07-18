// Tests for the settings screen
//
// Under test: SettingsScreen
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/models/slideshow_settings.dart';
import 'package:kosai/src/screens/settings_screen.dart';
import 'package:kosai/src/services/settings_repository.dart';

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
}
