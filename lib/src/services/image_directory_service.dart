import 'dart:io';

/// Service that lists the image files in a directory.
class ImageDirectoryService {
  /// Extensions treated as images (lowercase).
  static const Set<String> supportedExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.gif',
    '.webp',
    '.bmp',
  };

  /// Returns the paths of image files directly under [directoryPath], in ascending file name order.
  ///
  /// Does not descend into subdirectories. Returns an empty list when the
  /// directory does not exist or cannot be read.
  Future<List<String>> listImages(String directoryPath) async {
    final directory = Directory(directoryPath);
    if (!await directory.exists()) {
      return const [];
    }
    try {
      final paths = await directory
          .list(followLinks: false)
          .where((entity) => entity is File && _isImage(entity.path))
          .map((entity) => entity.path)
          .toList();
      paths.sort(
        (a, b) => _fileName(a).toLowerCase().compareTo(
              _fileName(b).toLowerCase(),
            ),
      );
      return paths;
    } on FileSystemException {
      return const [];
    }
  }

  static bool _isImage(String path) {
    final name = _fileName(path).toLowerCase();
    final dot = name.lastIndexOf('.');
    if (dot < 0) {
      return false;
    }
    return supportedExtensions.contains(name.substring(dot));
  }

  static String _fileName(String path) =>
      path.split(Platform.pathSeparator).last;
}
