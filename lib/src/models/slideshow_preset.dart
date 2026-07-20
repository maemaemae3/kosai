import 'dart:convert';

/// Kind of source a [PresetItem] refers to.
enum PresetItemType {
  /// A directory. Resolved to its image files at playback time.
  directory,

  /// A single image file.
  image,
}

/// A single source added to a [SlideshowPreset].
class PresetItem {
  PresetItem({required this.type, required this.path}) {
    if (path.trim().isEmpty) {
      throw ArgumentError.value(path, 'path', 'must not be empty');
    }
  }

  /// Restores from a map saved by [toMap].
  factory PresetItem.fromMap(Map<String, Object?> map) {
    final typeName = map['type'] as String?;
    final type = PresetItemType.values.asNameMap()[typeName];
    if (type == null) {
      throw FormatException('unknown PresetItemType: $typeName');
    }
    return PresetItem(type: type, path: map['path'] as String? ?? '');
  }

  /// Which kind of source this item is.
  final PresetItemType type;

  /// The directory or image file path.
  final String path;

  /// Converts to a map for persistence. Pairs with [PresetItem.fromMap].
  Map<String, Object?> toMap() => {'type': type.name, 'path': path};

  @override
  bool operator ==(Object other) =>
      other is PresetItem && other.type == type && other.path == path;

  @override
  int get hashCode => Object.hash(type, path);
}

/// A named, saved collection of directories and images to play as a
/// slideshow.
///
/// Directories are stored as-is and resolved to their contained images at
/// playback time, so later additions/removals of files are picked up
/// automatically. [id] must be non-empty and [name] must not be blank.
class SlideshowPreset {
  SlideshowPreset({
    required this.id,
    required this.name,
    List<PresetItem> items = const [],
  }) : items = List.unmodifiable(items) {
    if (id.isEmpty) {
      throw ArgumentError.value(id, 'id', 'must not be empty');
    }
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'must not be blank');
    }
  }

  /// Restores from a map saved by [toMap].
  ///
  /// Items that fail to parse are skipped; [id]/[name] are still validated
  /// and throw as usual when missing or invalid.
  factory SlideshowPreset.fromMap(Map<String, Object?> map) {
    final rawItems = map['items'] as List<Object?>? ?? const [];
    final items = <PresetItem>[];
    for (final raw in rawItems) {
      try {
        items.add(PresetItem.fromMap(raw as Map<String, Object?>));
      } on FormatException {
        // Skip a corrupted entry and keep the rest.
      } on TypeError {
        // Skip a corrupted entry and keep the rest.
      }
    }
    return SlideshowPreset(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      items: items,
    );
  }

  /// Unique, stable identifier.
  final String id;

  /// User-facing name.
  final String name;

  /// Directories and images, in the order they were added.
  final List<PresetItem> items;

  /// Returns a copy with only the given fields changed.
  SlideshowPreset copyWith({String? name, List<PresetItem>? items}) =>
      SlideshowPreset(
        id: id,
        name: name ?? this.name,
        items: items ?? this.items,
      );

  /// Returns a new preset with [newItems] appended, skipping ones already
  /// present.
  SlideshowPreset addItems(Iterable<PresetItem> newItems) {
    final merged = [...items];
    for (final item in newItems) {
      if (!merged.contains(item)) {
        merged.add(item);
      }
    }
    return copyWith(items: merged);
  }

  /// Returns a new preset with the items in [toRemove] removed.
  SlideshowPreset removeItems(Set<PresetItem> toRemove) => copyWith(
        items: items.where((item) => !toRemove.contains(item)).toList(),
      );

  /// Converts to a map for persistence. Pairs with [SlideshowPreset.fromMap].
  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'items': items.map((item) => item.toMap()).toList(),
      };

  @override
  bool operator ==(Object other) =>
      other is SlideshowPreset &&
      other.id == id &&
      other.name == name &&
      _itemListEquals(other.items, items);

  @override
  int get hashCode => Object.hash(id, name, Object.hashAll(items));
}

bool _itemListEquals(List<PresetItem> a, List<PresetItem> b) {
  if (a.length != b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}

/// Current export envelope format version.
const int _exportVersion = 1;

/// Encodes [presets] as an importable JSON string. Pairs with
/// [decodePresetExport].
String encodePresetExport(List<SlideshowPreset> presets) => jsonEncode({
      'kosai_presets': _exportVersion,
      'presets': presets.map((preset) => preset.toMap()).toList(),
    });

/// Decodes a JSON string produced by [encodePresetExport].
///
/// Throws [FormatException] when [json] is not valid JSON, is missing the
/// envelope, or its `presets` entries are not maps.
List<SlideshowPreset> decodePresetExport(String json) {
  final Object? decoded = jsonDecode(json);
  if (decoded is! Map<String, Object?> || decoded['kosai_presets'] == null) {
    throw const FormatException('missing kosai_presets envelope');
  }
  final rawPresets = decoded['presets'];
  if (rawPresets is! List<Object?>) {
    throw const FormatException('missing presets list');
  }
  return rawPresets
      .map((raw) => SlideshowPreset.fromMap(raw as Map<String, Object?>))
      .toList();
}
