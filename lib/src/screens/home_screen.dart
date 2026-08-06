import 'package:flutter/material.dart';

import '../controllers/preset_list_controller.dart';
import '../controllers/theme_controller.dart';
import '../models/preset_view_mode.dart';
import '../models/slideshow_preset.dart';
import '../services/directory_picker.dart';
import '../services/image_directory_service.dart';
import '../services/image_file_picker.dart';
import '../services/media_permission_service.dart';
import '../services/preset_image_resolver.dart';
import '../services/preset_transfer_service.dart';
import '../services/presets_repository.dart';
import '../services/screen_awake_service.dart';
import '../services/settings_repository.dart';
import 'preset_detail_screen.dart';
import 'settings_screen.dart';
import 'slideshow_screen.dart';

/// Home screen: manages the saved slideshow presets.
class HomeScreen extends StatelessWidget {
  HomeScreen({
    super.key,
    required this.controller,
    required this.settingsRepository,
    required this.presetsRepository,
    required this.themeController,
    this.directoryPicker = const FilePickerDirectoryPicker(),
    ImageDirectoryService? imageDirectoryService,
    this.imageFilePicker = const FilePickerImageFilePicker(),
    this.permissionService = const PermissionHandlerMediaPermissionService(),
    PresetImageResolver? resolver,
    this.transferService = const FilePickerPresetTransferService(),
    this.screenAwakeService = const WakelockScreenAwakeService(),
  })  : imageDirectoryService = imageDirectoryService ?? ImageDirectoryService(),
        resolver = resolver ??
            PresetImageResolver(imageDirectoryService ?? ImageDirectoryService());

  static const Key newPresetFabKey = Key('home_new_preset_fab');
  static const Key createNameFieldKey = Key('home_create_name_field');
  static const Key createNameApplyKey = Key('home_create_name_apply');
  static const Key viewModeButtonKey = Key('home_view_mode_button');
  static const Key settingsButtonKey = Key('home_settings_button');
  static const Key importMenuButtonKey = Key('home_import_menu_button');
  static const Key importMenuItemKey = Key('home_import_menu_item');
  static const Key deleteSelectedButtonKey =
      Key('home_delete_selected_button');
  static const Key deleteSelectedConfirmKey =
      Key('home_delete_selected_confirm');

  /// Key for the card/tile of a single preset, so tests can find it.
  static Key presetCardKey(String id) => Key('preset_card_$id');

  /// Key for a preset's play button, so tests can find it.
  static Key presetPlayButtonKey(String id) => Key('preset_play_$id');

  final PresetListController controller;
  final SettingsRepository settingsRepository;
  final PresetsRepository presetsRepository;
  final ThemeController themeController;
  final DirectoryPicker directoryPicker;
  final ImageDirectoryService imageDirectoryService;
  final ImageFilePicker imageFilePicker;
  final MediaPermissionService permissionService;
  final PresetImageResolver resolver;
  final PresetTransferService transferService;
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

