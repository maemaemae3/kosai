// Tests for the settings persistence repository
//
// Under test: SettingsRepository
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/models/app_theme_mode.dart';
import 'package:kosai/src/models/slideshow_settings.dart';
import 'package:kosai/src/services/settings_repository.dart';

import '../../helpers/in_memory_key_value_store.dart';

void main() {
  group('SettingsRepository', () {
    test('保存した設定を読み込める', () async {
      final store = InMemoryKeyValueStore();
      final sut = SettingsRepository(store);
      final settings = SlideshowSettings(
        intervalSeconds: 30,
        useRandomInterval: true,
        randomMinSeconds: 2,
        randomMaxSeconds: 120,
        transitionEffect: TransitionEffect.slideLeft,
        backgroundColorValue: 0xFF123456,
        imageFit: ImageFit.cover,
      );

      await sut.save(settings);
      final result = await sut.load();

      expect(result, settings);
    });

    test('未保存の状態ではデフォルト設定を返す', () async {
      final sut = SettingsRepository(InMemoryKeyValueStore());

      final result = await sut.load();

      expect(result, SlideshowSettings());
    });

    test('壊れたJSONが保存されていてもデフォルト設定を返す', () async {
      final store = InMemoryKeyValueStore();
      store.values['slideshow_settings'] = '{broken json';
      final sut = SettingsRepository(store);

      final result = await sut.load();

      expect(result, SlideshowSettings());
    });

    test('JSONとして正しいが範囲外の値ならデフォルト設定を返す', () async {
      final store = InMemoryKeyValueStore();
      store.values['slideshow_settings'] = '{"intervalSeconds": 9999}';
      final sut = SettingsRepository(store);

      final result = await sut.load();

      expect(result, SlideshowSettings());
    });
  });

  group('SettingsRepository カスタム背景色', () {
    test('追加したカスタム色を読み込める', () async {
      final sut = SettingsRepository(InMemoryKeyValueStore());

      await sut.addCustomColor(0xFF123456);
      final result = await sut.loadCustomColors();

      expect(result.colors, [0xFF123456]);
    });

    test('新しい色ほど先頭に並ぶ', () async {
      final sut = SettingsRepository(InMemoryKeyValueStore());

      await sut.addCustomColor(0xFF111111);
      await sut.addCustomColor(0xFF222222);
      final result = await sut.loadCustomColors();

      expect(result.colors, [0xFF222222, 0xFF111111]);
    });

    test('未保存の状態では空のパレットを返す', () async {
      final sut = SettingsRepository(InMemoryKeyValueStore());

      final result = await sut.loadCustomColors();

      expect(result.colors, isEmpty);
    });

    test('壊れたJSONが保存されていても空のパレットを返す', () async {
      final store = InMemoryKeyValueStore();
      store.values['custom_colors'] = '{broken';
      final sut = SettingsRepository(store);

      final result = await sut.loadCustomColors();

      expect(result.colors, isEmpty);
    });

    test('20個を超えて追加すると古い色が消える', () async {
      final sut = SettingsRepository(InMemoryKeyValueStore());

      for (var i = 1; i <= 21; i++) {
        await sut.addCustomColor(0xFF000000 + i);
      }
      final result = await sut.loadCustomColors();

      expect(result.colors, hasLength(20));
      expect(result.colors.contains(0xFF000001), isFalse);
    });
  });

  group('SettingsRepository テーマモード', () {
    test('保存したテーマモードを読み込める', () async {
      final sut = SettingsRepository(InMemoryKeyValueStore());

      await sut.saveThemeMode(AppThemeMode.dark);
      final result = await sut.loadThemeMode();

      expect(result, AppThemeMode.dark);
    });

    test('未保存の状態ではシステムを返す', () async {
      final sut = SettingsRepository(InMemoryKeyValueStore());

      final result = await sut.loadThemeMode();

      expect(result, AppThemeMode.system);
    });

    test('不明な値が保存されていてもシステムを返す', () async {
      final store = InMemoryKeyValueStore();
      store.values['theme_mode'] = 'unknown';
      final sut = SettingsRepository(store);

      final result = await sut.loadThemeMode();

      expect(result, AppThemeMode.system);
    });
  });
}
