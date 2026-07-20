import '../models/slideshow_preset.dart';
import 'image_directory_service.dart';

/// Resolves a preset's items into a flat, playable list of image paths.
///
/// Directory items are expanded to their contained images at call time, so
/// files added or removed since the preset was created are picked up.
/// Duplicate paths (e.g. an image also reachable through an added
/// directory) are removed, keeping the first occurrence.
class PresetImageResolver {
  PresetImageResolver(this._imageDirectoryService);

  final ImageDirectoryService _imageDirectoryService;

  Future<List<String>> resolve(SlideshowPreset preset) async {
    final seen = <String>{};
    final result = <String>[];
    for (final item in preset.items) {
      final paths = switch (item.type) {
        PresetItemType.directory =>
          await _imageDirectoryService.listImages(item.path),
        PresetItemType.image => [item.path],
      };
      for (final path in paths) {
        if (seen.add(path)) {
          result.add(path);
        }
      }
    }
    return result;
  }
}
