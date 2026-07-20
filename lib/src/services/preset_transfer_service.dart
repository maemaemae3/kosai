import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';

/// External boundary for exporting/importing presets as JSON files.
///
/// [FilePickerPresetTransferService] in production; replaced with a stub in
/// tests.
abstract interface class PresetTransferService {
  /// Opens a save dialog for [fileName] and writes [json] to it.
  /// Returns false when the user cancels.
  Future<bool> exportJson({required String fileName, required String json});

  /// Opens a file picker and returns the selected file's content.
  /// Null when cancelled.
  Future<String?> importJson();
}

/// [PresetTransferService] implementation backed by file_picker.
class FilePickerPresetTransferService implements PresetTransferService {
  const FilePickerPresetTransferService();

  @override
  Future<bool> exportJson({
    required String fileName,
    required String json,
  }) async {
    // file_picker writes `bytes` to the saved location itself on every
    // platform this app targets, so no manual file write is needed here.
    final path = await FilePicker.platform.saveFile(
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: const ['json'],
      bytes: utf8.encode(json),
    );
    return path != null;
  }

  @override
  Future<String?> importJson() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    final files = result?.files ?? const [];
    final path = files.isEmpty ? null : files.first.path;
    if (path == null) {
      return null;
    }
    return File(path).readAsString();
  }
}
