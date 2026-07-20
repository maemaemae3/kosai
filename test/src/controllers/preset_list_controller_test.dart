// Tests for the preset list (home) screen logic
//
// Under test: PresetListController
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/controllers/preset_list_controller.dart';
import 'package:kosai/src/models/preset_view_mode.dart';
import 'package:kosai/src/models/slideshow_preset.dart';
import 'package:kosai/src/services/presets_repository.dart';

import '../../helpers/in_memory_key_value_store.dart';
import '../../helpers/preset_stubs.dart';

PresetListController createController({
  PresetsRepository? repository,
  String? importResult,
  String Function()? idGenerator,
}) {
  var counter = 0;
  return PresetListController(
    repository: repository ?? PresetsRepository(InMemoryKeyValueStore()),
    transferService: StubPresetTransferService(importResult: importResult),
    idGenerator: idGenerator ?? (() => 'id-${counter++}'),
  );
}

void main() {
  group('PresetListController.load', () {
    test('保存済みのプリセットと表示モードを読み込む', () async {
      final repository = PresetsRepository(InMemoryKeyValueStore());
      await repository.saveAll([SlideshowPreset(id: '1', name: '旅行')]);
      await repository.saveViewMode(PresetViewMode.list);
      final sut = createController(repository: repository);

      await sut.load();

      expect(sut.presets, [SlideshowPreset(id: '1', name: '旅行')]);
      expect(sut.viewMode, PresetViewMode.list);
    });
  });

  group('PresetListController.createPreset', () {
    test('新しいidでプリセットが作成され保存される', () async {
      final repository = PresetsRepository(InMemoryKeyValueStore());
      final sut = createController(repository: repository);
      await sut.load();

      final created = await sut.createPreset('旅行');

      expect(created.name, '旅行');
      expect(sut.presets.map((p) => p.name), ['旅行']);
      expect((await repository.loadAll()).map((p) => p.name), ['旅行']);
    });
  });

  group('PresetListController.renamePreset', () {
    test('名前が変わり永続化される', () async {
      final repository = PresetsRepository(InMemoryKeyValueStore());
      final sut = createController(repository: repository);
      final created = await sut.createPreset('旅行');

      await sut.renamePreset(created.id, '旅行2');

      expect(sut.presets.single.name, '旅行2');
      expect((await repository.loadAll()).single.name, '旅行2');
    });
  });

  group('PresetListController 選択と削除', () {
    test('startSelectionで選択モードになる', () async {
      final sut = createController();
      final created = await sut.createPreset('旅行');

      sut.startSelection(created.id);

      expect(sut.selectionMode, isTrue);
      expect(sut.selectedIds, {created.id});
    });

    test('最後の選択をtoggleSelectedで解除すると選択モードが終わる', () async {
      final sut = createController();
      final created = await sut.createPreset('旅行');
      sut.startSelection(created.id);

      sut.toggleSelected(created.id);

      expect(sut.selectionMode, isFalse);
    });

    test('deleteSelectedは選択したプリセットだけを削除する', () async {
      final repository = PresetsRepository(InMemoryKeyValueStore());
      final sut = createController(repository: repository);
      final a = await sut.createPreset('旅行');
      final b = await sut.createPreset('仕事');
      sut.startSelection(a.id);

      await sut.deleteSelected();

      expect(sut.presets.map((p) => p.id), [b.id]);
      expect((await repository.loadAll()).map((p) => p.id), [b.id]);
    });

    test('deleteSelectedの後は選択モードが終わる', () async {
      final sut = createController();
      final created = await sut.createPreset('旅行');
      sut.startSelection(created.id);

      await sut.deleteSelected();

      expect(sut.selectionMode, isFalse);
    });
  });

  group('PresetListController.toggleViewMode', () {
    test('表示モードが切り替わり永続化される', () async {
      final repository = PresetsRepository(InMemoryKeyValueStore());
      final sut = createController(repository: repository);
      await sut.load();

      await sut.toggleViewMode();

      expect(sut.viewMode, PresetViewMode.list);
      expect(await repository.loadViewMode(), PresetViewMode.list);
    });
  });

  group('PresetListController.importPresets', () {
    test('新しいidを割り当ててプリセットを追加する', () async {
      final exported = encodePresetExport([
        SlideshowPreset(id: 'old-id', name: 'インポート'),
      ]);
      final sut = createController(importResult: exported);
      await sut.load();

      final result = await sut.importPresets();

      expect(result, PresetImportResult.imported);
      expect(sut.presets, hasLength(1));
      expect(sut.presets.single.name, 'インポート');
      expect(sut.presets.single.id, isNot('old-id'));
    });

    test('不正なJSONの場合はinvalidを返し既存プリセットを変えない', () async {
      final sut = createController(importResult: 'not json');
      await sut.createPreset('旅行');

      final result = await sut.importPresets();

      expect(result, PresetImportResult.invalid);
      expect(sut.presets, hasLength(1));
    });

    test('キャンセル時はcancelledを返す', () async {
      final sut = createController(importResult: null);
      await sut.load();

      final result = await sut.importPresets();

      expect(result, PresetImportResult.cancelled);
      expect(sut.presets, isEmpty);
    });
  });
}
