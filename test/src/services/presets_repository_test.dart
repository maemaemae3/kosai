// Tests for the presets persistence repository
//
// Under test: PresetsRepository
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/models/preset_view_mode.dart';
import 'package:kosai/src/models/slideshow_preset.dart';
import 'package:kosai/src/services/presets_repository.dart';

import '../../helpers/in_memory_key_value_store.dart';

void main() {
  group('PresetsRepository.loadAll', () {
    test('未保存の状態では空リストを返す', () async {
      final sut = PresetsRepository(InMemoryKeyValueStore());

      final result = await sut.loadAll();

      expect(result, isEmpty);
    });

    test('壊れたJSONが保存されていても空リストを返す', () async {
      final store = InMemoryKeyValueStore();
      store.values['slideshow_presets'] = '{broken json';
      final sut = PresetsRepository(store);

      final result = await sut.loadAll();

      expect(result, isEmpty);
    });

    test('保存したプリセットを読み込める', () async {
      final sut = PresetsRepository(InMemoryKeyValueStore());
      final preset = SlideshowPreset(id: '1', name: '旅行');

      await sut.saveAll([preset]);
      final result = await sut.loadAll();

      expect(result, [preset]);
    });

    test('一部のエントリが壊れていても残りは読み込める', () async {
      final store = InMemoryKeyValueStore();
      store.values['slideshow_presets'] =
          '[{"id":"1","name":"旅行","items":[]}, {"name":""}, 123]';
      final sut = PresetsRepository(store);

      final result = await sut.loadAll();

      expect(result, [SlideshowPreset(id: '1', name: '旅行')]);
    });
  });

  group('PresetsRepository.upsert', () {
    test('新しいidの場合は末尾に追加される', () async {
      final sut = PresetsRepository(InMemoryKeyValueStore());
      await sut.saveAll([SlideshowPreset(id: '1', name: '旅行')]);

      await sut.upsert(SlideshowPreset(id: '2', name: '仕事'));
      final result = await sut.loadAll();

      expect(result.map((p) => p.id), ['1', '2']);
    });

    test('既存のidの場合は置き換えられる', () async {
      final sut = PresetsRepository(InMemoryKeyValueStore());
      await sut.saveAll([SlideshowPreset(id: '1', name: '旅行')]);

      await sut.upsert(SlideshowPreset(id: '1', name: '旅行2'));
      final result = await sut.loadAll();

      expect(result, [SlideshowPreset(id: '1', name: '旅行2')]);
    });
  });

  group('PresetsRepository.removeByIds', () {
    test('指定したidのプリセットだけが消える', () async {
      final sut = PresetsRepository(InMemoryKeyValueStore());
      await sut.saveAll([
        SlideshowPreset(id: '1', name: '旅行'),
        SlideshowPreset(id: '2', name: '仕事'),
      ]);

      await sut.removeByIds({'1'});
      final result = await sut.loadAll();

      expect(result, [SlideshowPreset(id: '2', name: '仕事')]);
    });
  });

  group('PresetsRepository.removeItemFromPreset', () {
    test('指定したプリセットから指定した項目だけが消える', () async {
      final sut = PresetsRepository(InMemoryKeyValueStore());
      final a = PresetItem(type: PresetItemType.image, path: '/a.jpg');
      final b = PresetItem(type: PresetItemType.image, path: '/b.jpg');
      await sut.saveAll([
        SlideshowPreset(id: '1', name: '旅行', items: [a, b]),
      ]);

      await sut.removeItemFromPreset('1', a);
      final result = await sut.loadAll();

      expect(result.single.items, [b]);
    });

    test('存在しないプリセットIDの場合は何も変わらない', () async {
      final sut = PresetsRepository(InMemoryKeyValueStore());
      final preset = SlideshowPreset(
        id: '1',
        name: '旅行',
        items: [PresetItem(type: PresetItemType.image, path: '/a.jpg')],
      );
      await sut.saveAll([preset]);

      await sut.removeItemFromPreset(
        'unknown',
        PresetItem(type: PresetItemType.image, path: '/a.jpg'),
      );
      final result = await sut.loadAll();

      expect(result, [preset]);
    });
  });

  group('PresetsRepository 表示モード', () {
    test('未保存の状態ではグリッドを返す', () async {
      final sut = PresetsRepository(InMemoryKeyValueStore());

      final result = await sut.loadViewMode();

      expect(result, PresetViewMode.grid);
    });

    test('保存した表示モードを読み込める', () async {
      final sut = PresetsRepository(InMemoryKeyValueStore());

      await sut.saveViewMode(PresetViewMode.list);
      final result = await sut.loadViewMode();

      expect(result, PresetViewMode.list);
    });

    test('不明な値が保存されていてもグリッドを返す', () async {
      final store = InMemoryKeyValueStore();
      store.values['preset_view_mode'] = 'unknown';
      final sut = PresetsRepository(store);

      final result = await sut.loadViewMode();

      expect(result, PresetViewMode.grid);
    });
  });
}
