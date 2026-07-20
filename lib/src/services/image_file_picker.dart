import 'package:file_picker/file_picker.dart';

/// External boundary for picking multiple image files.
///
/// [FilePickerImageFilePicker] in production; replaced with a stub in tests.
abstract interface class ImageFilePicker {
  /// Opens the file picker dialog restricted to images and returns the
  /// selected paths. Empty when cancelled.
  Future<List<String>> pickImages();
}

/// [ImageFilePicker] implementation backed by file_picker.
class FilePickerImageFilePicker implements ImageFilePicker {
  const FilePickerImageFilePicker();

  @override
  Future<List<String>> pickImages() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.image,
    );
    if (result == null) {
      return const [];
    }
    return result.files.map((file) => file.path).whereType<String>().toList();
  }
}