  Future<void> _openDetail(BuildContext context, SlideshowPreset preset) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PresetDetailScreen(
          preset: preset,
          presetsRepository: presetsRepository,
          settingsRepository: settingsRepository,
          themeController: themeController,
          directoryPicker: directoryPicker,
          imageDirectoryService: imageDirectoryService,
          imageFilePicker: imageFilePicker,
          permissionService: permissionService,
          resolver: resolver,
          transferService: transferService,
          screenAwakeService: screenAwakeService,
        ),
      ),
    );
    // Keep the list fresh even when the preset was renamed or its items were
    // changed on the detail screen.
    await controller.load();
  }

  Future<void> _createPreset(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => const _NameInputDialog(),
    );
    if (name == null) {
      return;
    }
    final preset = await controller.createPreset(name);
    if (!context.mounted) {
      return;
    }
    await _openDetail(context, preset);
  }

  Future<void> _playPreset(BuildContext context, SlideshowPreset preset) async {
    final images = await resolver.resolve(preset);
    if (!context.mounted) {
      return;
    }
    if (images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('再生できる画像がありません')),
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SlideshowScreen(
          imagePaths: images,
          settingsRepository: settingsRepository,
          themeController: themeController,
          screenAwakeService: screenAwakeService,
          presetId: preset.id,
          presetsRepository: presetsRepository,
        ),
      ),
    );
    // Keep item counts fresh even when images were deleted during playback.
    await controller.load();
  }

  Future<void> _confirmDeleteSelected(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('選択したプリセットを削除'),
        content: const Text('この操作は取り消せません。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            key: deleteSelectedConfirmKey,
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('削除'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.deleteSelected();
    }
  }

  Future<void> _importPresets(BuildContext context) async {
    final result = await controller.importPresets();
    if (!context.mounted) {
      return;
    }
    final message = switch (result) {
      PresetImportResult.imported => 'プリセットをインポートしました',
      PresetImportResult.cancelled => null,
      PresetImportResult.invalid => 'ファイルを読み込めませんでした',
    };
    if (message == null) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Scaffold(
        appBar: controller.selectionMode
            ? AppBar(
                leading: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: controller.clearSelection,
                ),
                title: Text('${controller.selectedIds.length}件選択'),
                actions: [
                  IconButton(
                    key: deleteSelectedButtonKey,
                    icon: const Icon(Icons.delete),
                    tooltip: '削除',
                    onPressed: () => _confirmDeleteSelected(context),
                  ),
                ],
              )
            : AppBar(
                title: const Text('kosai'),
                actions: [
                  IconButton(
                    key: viewModeButtonKey,
                    icon: Icon(
                      controller.viewMode == PresetViewMode.grid
                          ? Icons.view_list
                          : Icons.grid_view,
                    ),
                    tooltip: '表示切替',
                    onPressed: controller.toggleViewMode,
                  ),
                  IconButton(
                    key: settingsButtonKey,
                    icon: const Icon(Icons.settings),
                    tooltip: '設定',
                    onPressed: () => _openSettings(context),
                  ),
                  PopupMenuButton<void>(
                    key: importMenuButtonKey,
                    itemBuilder: (context) => [
                      PopupMenuItem<void>(
                        key: importMenuItemKey,
                        onTap: () => _importPresets(context),
                        child: const Text('インポート'),
                      ),
                    ],
                  ),
                ],
              ),
        body: controller.presets.isEmpty
            ? _buildEmptyState()
            : _buildPresetList(context),
        floatingActionButton: FloatingActionButton(
          key: newPresetFabKey,
          onPressed: () => _createPreset(context),
          child: const Icon(Icons.add),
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
          const Text('プリセットがありません'),
          const SizedBox(height: 8),
          const Text('右下の + からディレクトリや画像を追加できます'),
        ],
      ),
    );
  }

  Widget _buildPresetList(BuildContext context) {
    return controller.viewMode == PresetViewMode.grid
        ? _buildPresetGrid(context)
        : _buildPresetListView(context);
  }

  /// Play button for a preset, shared by both view modes.
  ///
  /// The arrow's color is set explicitly: in the list view the button sits in
  /// a [ListTile] trailing slot, whose [IconTheme] would otherwise repaint it
  /// in the tile's icon color and leave it dark on the filled background.
  Widget _buildPlayButton(BuildContext context, SlideshowPreset preset) {
    return IconButton.filled(
      key: presetPlayButtonKey(preset.id),
      icon: Icon(
        Icons.play_arrow,
        color: Theme.of(context).colorScheme.onPrimary,
      ),
      tooltip: '再生',
      onPressed: () => _playPreset(context, preset),
    );
  }

  Widget _buildPresetGrid(BuildContext context) {
    final presets = controller.presets;
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.2,
      ),
      itemCount: presets.length,
      itemBuilder: (context, index) => _buildPresetCard(context, presets[index]),
    );
  }

  Widget _buildPresetCard(BuildContext context, SlideshowPreset preset) {
    final selected = controller.selectedIds.contains(preset.id);
    return Card(
      key: presetCardKey(preset.id),
      color: selected ? Theme.of(context).colorScheme.secondaryContainer : null,
      child: InkWell(
        onTap: controller.selectionMode
            ? () => controller.toggleSelected(preset.id)
            : () => _openDetail(context, preset),
        onLongPress: () => controller.startSelection(preset.id),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: .start,
                mainAxisAlignment: .center,
                children: [
                  Text(
                    preset.name,
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${preset.items.length}件',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Positioned(
              right: 4,
              bottom: 4,
              child: _buildPlayButton(context, preset),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPresetListView(BuildContext context) {
    final presets = controller.presets;
    return ListView.builder(
      itemCount: presets.length,
      itemBuilder: (context, index) {
        final preset = presets[index];
        final selected = controller.selectedIds.contains(preset.id);
        return ListTile(
          key: presetCardKey(preset.id),
          selected: selected,
          title: Text(preset.name, maxLines: 1, overflow: .ellipsis),
          subtitle: Text('${preset.items.length}件'),
          trailing: _buildPlayButton(context, preset),
          onTap: controller.selectionMode
              ? () => controller.toggleSelected(preset.id)
              : () => _openDetail(context, preset),
          onLongPress: () => controller.startSelection(preset.id),
        );
      },
    );
  }
}

class _NameInputDialog extends StatefulWidget {
  const _NameInputDialog();

  @override
  State<_NameInputDialog> createState() => _NameInputDialogState();
}

class _NameInputDialogState extends State<_NameInputDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isValid = _controller.text.trim().isNotEmpty;
    return AlertDialog(
      title: const Text('プリセットを作成'),
      content: TextField(
        key: HomeScreen.createNameFieldKey,
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(labelText: '名前'),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('キャンセル'),
        ),
        FilledButton(
          key: HomeScreen.createNameApplyKey,
          onPressed: isValid
              ? () => Navigator.of(context).pop(_controller.text.trim())
              : null,
          child: const Text('作成'),
        ),
      ],
    );
  }
}
