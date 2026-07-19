// Tests for the theme mode controller
//
// Under test: ThemeController
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/controllers/theme_controller.dart';
import 'package:kosai/src/models/app_theme_mode.dart';
import 'package:kosai/src/services/settings_repository.dart';

import '../../helpers/in_memory_key_value_store.dart';

void main() {
  group('ThemeController', () {
    test('初期値はシステム', () {
      final sut = ThemeController(SettingsRepository(InMemoryKeyValueStore()));

      expect(sut.mode, AppThemeMode.system);
    });

    test('loadで保存済みのモードが反映される', () async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await repository.saveThemeMode(AppThemeMode.dark);
      final sut = ThemeController(repository);

      await sut.load();

      expect(sut.mode, AppThemeMode.dark);
    });

    test('loadで保存済みのモードに変わるとリスナーへ通知される', () async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await repository.saveThemeMode(AppThemeMode.dark);
      final sut = ThemeController(repository);
      var notified = false;
      sut.addListener(() => notified = true);

      await sut.load();

      expect(notified, isTrue);
    });

    test('setModeでモードが変わる', () async {
      final sut = ThemeController(SettingsRepository(InMemoryKeyValueStore()));

      await sut.setMode(AppThemeMode.light);

      expect(sut.mode, AppThemeMode.light);
    });

    test('setModeで保存される', () async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      final sut = ThemeController(repository);

      await sut.setMode(AppThemeMode.dark);

      expect(await repository.loadThemeMode(), AppThemeMode.dark);
    });

    test('setModeでリスナーへ通知される', () async {
      final sut = ThemeController(SettingsRepository(InMemoryKeyValueStore()));
      var notified = false;
      sut.addListener(() => notified = true);

      await sut.setMode(AppThemeMode.dark);

      expect(notified, isTrue);
    });
  });
}
