import 'package:flutter/foundation.dart';

import '../models/app_theme_mode.dart';
import '../services/settings_repository.dart';

/// Holds the app-wide theme mode state and persists changes.
class ThemeController extends ChangeNotifier {
  ThemeController(this._repository);

  final SettingsRepository _repository;

  AppThemeMode _mode = AppThemeMode.system;

  /// The current theme mode.
  AppThemeMode get mode => _mode;

  /// Loads and applies the saved theme mode.
  Future<void> load() async {
    final saved = await _repository.loadThemeMode();
    if (saved == _mode) {
      return;
    }
    _mode = saved;
    notifyListeners();
  }

  /// Changes the theme mode and saves it.
  Future<void> setMode(AppThemeMode mode) async {
    if (mode == _mode) {
      return;
    }
    _mode = mode;
    notifyListeners();
    await _repository.saveThemeMode(mode);
  }
}
