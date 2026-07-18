import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/slideshow_settings.dart';

/// External boundary for string key-value storage.
///
/// [SharedPreferencesStore] in production; an in-memory fake in tests.
abstract interface class KeyValueStore {
  Future<String?> getString(String key);

  Future<void> setString(String key, String value);
}

/// [KeyValueStore] implementation backed by shared_preferences.
class SharedPreferencesStore implements KeyValueStore {
  SharedPreferencesStore([SharedPreferencesAsync? preferences])
      : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> getString(String key) => _preferences.getString(key);

  @override
  Future<void> setString(String key, String value) =>
      _preferences.setString(key, value);
}

/// Repository that saves and loads the slideshow settings.
///
/// Settings are stored as a JSON string in a [KeyValueStore].
/// Loading falls back to the defaults when data is missing or corrupted.
class SettingsRepository {
  SettingsRepository(this._store);

  static const String _key = 'slideshow_settings';

  final KeyValueStore _store;

  Future<SlideshowSettings> load() async {
    final json = await _store.getString(_key);
    if (json == null) {
      return SlideshowSettings();
    }
    try {
      final map = jsonDecode(json) as Map<String, Object?>;
      return SlideshowSettings.fromMap(map);
    } on FormatException {
      return SlideshowSettings();
    } on TypeError {
      return SlideshowSettings();
    }
  }

  Future<void> save(SlideshowSettings settings) =>
      _store.setString(_key, jsonEncode(settings.toMap()));
}
