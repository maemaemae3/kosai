import 'package:kosai/src/services/directory_picker.dart';
import 'package:kosai/src/services/image_copy_service.dart';
import 'package:kosai/src/services/image_directory_service.dart';
import 'package:kosai/src/services/image_file_picker.dart';
import 'package:kosai/src/services/media_permission_service.dart';
import 'package:kosai/src/services/preset_transfer_service.dart';

/// Stub DirectoryPicker that always returns a fixed result.
class StubDirectoryPicker implements DirectoryPicker {
  StubDirectoryPicker(this.result);

  final String? result;

  @override
  Future<String?> pickDirectory() async => result;
}

/// Stub ImageFilePicker that always returns a fixed result.
class StubImageFilePicker implements ImageFilePicker {
  StubImageFilePicker(this.result);

  final List<String> result;

  @override
  Future<List<String>> pickImages() async => result;
}

/// Stub MediaPermissionService that always returns a fixed permission
/// result.
class StubMediaPermissionService implements MediaPermissionService {
  StubMediaPermissionService({this.granted = true});

  final bool granted;

  @override
  Future<bool> ensurePhotoAccess() async => granted;
}

/// Stub PresetTransferService that records the last export and returns a
/// fixed import result.
class StubPresetTransferService implements PresetTransferService {
  StubPresetTransferService({this.importResult, this.exportResult = true});

  /// Content to return from [importJson]. Null means "cancelled".
  final String? importResult;

  /// Value to return from [exportJson].
  final bool exportResult;

  String? lastExportFileName;
  String? lastExportJson;

  @override
  Future<bool> exportJson({
    required String fileName,
    required String json,
  }) async {
    lastExportFileName = fileName;
    lastExportJson = json;
    return exportResult;
  }

  @override
  Future<String?> importJson() async => importResult;
}

/// Spy ImageCopyService that records the last copy request and returns a
/// fixed number of copied files.
class SpyImageCopyService implements ImageCopyService {
  SpyImageCopyService({this.copiedCount});

  /// Value to return from [copyInto]; defaults to the source count.
  final int? copiedCount;

  int callCount = 0;
  List<String>? lastSourcePaths;
  String? lastDirectoryPath;

  @override
  Future<int> copyInto({
    required List<String> sourcePaths,
    required String directoryPath,
  }) async {
    callCount++;
    lastSourcePaths = sourcePaths;
    lastDirectoryPath = directoryPath;
    return copiedCount ?? sourcePaths.length;
  }
}

/// Fake ImageDirectoryService that returns a fixed list per directory.
class FakeImageDirectoryService implements ImageDirectoryService {
  FakeImageDirectoryService(this.imagesByPath);

  final Map<String, List<String>> imagesByPath;

  @override
  Future<List<String>> listImages(String directoryPath) async =>
      imagesByPath[directoryPath] ?? const [];
}
