// Tests for resolving a preset's items into playable image paths
//
// Under test: PresetImageResolver
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/models/slideshow_preset.dart';
import 'package:kosai/src/services/image_directory_service.dart';
import 'package:kosai/src/services/preset_image_resolver.dart';

void main() {
  group('PresetImageResolver.resolve', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('kosai_test_');
    });

    tearDown(() async {
      await tempDir.delete(recursive: true);
    });

    Future<String> createFile(String name) async {
      final path = '${tempDir.path}${Platform.pathSeparator}$name';
      await File(path).writeAsBytes([0]);
      return path;
    }

    test('ディレクトリ項目は中の画像を列挙する', () async {
      final a = await createFile('a.jpg');
      final b = await createFile('b.jpg');
      final preset = SlideshowPreset(
        id: '1',
        name: '旅行',
        items: [PresetItem(type: PresetItemType.directory, path: tempDir.path)],
      );
      final sut = PresetImageResolver(ImageDirectoryService());

      final result = await sut.resolve(preset);

      expect(result, [a, b]);
    });

    test('画像項目はそのままのパスで含まれる', () async {
      final image = await createFile('a.jpg');
      final preset = SlideshowPreset(
        id: '1',
        name: '旅行',
        items: [PresetItem(type: PresetItemType.image, path: image)],
      );
      final sut = PresetImageResolver(ImageDirectoryService());

      final result = await sut.resolve(preset);

      expect(result, [image]);
    });

    test('存在しないディレクトリは0枚として扱う', () async {
      final preset = SlideshowPreset(
        id: '1',
        name: '旅行',
        items: [
          PresetItem(
            type: PresetItemType.directory,
            path: '${tempDir.path}${Platform.pathSeparator}not_exists',
          ),
        ],
      );
      final sut = PresetImageResolver(ImageDirectoryService());

      final result = await sut.resolve(preset);

      expect(result, isEmpty);
    });

    test('項目の追加順が保たれる', () async {
      final imageDir = await Directory(
        '${tempDir.path}${Platform.pathSeparator}dir',
      ).create();
      final inDir = '${imageDir.path}${Platform.pathSeparator}z.jpg';
      await File(inDir).writeAsBytes([0]);
      final standalone = await createFile('a.jpg');
      final preset = SlideshowPreset(
        id: '1',
        name: '旅行',
        items: [
          PresetItem(type: PresetItemType.image, path: standalone),
          PresetItem(type: PresetItemType.directory, path: imageDir.path),
        ],
      );
      final sut = PresetImageResolver(ImageDirectoryService());

      final result = await sut.resolve(preset);

      expect(result, [standalone, inDir]);
    });

    test('重複する画像パスは1回だけ含める', () async {
      final image = await createFile('a.jpg');
      final preset = SlideshowPreset(
        id: '1',
        name: '旅行',
        items: [
          PresetItem(type: PresetItemType.directory, path: tempDir.path),
          PresetItem(type: PresetItemType.image, path: image),
        ],
      );
      final sut = PresetImageResolver(ImageDirectoryService());

      final result = await sut.resolve(preset);

      expect(result, [image]);
    });
  });
}
