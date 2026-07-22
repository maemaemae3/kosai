// Tests for the preset detail screen logic
//
// Under test: PresetDetailController
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/controllers/preset_detail_controller.dart';
import 'package:kosai/src/models/slideshow_preset.dart';
import 'package:kosai/src/services/image_directory_service.dart';
import 'package:kosai/src/services/preset_image_resolver.dart';
import 'package:kosai/src/services/presets_repository.dart';

import '../../helpers/in_memory_key_value_store.dart';
import '../../helpers/preset_stubs.dart';

PresetDetailController createController({
  SlideshowPreset? preset,
  PresetsRepository? repository,
  String? pickedDirectory = '/photos',
  Map<String, List<String>>? imagesByPath,
  List<String>? pickedImages,
  bool permissionGranted = true,
  StubPresetTransferService? transferService,
  SpyImageCopyService? copyService,
  PresetImageResolver? resolver,
}) {
  return PresetDetailController(
    preset: preset ?? SlideshowPreset(id: '1', name: '旅行'),
    repository: repository ?? PresetsRepository(InMemoryKeyValueStore()),
    directoryPicker: StubDirectoryPicker(pickedDirectory),
    imageDirectoryService: FakeImageDirectoryService(
      imagesByPath ??
          {
            '/photos': ['/photos/a.jpg', '/photos/b.jpg'],
          },
    ),
    imageFilePicker: StubImageFilePicker(pickedImages ?? const ['/img/a.jpg']),
    permissionService: StubMediaPermissionService(granted: permissionGranted),
    resolver: resolver ?? PresetImageResolver(ImageDirectoryService()),
    transferService: transferService ?? StubPresetTransferService(),
    copyService: copyService ?? SpyImageCopyService(),
  );
}

