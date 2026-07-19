import 'package:flutter/foundation.dart';

import '../services/directory_picker.dart';
import '../services/image_directory_service.dart';
import '../services/media_permission_service.dart';

/// State and logic for the home screen (directory and image selection).
class HomeController extends ChangeNotifier {
  HomeController({
    required this._directoryPicker,
    required this._permissionService,
    required this._imageDirectoryService,
  });

  final DirectoryPicker _directoryPicker;
  final MediaPermissionService _permissionService;
  final ImageDirectoryService _imageDirectoryService;

  String? _directoryPath;
  List<String> _images = const [];
  final Set<String> _selectedImages = {};
  bool _permissionDenied = false;

  /// The selected directory, or null if none is selected.
  String? get directoryPath => _directoryPath;

  /// Image paths in the directory, in ascending file name order.
  List<String> get images => List.unmodifiable(_images);

  /// Image paths selected for the slideshow.
  Set<String> get selectedImages => Set.unmodifiable(_selectedImages);

  /// Whether the most recent permission request was denied.
  bool get permissionDenied => _permissionDenied;

  /// The slideshow can start when at least one image is selected.
  bool get canStartSlideshow => _selectedImages.isNotEmpty;

  /// Returns the selected images in the order they appear in the list.
  List<String> get selectedInOrder =>
      _images.where(_selectedImages.contains).toList();

  /// Checks permissions, opens the directory picker dialog, and loads the image list.
  ///
  /// All images are selected immediately after loading.
  /// The current state is kept when the dialog is cancelled.
  Future<void> pickDirectory() async {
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
    _directoryPath = path;
    _images = await _imageDirectoryService.listImages(path);
    _selectedImages
      ..clear()
      ..addAll(_images);
    notifyListeners();
  }

  /// Reloads the directory's image list and deselects images that no longer
  /// exist. Existing selections are kept. Does nothing when no directory is
  /// Does nothing.
  Future<void> refreshImages() async {
    final path = _directoryPath;
    if (path == null) {
      return;
    }
    _images = await _imageDirectoryService.listImages(path);
    _selectedImages.removeWhere((image) => !_images.contains(image));
    notifyListeners();
  }

  /// Toggles the selection state of a single image.
  void toggleSelection(String path) {
    if (!_selectedImages.remove(path)) {
      _selectedImages.add(path);
    }
    notifyListeners();
  }

  /// Selects all images.
  void selectAll() {
    _selectedImages
      ..clear()
      ..addAll(_images);
    notifyListeners();
  }

  /// Clears all selections.
  void clearSelection() {
    _selectedImages.clear();
    notifyListeners();
  }
}
