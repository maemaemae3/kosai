import 'package:flutter/material.dart';

import 'src/controllers/home_controller.dart';
import 'src/controllers/theme_controller.dart';
import 'src/models/app_theme_mode.dart';
import 'src/screens/home_screen.dart';
import 'src/services/directory_picker.dart';
import 'src/services/image_directory_service.dart';
import 'src/services/media_permission_service.dart';
import 'src/services/settings_repository.dart';

void main() {
  runApp(KosaiApp());
}

/// An app that plays a slideshow of the images in a directory.
class KosaiApp extends StatefulWidget {
  KosaiApp({super.key, SettingsRepository? settingsRepository})
      : settingsRepository =
            settingsRepository ?? SettingsRepository(SharedPreferencesStore());

  final SettingsRepository settingsRepository;

  @override
  State<KosaiApp> createState() => _KosaiAppState();
}

class _KosaiAppState extends State<KosaiApp> {
  final HomeController _homeController = HomeController(
    directoryPicker: const FilePickerDirectoryPicker(),
    permissionService: const PermissionHandlerMediaPermissionService(),
    imageDirectoryService: ImageDirectoryService(),
  );

  late final ThemeController _themeController =
      ThemeController(widget.settingsRepository);

  @override
  void initState() {
    super.initState();
    _themeController.load();
  }

  @override
  void dispose() {
    _themeController.dispose();
    _homeController.dispose();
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
          controller: _homeController,
          settingsRepository: widget.settingsRepository,
          themeController: _themeController,
        ),
      ),
    );
  }
}
