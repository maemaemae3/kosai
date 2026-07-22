// Tests for the image copy service
//
// Under test: ImageCopyService
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/services/image_copy_service.dart';

void main() {
  group('IoImageCopyService.copyInto', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('kosai_test_');
    });

    tearDown(() async {
      await tempDir.delete(recursive: true);
    });

    String path(String name) => '${tempDir.path}${Platform.pathSeparator}$name';

    Future<String> createSource(String name, List<int> bytes) async {
      final file = File(path(name));
      await file.writeAsBytes(bytes);
      return file.path;
    }

    List<String> namesIn(String directory) =>
        Directory(directory)
            .listSync()
            .whereType<File>()
            .map((f) => f.path.split(Platform.pathSeparator).last)
            .toList()
          ..sort();

    test('存在しないコピー先ディレクトリを作成してコピーする', () async {
      final source = await createSource('a.jpg', [1]);
      final destination = path('out');
      final sut = const IoImageCopyService();

      final copied = await sut.copyInto(
        sourcePaths: [source],
        directoryPath: destination,
      );

      expect(copied, 1);
      expect(Directory(destination).existsSync(), isTrue);
      expect(namesIn(destination), ['a.jpg']);
    });

    test('複数の画像をコピーする', () async {
      final a = await createSource('a.jpg', [1]);
      final b = await createSource('b.png', [2]);
      final destination = path('out');
      final sut = const IoImageCopyService();

      final copied = await sut.copyInto(
        sourcePaths: [a, b],
        directoryPath: destination,
      );

      expect(copied, 2);
      expect(namesIn(destination), ['a.jpg', 'b.png']);
    });

    test('同名ファイルがある場合は別名で保存し既存を上書きしない', () async {
      final source = await createSource('a.jpg', [1, 2, 3]);
      final destination = Directory(path('out'));
      await destination.create();
      final existing = File('${destination.path}${Platform.pathSeparator}a.jpg');
      await existing.writeAsBytes([9]);
      final sut = const IoImageCopyService();

      final copied = await sut.copyInto(
        sourcePaths: [source],
        directoryPath: destination.path,
      );

      expect(copied, 1);
      expect(namesIn(destination.path), ['a (1).jpg', 'a.jpg']);
      // Existing file is untouched.
      expect(await existing.readAsBytes(), [9]);
      expect(
        await File('${destination.path}${Platform.pathSeparator}a (1).jpg')
            .readAsBytes(),
        [1, 2, 3],
      );
    });

    test('同じ名前が複数回衝突すると連番が増える', () async {
      final destination = Directory(path('out'));
      await destination.create();
      await File('${destination.path}${Platform.pathSeparator}a.jpg')
          .writeAsBytes([0]);
      final s1 = await createSource('a.jpg', [2]);

      // A second distinct source with the same base name, in another dir.
      final other = await Directory.systemTemp.createTemp('kosai_src_');
      addTearDown(() => other.delete(recursive: true));
      final s2 = File('${other.path}${Platform.pathSeparator}a.jpg');
      await s2.writeAsBytes([3]);
      final sut = const IoImageCopyService();

      final copied = await sut.copyInto(
        sourcePaths: [s1, s2.path],
        directoryPath: destination.path,
      );

      expect(copied, 2);
      expect(namesIn(destination.path), ['a (1).jpg', 'a (2).jpg', 'a.jpg']);
    });

    test('拡張子のないファイルも別名で保存できる', () async {
      final destination = Directory(path('out'));
      await destination.create();
      await File('${destination.path}${Platform.pathSeparator}photo')
          .writeAsBytes([0]);
      final source = await createSource('photo', [1]);
      final sut = const IoImageCopyService();

      await sut.copyInto(
        sourcePaths: [source],
        directoryPath: destination.path,
      );

      expect(namesIn(destination.path), ['photo', 'photo (1)']);
    });

    test('存在しないソースはスキップしカウントに含めない', () async {
      final source = await createSource('a.jpg', [1]);
      final destination = path('out');
      final sut = const IoImageCopyService();

      final copied = await sut.copyInto(
        sourcePaths: [source, path('missing.jpg')],
        directoryPath: destination,
      );

      expect(copied, 1);
      expect(namesIn(destination), ['a.jpg']);
    });
  });
}
