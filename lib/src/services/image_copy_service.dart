import 'dart:io';

/// External boundary for copying image files into a directory.
///
/// [IoImageCopyService] in production; replaced with a spy in tests.
abstract interface class ImageCopyService {
  /// Creates [directoryPath] (recursively, if needed) and copies each file in
  /// [sourcePaths] into it. Returns the number of files successfully copied.
  ///
  /// When a file with the same name already exists in the destination, the
  /// copy is saved under a numbered name (`name (1).ext`, `name (2).ext`, …)
  /// instead of overwriting it. Sources that cannot be copied (e.g. missing)
  /// are skipped and not counted.
  Future<int> copyInto({
    required List<String> sourcePaths,
    required String directoryPath,
  });
}

/// [ImageCopyService] implementation backed by dart:io.
class IoImageCopyService implements ImageCopyService {
  const IoImageCopyService();

  @override
  Future<int> copyInto({
    required List<String> sourcePaths,
    required String directoryPath,
  }) async {
    final directory = Directory(directoryPath);
    await directory.create(recursive: true);

    // Names already present or claimed by an earlier copy in this run, so two
    // sources with the same base name don't collide with each other either.
    final taken = <String>{
      for (final entity in directory.listSync())
        if (entity is File) _fileName(entity.path),
    };

    var copied = 0;
    for (final source in sourcePaths) {
      final name = _uniqueName(_fileName(source), taken);
      try {
        await File(source).copy('$directoryPath${Platform.pathSeparator}$name');
        taken.add(name);
        copied++;
      } on FileSystemException {
        // Skip a file that can't be copied (missing source, no write access,
        // etc.) and keep going.
      }
    }
    return copied;
  }

  static String _fileName(String path) =>
      path.split(Platform.pathSeparator).last;

  /// Returns [name] if unused in [taken], otherwise inserts a ` (n)` suffix
  /// before the extension until an unused name is found.
  static String _uniqueName(String name, Set<String> taken) {
    if (!taken.contains(name)) {
      return name;
    }
    final dot = name.lastIndexOf('.');
    final base = dot <= 0 ? name : name.substring(0, dot);
    final extension = dot <= 0 ? '' : name.substring(dot);
    for (var i = 1;; i++) {
      final candidate = '$base ($i)$extension';
      if (!taken.contains(candidate)) {
        return candidate;
      }
    }
  }
}
