import 'dart:convert';

import '../models/preset_view_mode.dart';
import '../models/slideshow_preset.dart';
import 'settings_repository.dart' show KeyValueStore;

/// Repository that saves and loads slideshow presets and the preset view
/// mode.
///
/// Presets are stored as a JSON array in a [KeyValueStore]. Loading falls
/// back to an empty list (or the default view mode) when data is missing or
/// corrupted; individually corrupted entries are skipped.
class PresetsRepository {
  PresetsRepository(this._store);

  static const String _presetsKey = 'slideshow_presets';

  static const String _viewModeKey = 'preset_view_mode';

  final KeyValueStore _store;

  /// Loads all saved presets, in save order. Empty when data is missing or
  /// corrupted.
  Future<List<SlideshowPreset>> loadAll() async {
    final json = await _store.getString(_presetsKey);
    if (json == null) {
      return [];
    }
    try {
      final list = jsonDecode(json) as List<Object?>;
      final presets = <SlideshowPreset>[];
      for (final raw in list) {
        try {
          presets.add(SlideshowPreset.fromMap(raw as Map<String, Object?>));
        } on ArgumentError {
          // Skip a corrupted entry and keep the rest.
        } on TypeError {
          // Skip a corrupted entry and keep the rest.
        }
      }
      return presets;
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  /// Replaces all saved presets with [presets].
  Future<void> saveAll(List<SlideshowPreset> presets) => _store.setString(
        _presetsKey,
        jsonEncode(presets.map((preset) => preset.toMap()).toList()),
      );

  /// Saves [preset], replacing an existing preset with the same id, or
  /// appending it when no such preset exists.
  Future<void> upsert(SlideshowPreset preset) async {
    final presets = await loadAll();
    final index = presets.indexWhere((p) => p.id == preset.id);
    if (index == -1) {
      presets.add(preset);
    } else {
      presets[index] = preset;
    }
    await saveAll(presets);
  }

  /// Removes the presets whose id is in [ids].
  Future<void> removeByIds(Set<String> ids) async {
    final presets = await loadAll();
    presets.removeWhere((preset) => ids.contains(preset.id));
    await saveAll(presets);
  }

  /// Removes [item] from the preset with [presetId]. Does nothing when no
  /// such preset exists.
  Future<void> removeItemFromPreset(String presetId, PresetItem item) async {
    final presets = await loadAll();
    final index = presets.indexWhere((preset) => preset.id == presetId);
    if (index == -1) {
      return;
    }
    presets[index] = presets[index].removeItems({item});
    await saveAll(presets);
  }

  /// Loads the preset view mode. Grid when data is missing or unrecognized.
  Future<PresetViewMode> loadViewMode() async {
    final name = await _store.getString(_viewModeKey);
    return PresetViewMode.values.asNameMap()[name ?? ''] ?? .grid;
  }

  Future<void> saveViewMode(PresetViewMode mode) =>
      _store.setString(_viewModeKey, mode.name);
}
