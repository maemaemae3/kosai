import 'package:flutter/material.dart';

import 'src/controllers/preset_list_controller.dart';
import 'src/controllers/theme_controller.dart';
import 'src/models/app_theme_mode.dart';
import 'src/screens/home_screen.dart';
import 'src/services/preset_transfer_service.dart';
import 'src/services/presets_repository.dart';
import 'src/services/settings_repository.dart';

void main() {
  runApp(KosaiApp());
}

/// An app that plays a slideshow of the images in a directory.
class KosaiApp extends StatefulWidget {
  KosaiApp({
    super.key,
    SettingsRepository? settingsRepository,
    PresetsRepository? presetsRepository,
  })  : settingsRepository =
            settingsRepository ?? SettingsRepository(SharedPreferencesStore()),
        presetsRepository =
            presetsRepository ?? PresetsRepository(SharedPreferencesStore());

  final SettingsRepository settingsRepository;
  final PresetsRepository presetsRepository;

  @override
  State<KosaiApp> createState() => _KosaiAppState();
}

class _KosaiAppState extends State<KosaiApp> {
  late final PresetListController _presetListController = PresetListController(
    repository: widget.presetsRepository,
    transferService: const FilePickerPresetTransferService(),
  );

  late final ThemeController _themeController =
      ThemeController(widget.settingsRepository);

  @override
  void initState() {
    super.initState();
    _themeController.load();
    _presetListController.load();
  }

  @override
  void dispose() {
    _themeController.dispose();
    _presetListController.dispose();
    super.dispose();
  }

  ThemeMode _toThemeMode(AppThemeMode mode) => switch (mode) {
        AppThemeMode.system => .system,
        AppThemeMode.light => .light,
        AppThemeMode.dark => .dark,
      };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _themeController,
      builder: (context, _) => MaterialApp(
        title: 'kosai',
        theme: ThemeData(
          colorScheme: .fromSeed(seedColor: Colors.deepPurple),
        ),
        darkTheme: ThemeData(
          colorScheme: .fromSeed(
            seedColor: Colors.deepPurple,
            brightness: .dark,
          ),
        ),
        themeMode: _toThemeMode(_themeController.mode),
        home: HomeScreen(
          controller: _presetListController,
          settingsRepository: widget.settingsRepository,
          presetsRepository: widget.presetsRepository,
          themeController: _themeController,
        ),
      ),
    );
  }
}
