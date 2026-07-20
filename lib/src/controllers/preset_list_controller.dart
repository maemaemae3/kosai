import 'package:flutter/foundation.dart';

import '../models/preset_view_mode.dart';
import '../models/slideshow_preset.dart';
import '../services/preset_transfer_service.dart';
import '../services/presets_repository.dart';

/// Result of [PresetListController.importPresets].
enum PresetImportResult {
  /// The file was read and its presets were added.
  imported,

  /// The user cancelled the file picker.
  cancelled,

  /// The file's content was not a valid preset export.
  invalid,
}

/// State and logic for the home screen (preset list management).
class PresetListController extends ChangeNotifier {
  PresetListController({
    required this._repository,
    required this._transferService,
    String Function()? idGenerator,
  }) : _idGenerator = idGenerator ?? _defaultIdGenerator;

  final PresetsRepository _repository;
  final PresetTransferService _transferService;
  final String Function() _idGenerator;

  List<SlideshowPreset> _presets = [];
  PresetViewMode _viewMode = PresetViewMode.grid;
  final Set<String> _selectedIds = {};

  /// Saved presets, in save order.
  List<SlideshowPreset> get presets => List.unmodifiable(_presets);

  /// How presets are laid out.
  PresetViewMode get viewMode => _viewMode;

  /// Whether one or more presets are selected for deletion.
  bool get selectionMode => _selectedIds.isNotEmpty;

  /// Ids of the currently selected presets.
  Set<String> get selectedIds => Set.unmodifiable(_selectedIds);

  /// Loads the saved presets and view mode.
  Future<void> load() async {
    _presets = await _repository.loadAll();
    _viewMode = await _repository.loadViewMode();
    notifyListeners();
  }

  /// Creates a new, empty preset named [name] and saves it.
  Future<SlideshowPreset> createPreset(String name) async {
    final preset = SlideshowPreset(id: _idGenerator(), name: name);
    _presets = [..._presets, preset];
    await _repository.upsert(preset);
    notifyListeners();
    return preset;
  }

  /// Renames the preset with [id] to [newName] and saves it. Does nothing
  /// when no preset with [id] exists.
  Future<void> renamePreset(String id, String newName) async {
    final index = _presets.indexWhere((preset) => preset.id == id);
    if (index == -1) {
      return;
    }
    final renamed = _presets[index].copyWith(name: newName);
    _presets = [..._presets];
    _presets[index] = renamed;
    await _repository.upsert(renamed);
    notifyListeners();
  }

  /// Deletes the selected presets and clears the selection.
  Future<void> deleteSelected() async {
    final ids = Set<String>.of(_selectedIds);
    _presets = _presets.where((preset) => !ids.contains(preset.id)).toList();
    _selectedIds.clear();
    await _repository.removeByIds(ids);
    notifyListeners();
  }

  /// Flips between grid and list layout and saves the choice.
  Future<void> toggleViewMode() async {
    _viewMode =
        _viewMode == PresetViewMode.grid ? PresetViewMode.list : PresetViewMode.grid;
    await _repository.saveViewMode(_viewMode);
    notifyListeners();
  }

  /// Enters selection mode (if not already) and selects [id].
  void startSelection(String id) {
    _selectedIds.add(id);
    notifyListeners();
  }

  /// Toggles whether [id] is selected. Leaves selection mode when the last
  /// selection is removed.
  void toggleSelected(String id) {
    if (!_selectedIds.remove(id)) {
      _selectedIds.add(id);
    }
    notifyListeners();
  }

  /// Clears the current selection, leaving selection mode.
  void clearSelection() {
    _selectedIds.clear();
    notifyListeners();
  }

  /// Imports presets from a user-picked JSON file, assigning each a new id
  /// so it never collides with an existing preset.
  Future<PresetImportResult> importPresets() async {
    final json = await _transferService.importJson();
    if (json == null) {
      return PresetImportResult.cancelled;
    }
    final List<SlideshowPreset> imported;
    try {
      imported = decodePresetExport(json);
    } on FormatException {
      return PresetImportResult.invalid;
    } on TypeError {
      return PresetImportResult.invalid;
    }
    final withNewIds = [
      for (final preset in imported)
        SlideshowPreset(
          id: _idGenerator(),
          name: preset.name,
          items: preset.items,
        ),
    ];
    _presets = [..._presets, ...withNewIds];
    await _repository.saveAll(_presets);
    notifyListeners();
    return PresetImportResult.imported;
  }

  static String _defaultIdGenerator() =>
      DateTime.now().microsecondsSinceEpoch.toString();
}
