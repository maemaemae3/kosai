// Tests for the home screen logic
//
// Under test: HomeController
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/controllers/home_controller.dart';
import 'package:kosai/src/services/directory_picker.dart';
import 'package:kosai/src/services/image_directory_service.dart';
import 'package:kosai/src/services/media_permission_service.dart';

/// Stub DirectoryPicker that always returns a fixed result
class StubDirectoryPicker implements DirectoryPicker {
  StubDirectoryPicker(this.result);

  final String? result;

  @override
  Future<String?> pickDirectory() async => result;
}

/// Stub MediaPermissionService that always returns a fixed permission result
class StubMediaPermissionService implements MediaPermissionService {
  StubMediaPermissionService({this.granted = true});

  final bool granted;

  @override
  Future<bool> ensurePhotoAccess() async => granted;
}

/// Fake ImageDirectoryService that returns a fixed list per directory
class FakeImageDirectoryService implements ImageDirectoryService {
  FakeImageDirectoryService(this.imagesByPath);

  final Map<String, List<String>> imagesByPath;

  @override
  Future<List<String>> listImages(String directoryPath) async =>
      imagesByPath[directoryPath] ?? const [];
}

HomeController createController({
  String? pickedPath = '/photos',
  bool permissionGranted = true,
  Map<String, List<String>>? imagesByPath,
}) {
  return HomeController(
    directoryPicker: StubDirectoryPicker(pickedPath),
    permissionService: StubMediaPermissionService(granted: permissionGranted),
    imageDirectoryService: FakeImageDirectoryService(
      imagesByPath ??
          {
            '/photos': ['/photos/a.jpg', '/photos/b.jpg', '/photos/c.jpg'],
          },
    ),
  );
}

void main() {
  group('HomeController ディレクトリ選択', () {
    test('選択したディレクトリの画像一覧が読み込まれる', () async {
      final sut = createController();

      await sut.pickDirectory();

      expect(sut.images, ['/photos/a.jpg', '/photos/b.jpg', '/photos/c.jpg']);
    });

    test('読み込み直後はすべての画像が選択されている', () async {
      final sut = createController();

      await sut.pickDirectory();

      expect(sut.selectedImages, sut.images.toSet());
    });

    test('選択をキャンセルすると状態は変わらない', () async {
      final sut = createController(pickedPath: null);

      await sut.pickDirectory();

      expect(sut.directoryPath, isNull);
    });

    test('権限が拒否されるとpermissionDeniedになる', () async {
      final sut = createController(permissionGranted: false);

      await sut.pickDirectory();

      expect(sut.permissionDenied, isTrue);
    });

    test('権限が拒否されると画像一覧は空のまま', () async {
      final sut = createController(permissionGranted: false);

      await sut.pickDirectory();

      expect(sut.images, isEmpty);
    });

    test('画像が1枚もないディレクトリでは空の一覧になる', () async {
      final sut = createController(imagesByPath: {'/photos': []});

      await sut.pickDirectory();

      expect(sut.images, isEmpty);
    });
  });

  group('HomeController 画像の選択', () {
    test('toggleSelectionで選択を解除できる', () async {
      final sut = createController();
      await sut.pickDirectory();

      sut.toggleSelection('/photos/b.jpg');

      expect(sut.selectedImages.contains('/photos/b.jpg'), isFalse);
    });

    test('toggleSelectionで再選択できる', () async {
      final sut = createController();
      await sut.pickDirectory();
      sut.toggleSelection('/photos/b.jpg');

      sut.toggleSelection('/photos/b.jpg');

      expect(sut.selectedImages.contains('/photos/b.jpg'), isTrue);
    });

    test('clearSelectionですべての選択が解除される', () async {
      final sut = createController();
      await sut.pickDirectory();

      sut.clearSelection();

      expect(sut.selectedImages, isEmpty);
    });

    test('selectAllですべての画像が選択される', () async {
      final sut = createController();
      await sut.pickDirectory();
      sut.clearSelection();

      sut.selectAll();

      expect(sut.selectedImages, sut.images.toSet());
    });
  });

  group('HomeController 画像一覧の再読み込み', () {
    test('refreshImagesで一覧が最新の内容に更新される', () async {
      final imagesByPath = {
        '/photos': ['/photos/a.jpg', '/photos/b.jpg', '/photos/c.jpg'],
      };
      final sut = createController(imagesByPath: imagesByPath);
      await sut.pickDirectory();
      imagesByPath['/photos'] = ['/photos/a.jpg', '/photos/c.jpg'];

      await sut.refreshImages();

      expect(sut.images, ['/photos/a.jpg', '/photos/c.jpg']);
    });

    test('refreshImagesで存在しなくなった画像は選択から外れる', () async {
      final imagesByPath = {
        '/photos': ['/photos/a.jpg', '/photos/b.jpg', '/photos/c.jpg'],
      };
      final sut = createController(imagesByPath: imagesByPath);
      await sut.pickDirectory();
      imagesByPath['/photos'] = ['/photos/a.jpg', '/photos/c.jpg'];

      await sut.refreshImages();

      expect(sut.selectedImages, {'/photos/a.jpg', '/photos/c.jpg'});
    });

    test('refreshImagesは既存の選択解除を維持する', () async {
      final sut = createController();
      await sut.pickDirectory();
      sut.toggleSelection('/photos/b.jpg');

      await sut.refreshImages();

      expect(sut.selectedImages.contains('/photos/b.jpg'), isFalse);
    });

    test('ディレクトリ未選択のrefreshImagesは何もしない', () async {
      final sut = createController();

      await sut.refreshImages();

      expect(sut.images, isEmpty);
    });
  });

  group('HomeController スライドショー開始可否', () {
    test('画像が選択されていれば開始できる', () async {
      final sut = createController();
      await sut.pickDirectory();

      expect(sut.canStartSlideshow, isTrue);
    });

    test('選択が空だと開始できない', () async {
      final sut = createController();
      await sut.pickDirectory();

      sut.clearSelection();

      expect(sut.canStartSlideshow, isFalse);
    });

    test('選択画像は一覧の並び順で返される', () async {
      final sut = createController();
      await sut.pickDirectory();
      sut.toggleSelection('/photos/b.jpg');

      final result = sut.selectedInOrder;

      expect(result, ['/photos/a.jpg', '/photos/c.jpg']);
    });
  });
}
