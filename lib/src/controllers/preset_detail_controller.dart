import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/slideshow_preset.dart';
import '../services/directory_picker.dart';
import '../services/image_copy_service.dart';
import '../services/image_directory_service.dart';
import '../services/image_file_picker.dart';
import '../services/media_permission_service.dart';
import '../services/preset_image_resolver.dart';
import '../services/preset_transfer_service.dart';
import '../services/presets_repository.dart';

/// State and logic for the preset detail screen (item management).
class PresetDetailController extends ChangeNotifier {
  PresetDetailController({
    required this._preset,
    required this._repository,
    required this._directoryPicker,
    required this._imageDirectoryService,
    required this._imageFilePicker,
    required this._permissionService,
    required this._resolver,
    required this._transferService,
    required this._copyService,
  });

  final PresetsRepository _repository;
  final DirectoryPicker _directoryPicker;
  final ImageDirectoryService _imageDirectoryService;
  final ImageFilePicker _imageFilePicker;
  final MediaPermissionService _permissionService;
  final PresetImageResolver _resolver;
  final PresetTransferService _transferService;
  final ImageCopyService _copyService;

  SlideshowPreset _preset;
  bool _permissionDenied = false;
  final Set<PresetItem> _selectedItems = {};

  /// The preset being edited.
  SlideshowPreset get preset => _preset;

  /// Whether the most recent permission request was denied.
  bool get permissionDenied => _permissionDenied;

  /// Whether one or more items are selected for removal.
  bool get selectionMode => _selectedItems.isNotEmpty;

  /// Currently selected items.
  Set<PresetItem> get selectedItems => Set.unmodifiable(_selectedItems);

  /// Checks permissions, opens the directory picker dialog, and adds every
  /// image directly inside the selected directory as an individual item.
  /// The current state is kept when the dialog is cancelled.
  Future<void> addDirectory() async {
    if (!await _permissionService.ensurePhotoAccess()) {
      _permissionDenied = true;
      notifyListeners();
      return;
    }
    _permissionDenied = false;
    final path = await _directoryPicker.pickDirectory();
    if (path == null) {
      notifyListeners();
      return;
    }
    final imagePaths = await _imageDirectoryService.listImages(path);
    if (imagePaths.isEmpty) {
      notifyListeners();
      return;
    }
    await _addItems([
      for (final imagePath in imagePaths)
        PresetItem(type: PresetItemType.image, path: imagePath),
    ]);
  }

  /// Checks permissions, opens the multi-image picker dialog, and adds the
  /// selected images as new items.
  Future<void> addImages() async {
    if (!await _permissionService.ensurePhotoAccess()) {
      _permissionDenied = true;
      notifyListeners();
      return;
    }
    _permissionDenied = false;
    final paths = await _imageFilePicker.pickImages();
    if (paths.isEmpty) {
      notifyListeners();
      return;
    }
    await _addItems([
      for (final path in paths) PresetItem(type: PresetItemType.image, path: path),
    ]);
  }

  /// Removes the selected items from the preset and clears the selection.
  Future<void> removeSelected() async {
    _preset = _preset.removeItems(_selectedItems);
    _selectedItems.clear();
    await _repository.upsert(_preset);
    notifyListeners();
  }

  /// Reloads the preset from the repository, picking up changes made
  /// elsewhere (e.g. removing an image from the preset while playing its
  /// slideshow). Does nothing when the preset no longer exists.
  Future<void> reload() async {
    final presets = await _repository.loadAll();
    final index = presets.indexWhere((p) => p.id == _preset.id);
    if (index == -1) {
      return;
    }
    _preset = presets[index];
    notifyListeners();
  }

  /// Renames the preset and saves it.
  Future<void> rename(String newName) async {
    _preset = _preset.copyWith(name: newName);
    await _repository.upsert(_preset);
    notifyListeners();
  }

  /// Resolves the preset's items into a playable list of image paths.
  Future<List<String>> resolveImages() => _resolver.resolve(_preset);

  /// Checks permissions, opens the directory picker, and copies the preset's
  /// resolved images into the chosen folder. When [newFolderName] is non-blank,
  /// a subfolder of that name is created under the chosen folder and the images
  /// are copied there.
  ///
  /// Returns the number of images copied, 0 when the preset resolves to no
  /// images, or null when permission is denied or the picker is cancelled.
  Future<int?> copyImages({String? newFolderName}) async {
    if (!await _permissionService.ensurePhotoAccess()) {
      _permissionDenied = true;
      notifyListeners();
      return null;
    }
    _permissionDenied = false;
    final destination = await _directoryPicker.pickDirectory();
    if (destination == null) {
      notifyListeners();
      return null;
    }
    final images = await _resolver.resolve(_preset);
    if (images.isEmpty) {
      return 0;
    }
    final folder = _sanitizedFolderName(newFolderName);
    final directoryPath = folder == null
        ? destination
        : '$destination${Platform.pathSeparator}$folder';
    return _copyService.copyInto(
      sourcePaths: images,
      directoryPath: directoryPath,
    );
  }

  /// Exports this preset as a JSON file named after it.
  /// Returns false when the user cancels the save dialog.
  Future<bool> exportPreset() => _transferService.exportJson(
        fileName: '${_sanitizedFileName(_preset.name)}.json',
        json: encodePresetExport([_preset]),
      );

  /// Enters selection mode (if not already) and selects [item].
  void startSelection(PresetItem item) {
    _selectedItems.add(item);
    notifyListeners();
  }

  /// Toggles whether [item] is selected. Leaves selection mode when the
  /// last selection is removed.
  void toggleSelected(PresetItem item) {
    if (!_selectedItems.remove(item)) {
      _selectedItems.add(item);
    }
    notifyListeners();
  }

  /// Clears the current selection, leaving selection mode.
  void clearSelection() {
    _selectedItems.clear();
    notifyListeners();
  }

  Future<void> _addItems(Iterable<PresetItem> items) async {
    _preset = _preset.addItems(items);
    await _repository.upsert(_preset);
    notifyListeners();
  }

  static final RegExp _forbiddenFileNameChars = RegExp(r'[\\/:*?"<>|]');

  static String _sanitizedFileName(String name) {
    final sanitized = name.replaceAll(_forbiddenFileNameChars, '').trim();
    return sanitized.isEmpty ? 'preset' : sanitized;
  }

  /// Sanitizes a user-entered folder name, or returns null when it is blank
  /// (meaning "copy directly into the chosen folder").
  static String? _sanitizedFolderName(String? name) {
    if (name == null) {
      return null;
    }
    final sanitized = name.replaceAll(_forbiddenFileNameChars, '').trim();
    return sanitized.isEmpty ? null : sanitized;
  }
}
