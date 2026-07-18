import 'package:file_picker/file_picker.dart';

/// External boundary for the directory picker dialog.
///
/// [FilePickerDirectoryPicker] in production; replaced with a stub in tests.
abstract interface class DirectoryPicker {
  /// Opens the directory picker dialog and returns the selected path.
  /// Null when cancelled.
  Future<String?> pickDirectory();
}

/// [DirectoryPicker] implementation backed by file_picker.
class FilePickerDirectoryPicker implements DirectoryPicker {
  const FilePickerDirectoryPicker();

  @override
  Future<String?> pickDirectory() => FilePicker.platform.getDirectoryPath();
}