void main() {
  group('PresetDetailController 権限', () {
    test('権限が拒否された場合はpermissionDeniedになる', () async {
      final sut = createController(permissionGranted: false);

      await sut.addDirectory();

      expect(sut.permissionDenied, isTrue);
    });

    test('権限が拒否された場合はディレクトリが追加されない', () async {
      final sut = createController(permissionGranted: false);

      await sut.addDirectory();

      expect(sut.preset.items, isEmpty);
    });

    test('権限が拒否された場合は画像が追加されない', () async {
      final sut = createController(permissionGranted: false);

      await sut.addImages();

      expect(sut.preset.items, isEmpty);
    });
  });

  group('PresetDetailController.addDirectory', () {
    test('ディレクトリ内の画像がすべて個別の項目として追加され保存される', () async {
      final repository = PresetsRepository(InMemoryKeyValueStore());
      final sut = createController(repository: repository);

      await sut.addDirectory();

      expect(sut.preset.items, [
        PresetItem(type: PresetItemType.image, path: '/photos/a.jpg'),
        PresetItem(type: PresetItemType.image, path: '/photos/b.jpg'),
      ]);
      final saved = await repository.loadAll();
      expect(saved.single.items, sut.preset.items);
    });

    test('キャンセルすると項目は追加されない', () async {
      final sut = createController(pickedDirectory: null);

      await sut.addDirectory();

      expect(sut.preset.items, isEmpty);
    });

    test('画像が1枚もないディレクトリでは何も追加されない', () async {
      final sut = createController(imagesByPath: const {'/photos': []});

      await sut.addDirectory();

      expect(sut.preset.items, isEmpty);
    });

    test('既に含まれる画像は重複して追加されない', () async {
      final sut = createController();
      await sut.addDirectory();

      await sut.addDirectory();

      expect(sut.preset.items, hasLength(2));
    });
  });

  group('PresetDetailController.addImages', () {
    test('複数の画像項目を追加する', () async {
      final sut = createController(
        pickedImages: ['/img/a.jpg', '/img/b.jpg'],
      );

      await sut.addImages();

      expect(sut.preset.items, [
        PresetItem(type: PresetItemType.image, path: '/img/a.jpg'),
        PresetItem(type: PresetItemType.image, path: '/img/b.jpg'),
      ]);
    });

    test('既に含まれる項目は重複して追加されない', () async {
      final sut = createController(pickedImages: ['/img/a.jpg']);
      await sut.addImages();

      await sut.addImages();

      expect(sut.preset.items, hasLength(1));
    });
  });

  group('PresetDetailController 選択と削除', () {
    test('removeSelectedで選択した項目だけが消える', () async {
      final sut = createController(
        pickedImages: ['/img/a.jpg', '/img/b.jpg'],
      );
      await sut.addImages();
      final target = sut.preset.items.first;
      sut.startSelection(target);

      await sut.removeSelected();

      expect(sut.preset.items, [
        PresetItem(type: PresetItemType.image, path: '/img/b.jpg'),
      ]);
    });

    test('removeSelectedの後は選択モードが終わる', () async {
      final sut = createController(pickedImages: ['/img/a.jpg']);
      await sut.addImages();
      sut.startSelection(sut.preset.items.first);

      await sut.removeSelected();

      expect(sut.selectionMode, isFalse);
    });
  });

  group('PresetDetailController.reload', () {
    test('リポジトリの最新状態を反映する', () async {
      final repository = PresetsRepository(InMemoryKeyValueStore());
      final preset = SlideshowPreset(
        id: '1',
        name: '旅行',
        items: [PresetItem(type: PresetItemType.image, path: '/img/a.jpg')],
      );
      await repository.saveAll([preset]);
      final sut = createController(preset: preset, repository: repository);
      // Simulate an external change (e.g. deleted during slideshow playback).
      await repository.upsert(preset.copyWith(items: []));

      await sut.reload();

      expect(sut.preset.items, isEmpty);
    });

    test('リポジトリに存在しない場合は何もしない', () async {
      final repository = PresetsRepository(InMemoryKeyValueStore());
      final sut = createController(
        preset: SlideshowPreset(id: '1', name: '旅行'),
        repository: repository,
      );

      await sut.reload();

      expect(sut.preset.name, '旅行');
    });
  });

  group('PresetDetailController.rename', () {
    test('名前が変わり保存される', () async {
      final repository = PresetsRepository(InMemoryKeyValueStore());
      final sut = createController(repository: repository);

      await sut.rename('旅行2');

      expect(sut.preset.name, '旅行2');
      expect((await repository.loadAll()).single.name, '旅行2');
    });
  });

  group('PresetDetailController.resolveImages', () {
    test('プリセットの項目を解決した画像パスを返す', () async {
      final tempDir = await Directory.systemTemp.createTemp('kosai_test_');
      addTearDown(() => tempDir.delete(recursive: true));
      final imagePath = '${tempDir.path}${Platform.pathSeparator}a.jpg';
      await File(imagePath).writeAsBytes([0]);
      final sut = createController(
        preset: SlideshowPreset(
          id: '1',
          name: '旅行',
          items: [PresetItem(type: PresetItemType.directory, path: tempDir.path)],
        ),
      );

      final result = await sut.resolveImages();

      expect(result, [imagePath]);
    });
  });

  group('PresetDetailController.copyImages', () {
    SlideshowPreset presetWithImages() => SlideshowPreset(
          id: '1',
          name: '旅行',
          items: [
            PresetItem(type: PresetItemType.image, path: '/img/a.jpg'),
            PresetItem(type: PresetItemType.image, path: '/img/b.jpg'),
          ],
        );

    test('解決した画像を選択したフォルダへ渡しコピー枚数を返す', () async {
      final copyService = SpyImageCopyService(copiedCount: 2);
      final sut = createController(
        preset: presetWithImages(),
        pickedDirectory: '/dest',
        copyService: copyService,
      );

      final result = await sut.copyImages();

      expect(result, 2);
      expect(copyService.lastSourcePaths, ['/img/a.jpg', '/img/b.jpg']);
      expect(copyService.lastDirectoryPath, '/dest');
    });

    test('新規フォルダ名を指定するとサブフォルダのパスへ渡す', () async {
      final copyService = SpyImageCopyService();
      final sut = createController(
        preset: presetWithImages(),
        pickedDirectory: '/dest',
        copyService: copyService,
      );

      await sut.copyImages(newFolderName: '旅行の写真');

      expect(
        copyService.lastDirectoryPath,
        '/dest${Platform.pathSeparator}旅行の写真',
      );
    });

    test('新規フォルダ名の禁止文字は除去される', () async {
      final copyService = SpyImageCopyService();
      final sut = createController(
        preset: presetWithImages(),
        pickedDirectory: '/dest',
        copyService: copyService,
      );

      await sut.copyImages(newFolderName: 'a/b:c');

      expect(
        copyService.lastDirectoryPath,
        '/dest${Platform.pathSeparator}abc',
      );
    });

    test('新規フォルダ名が空白のみの場合は選択したフォルダへ直接コピーする', () async {
      final copyService = SpyImageCopyService();
      final sut = createController(
        preset: presetWithImages(),
        pickedDirectory: '/dest',
        copyService: copyService,
      );

      await sut.copyImages(newFolderName: '   ');

      expect(copyService.lastDirectoryPath, '/dest');
    });

    test('フォルダ選択がキャンセルされたらnullを返しコピーしない', () async {
      final copyService = SpyImageCopyService();
      final sut = createController(
        preset: presetWithImages(),
        pickedDirectory: null,
        copyService: copyService,
      );

      final result = await sut.copyImages();

      expect(result, isNull);
      expect(copyService.callCount, 0);
    });

    test('権限が拒否された場合はnullを返しコピーしない', () async {
      final copyService = SpyImageCopyService();
      final sut = createController(
        preset: presetWithImages(),
        permissionGranted: false,
        copyService: copyService,
      );

      final result = await sut.copyImages();

      expect(result, isNull);
      expect(sut.permissionDenied, isTrue);
      expect(copyService.callCount, 0);
    });

    test('コピー対象の画像が0枚の場合は0を返しコピーしない', () async {
      final copyService = SpyImageCopyService();
      final sut = createController(
        preset: SlideshowPreset(id: '1', name: '旅行'),
        pickedDirectory: '/dest',
        copyService: copyService,
      );

      final result = await sut.copyImages();

      expect(result, 0);
      expect(copyService.callCount, 0);
    });
  });

  group('PresetDetailController.exportPreset', () {
    test('プリセット名のファイル名でJSONを渡す', () async {
      final transferService = StubPresetTransferService();
      final sut = createController(
        preset: SlideshowPreset(id: '1', name: '旅行'),
        transferService: transferService,
      );

      final result = await sut.exportPreset();

      expect(result, isTrue);
      expect(transferService.lastExportFileName, '旅行.json');
      expect(transferService.lastExportJson, isNotNull);
    });

    test('ファイル名に使えない文字は除去される', () async {
      final transferService = StubPresetTransferService();
      final sut = createController(
        preset: SlideshowPreset(id: '1', name: 'a/b:c'),
        transferService: transferService,
      );

      await sut.exportPreset();

      expect(transferService.lastExportFileName, 'abc.json');
    });
  });
}
