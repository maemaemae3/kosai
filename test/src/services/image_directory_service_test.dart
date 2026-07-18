// Tests for the directory image listing service
//
// Under test: ImageDirectoryService
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/services/image_directory_service.dart';

void main() {
  group('ImageDirectoryService.listImages', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('kosai_test_');
    });

    tearDown(() async {
      await tempDir.delete(recursive: true);
    });

    Future<void> createFile(String name) async {
      await File('${tempDir.path}${Platform.pathSeparator}$name')
          .writeAsBytes([0]);
    }

    test('画像ファイルだけを列挙する', () async {
      await createFile('a.jpg');
      await createFile('b.txt');
      await createFile('c.png');
      final sut = ImageDirectoryService();

      final result = await sut.listImages(tempDir.path);

      expect(result.map((p) => p.split(Platform.pathSeparator).last),
          ['a.jpg', 'c.png']);
    });

    test('対応する拡張子をすべて列挙する', () async {
      for (final name in [
        'a.jpg', 'b.jpeg', 'c.png', 'd.gif', 'e.webp', 'f.bmp',
      ]) {
        await createFile(name);
      }
      final sut = ImageDirectoryService();

      final result = await sut.listImages(tempDir.path);

      expect(result, hasLength(6));
    });

    test('大文字の拡張子も画像として扱う', () async {
      await createFile('PHOTO.JPG');
      final sut = ImageDirectoryService();

      final result = await sut.listImages(tempDir.path);

      expect(result, hasLength(1));
    });

    test('ファイル名の昇順でソートされる', () async {
      await createFile('b.png');
      await createFile('a.png');
      await createFile('c.png');
      final sut = ImageDirectoryService();

      final result = await sut.listImages(tempDir.path);

      expect(result.map((p) => p.split(Platform.pathSeparator).last),
          ['a.png', 'b.png', 'c.png']);
    });

    test('サブディレクトリ内のファイルは含まれない', () async {
      await Directory('${tempDir.path}${Platform.pathSeparator}sub')
          .create();
      await File(
        '${tempDir.path}${Platform.pathSeparator}sub'
        '${Platform.pathSeparator}nested.jpg',
      ).writeAsBytes([0]);
      final sut = ImageDirectoryService();

      final result = await sut.listImages(tempDir.path);

      expect(result, isEmpty);
    });

    test('空のディレクトリでは空リストを返す', () async {
      final sut = ImageDirectoryService();

      final result = await sut.listImages(tempDir.path);

      expect(result, isEmpty);
    });

    test('存在しないディレクトリでは空リストを返す', () async {
      final sut = ImageDirectoryService();

      final result = await sut.listImages(
        '${tempDir.path}${Platform.pathSeparator}not_exists',
      );

      expect(result, isEmpty);
    });
  });
}
