import 'package:flutter/material.dart';

import 'src/controllers/home_controller.dart';
import 'src/screens/home_screen.dart';
import 'src/services/directory_picker.dart';
import 'src/services/image_directory_service.dart';
import 'src/services/media_permission_service.dart';
import 'src/services/settings_repository.dart';

void main() {
  runApp(KosaiApp());
}

/// An app that plays a slideshow of the images in a directory.
class KosaiApp extends StatelessWidget {
  KosaiApp({super.key});

  final HomeController _homeController = HomeController(
    directoryPicker: const FilePickerDirectoryPicker(),
    permissionService: const PermissionHandlerMediaPermissionService(),
    imageDirectoryService: ImageDirectoryService(),
  );

  final SettingsRepository _settingsRepository =
      SettingsRepository(SharedPreferencesStore());

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'kosai',
      theme: ThemeData(
        colorScheme: .fromSeed(seedColor: Colors.deepPurple),
      ),
      home: HomeScreen(
        controller: _homeController,
        settingsRepository: _settingsRepository,
      ),
    );
  }
}
