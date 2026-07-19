import 'dart:io';

/// External boundary for deleting image files.
///
/// [IoImageFileService] in production; replaced with a fake in tests.
abstract interface class ImageFileService {
  /// Deletes the file at [path]. Throws [FileSystemException] on failure.
  Future<void> delete(String path);
}

/// [ImageFileService] implementation backed by dart:io.
class IoImageFileService implements ImageFileService {
  const IoImageFileService();

  @override
  Future<void> delete(String path) => File(path).delete();
}
