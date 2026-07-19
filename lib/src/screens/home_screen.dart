import 'dart:io';

import 'package:flutter/material.dart';

import '../controllers/home_controller.dart';
import '../controllers/theme_controller.dart';
import '../services/screen_awake_service.dart';
import '../services/settings_repository.dart';
import 'settings_screen.dart';
import 'slideshow_screen.dart';

/// Screen for choosing a directory and selecting the images to include in the slideshow.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    required this.settingsRepository,
    required this.themeController,
    this.screenAwakeService = const WakelockScreenAwakeService(),
  });

  static const Key pickDirectoryButtonKey = Key('home_pick_directory_button');
  static const Key startButtonKey = Key('home_start_button');
  static const Key settingsButtonKey = Key('home_settings_button');

  final HomeController controller;
  final SettingsRepository settingsRepository;
  final ThemeController themeController;
  final ScreenAwakeService screenAwakeService;

  void _openSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          repository: settingsRepository,
          themeController: themeController,
        ),
      ),
    );
  }

  Future<void> _startSlideshow(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SlideshowScreen(
          imagePaths: controller.selectedInOrder,
          settingsRepository: settingsRepository,
          themeController: themeController,
          screenAwakeService: screenAwakeService,
        ),
      ),
    );
    // Keep the list fresh even when images were deleted during the slideshow
    await controller.refreshImages();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('kosai'),
          actions: [
            IconButton(
              key: settingsButtonKey,
              icon: const Icon(Icons.settings),
              tooltip: '設定',
              onPressed: () => _openSettings(context),
            ),
          ],
        ),
        body: controller.directoryPath == null
            ? _buildEmptyState()
            : _buildImageList(),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              key: startButtonKey,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Start slideshow'),
              onPressed: controller.canStartSlideshow
                  ? () => _startSlideshow(context)
                  : null,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: .center,
        children: [
          const Icon(Icons.photo_library_outlined, size: 64),
          const SizedBox(height: 16),
          const Text('スライドショーにする画像のディレクトリを選択してください'),
          if (controller.permissionDenied)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('画像へのアクセス権限が許可されていません'),
            ),
          const SizedBox(height: 16),
          _buildPickButton(),
        ],
      ),
    );
  }

  Widget _buildPickButton() {
    return FilledButton.tonalIcon(
      key: pickDirectoryButtonKey,
      icon: const Icon(Icons.folder_open),
      label: const Text('ディレクトリを選択'),
      onPressed: controller.pickDirectory,
    );
  }

  Widget _buildImageList() {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        ListTile(
          leading: const Icon(Icons.folder),
          title: Text(
            controller.directoryPath!,
            maxLines: 1,
            overflow: .ellipsis,
          ),
          trailing: TextButton(
            key: pickDirectoryButtonKey,
            onPressed: controller.pickDirectory,
            child: const Text('変更'),
          ),
        ),
        if (controller.images.isEmpty)
          const Expanded(child: Center(child: Text('画像が見つかりません')))
        else ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                  '${controller.selectedImages.length}/'
                  '${controller.images.length} 枚選択',
                ),
                const Spacer(),
                TextButton(
                  onPressed: controller.selectAll,
                  child: const Text('全選択'),
                ),
                TextButton(
                  onPressed: controller.clearSelection,
                  child: const Text('全解除'),
                ),
              ],
            ),
          ),
          Expanded(child: _buildImageGrid()),
        ],
      ],
    );
  }

  Widget _buildImageGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(4),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
      ),
      itemCount: controller.images.length,
      itemBuilder: (context, index) {
        final path = controller.images[index];
        final selected = controller.selectedImages.contains(path);
        return GestureDetector(
          onTap: () => controller.toggleSelection(path),
          child: Stack(
            fit: .expand,
            children: [
              Opacity(
                opacity: selected ? 1 : 0.4,
                child: Image.file(
                  File(path),
                  fit: .cover,
                  cacheWidth: 256,
                  errorBuilder: (_, _, _) =>
                      const ColoredBox(
                    color: Colors.black12,
                    child: Icon(Icons.broken_image, color: Colors.grey),
                  ),
                ),
              ),
              if (selected)
                const Align(
                  alignment: .topRight,
                  child: Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.check_circle, color: Colors.lightGreen),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
