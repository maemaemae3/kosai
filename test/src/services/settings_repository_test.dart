// Tests for the settings persistence repository
//
// Under test: SettingsRepository
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/models/slideshow_settings.dart';
import 'package:kosai/src/services/settings_repository.dart';

/// In-memory fake of KeyValueStore
class InMemoryKeyValueStore implements KeyValueStore {
  final Map<String, String> values = {};

  @override
  Future<String?> getString(String key) async => values[key];

  @override
  Future<void> setString(String key, String value) async {
    values[key] = value;
  }
}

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
        transitionEffect: TransitionEffect.slide,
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
}
