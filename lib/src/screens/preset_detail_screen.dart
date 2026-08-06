import 'dart:io';

import 'package:flutter/material.dart';

import '../controllers/preset_detail_controller.dart';
import '../controllers/theme_controller.dart';
import '../models/preset_view_mode.dart';
import '../models/slideshow_preset.dart';
import '../services/directory_picker.dart';
import '../services/image_copy_service.dart';
import '../services/image_directory_service.dart';
import '../services/image_file_picker.dart';
import '../services/media_permission_service.dart';
import '../services/preset_image_resolver.dart';
import '../services/preset_transfer_service.dart';
import '../services/presets_repository.dart';
import '../services/screen_awake_service.dart';
import '../services/settings_repository.dart';
import 'settings_screen.dart';
import 'slideshow_screen.dart';

/// Screen for managing a single preset's directories and images.
class PresetDetailScreen extends StatefulWidget {
  PresetDetailScreen({
    super.key,
    required this.preset,
    required this.presetsRepository,
    required this.settingsRepository,
    required this.themeController,
    this.directoryPicker = const FilePickerDirectoryPicker(),
    ImageDirectoryService? imageDirectoryService,
    this.imageFilePicker = const FilePickerImageFilePicker(),
    this.permissionService = const PermissionHandlerMediaPermissionService(),
    PresetImageResolver? resolver,
    this.transferService = const FilePickerPresetTransferService(),
    this.copyService = const IoImageCopyService(),
    this.screenAwakeService = const WakelockScreenAwakeService(),
  })  : imageDirectoryService = imageDirectoryService ?? ImageDirectoryService(),
        resolver = resolver ??
            PresetImageResolver(imageDirectoryService ?? ImageDirectoryService());

  static const Key addItemFabKey = Key('preset_detail_add_fab');
  static const Key addDirectoryOptionKey =
      Key('preset_detail_add_directory_option');
  static const Key addImagesOptionKey =
      Key('preset_detail_add_images_option');
  static const Key renameButtonKey = Key('preset_detail_rename_button');
  static const Key renameFieldKey = Key('preset_detail_rename_field');
  static const Key renameApplyKey = Key('preset_detail_rename_apply');
  static const Key exportButtonKey = Key('preset_detail_export_button');
  static const Key copyToFolderButtonKey =
      Key('preset_detail_copy_to_folder_button');
  static const Key copyFolderNameFieldKey =
      Key('preset_detail_copy_folder_name_field');
  static const Key copyFolderNameApplyKey =
      Key('preset_detail_copy_folder_name_apply');
  static const Key removeSelectedButtonKey =
      Key('preset_detail_remove_selected_button');
  static const Key removeSelectedConfirmKey =
      Key('preset_detail_remove_selected_confirm');
  static const Key viewModeButtonKey = Key('preset_detail_view_mode_button');
  static const Key settingsButtonKey = Key('preset_detail_settings_button');
  static const Key startButtonKey = Key('preset_detail_start_button');

  /// Key for the tile of a single item, so tests can find/interact with it.
  static Key itemTileKey(PresetItem item) =>
      Key('preset_item_${item.type.name}_${item.path}');

  final SlideshowPreset preset;
  final PresetsRepository presetsRepository;
  final SettingsRepository settingsRepository;
  final ThemeController themeController;
  final DirectoryPicker directoryPicker;
  final ImageDirectoryService imageDirectoryService;
  final ImageFilePicker imageFilePicker;
  final MediaPermissionService permissionService;
  final PresetImageResolver resolver;
  final PresetTransferService transferService;
  final ImageCopyService copyService;
  final ScreenAwakeService screenAwakeService;

  @override
  State<PresetDetailScreen> createState() => _PresetDetailScreenState();
}

class _PresetDetailScreenState extends State<PresetDetailScreen> {
  PresetViewMode _viewMode = PresetViewMode.grid;

  late final PresetDetailController _controller = PresetDetailController(
    preset: widget.preset,
    repository: widget.presetsRepository,
    directoryPicker: widget.directoryPicker,
    imageDirectoryService: widget.imageDirectoryService,
    imageFilePicker: widget.imageFilePicker,
    permissionService: widget.permissionService,
    resolver: widget.resolver,
    transferService: widget.transferService,
    copyService: widget.copyService,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _showAddItemSheet() {
    return showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: .min,
          children: [
            ListTile(
              key: PresetDetailScreen.addDirectoryOptionKey,
              leading: const Icon(Icons.folder_outlined),
              title: const Text('ディレクトリを追加'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _controller.addDirectory();
              },
            ),
            ListTile(
              key: PresetDetailScreen.addImagesOptionKey,
              leading: const Icon(Icons.image_outlined),
              title: const Text('画像を追加'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _controller.addImages();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _rename() async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _RenameDialog(initialValue: _controller.preset.name),
    );
    if (name == null) {
      return;
    }
    await _controller.rename(name);
  }

  Future<void> _confirmRemoveSelected() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('選択した項目を削除'),
        content: const Text('プリセットから外すだけで、ファイル自体は削除されません。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            key: PresetDetailScreen.removeSelectedConfirmKey,
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('削除'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _controller.removeSelected();
    }
  }

  Future<void> _export() async {
    final exported = await _controller.exportPreset();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(exported ? 'エクスポートしました' : 'エクスポートをキャンセルしました')),
    );
  }

  Future<void> _copyToFolder() async {
    final folderName = await showDialog<String>(
      context: context,
      builder: (context) => const _CopyFolderNameDialog(),
    );
    // Null means the dialog was dismissed/cancelled.
    if (folderName == null) {
      return;
    }
    final copied = await _controller.copyImages(newFolderName: folderName);
    if (!mounted) {
      return;
    }
    final String message;
    if (copied == null) {
      message = _controller.permissionDenied
          ? '画像へのアクセス権限が許可されていません'
          : 'コピーをキャンセルしました';
    } else if (copied == 0) {
      message = 'コピーできる画像がありません';
    } else {
      message = '$copied枚コピーしました';
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          repository: widget.settingsRepository,
          themeController: widget.themeController,
        ),
      ),
    );
  }

  /// Tap handler for an item tile: toggles the selection while in selection
  /// mode, otherwise starts the slideshow from the tapped image. Directories
  /// are not playable on their own, so they stay inert.
  VoidCallback? _tileTapHandler(PresetItem item) {
    if (_controller.selectionMode) {
      return () => _controller.toggleSelected(item);
    }
    if (item.type == PresetItemType.image) {
      return () => _startSlideshow(from: item);
    }
    return null;
  }

  /// Starts the slideshow over the preset's resolved images. With [from] set,
  /// playback starts at that image's position in the resolved list.
  Future<void> _startSlideshow({PresetItem? from}) async {
    final images = await _controller.resolveImages();
    if (!mounted) {
      return;
    }
    if (images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('再生できる画像がありません')),
      );
      return;
    }
    // An image reachable only through a directory that has since lost it is
    // not in the resolved list; falling back to the first image still plays.
    final initialIndex = from == null ? 0 : images.indexOf(from.path);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SlideshowScreen(
          imagePaths: images,
          initialIndex: initialIndex < 0 ? 0 : initialIndex,
          settingsRepository: widget.settingsRepository,
          themeController: widget.themeController,
          screenAwakeService: widget.screenAwakeService,
          presetId: widget.preset.id,
          presetsRepository: widget.presetsRepository,
        ),
      ),
    );
    // Pick up items removed from the preset while it was playing.
    await _controller.reload();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => Scaffold(
        appBar: _controller.selectionMode
            ? AppBar(
                leading: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: _controller.clearSelection,
                ),
                title: Text('${_controller.selectedItems.length}件選択'),
                actions: [
                  IconButton(
                    key: PresetDetailScreen.removeSelectedButtonKey,
                    icon: const Icon(Icons.delete),
                    tooltip: '削除',
                    onPressed: _confirmRemoveSelected,
                  ),
                ],
              )
            : AppBar(
                title: Text(_controller.preset.name),
                actions: [
                  IconButton(
                    key: PresetDetailScreen.viewModeButtonKey,
                    icon: Icon(
                      _viewMode == PresetViewMode.grid
                          ? Icons.view_list
                          : Icons.grid_view,
                    ),
                    tooltip: '表示切替',
                    onPressed: () => setState(() {
                      _viewMode = _viewMode == PresetViewMode.grid
                          ? PresetViewMode.list
                          : PresetViewMode.grid;
                    }),
                  ),
                  IconButton(
                    key: PresetDetailScreen.renameButtonKey,
                    icon: const Icon(Icons.edit),
                    tooltip: '名前を編集',
                    onPressed: _rename,
                  ),
                  IconButton(
                    key: PresetDetailScreen.copyToFolderButtonKey,
                    icon: const Icon(Icons.drive_file_move_outlined),
                    tooltip: 'フォルダにコピー',
                    onPressed: _controller.preset.items.isEmpty
                        ? null
                        : _copyToFolder,
                  ),
                  IconButton(
                    key: PresetDetailScreen.exportButtonKey,
                    icon: const Icon(Icons.ios_share),
                    tooltip: 'エクスポート',
                    onPressed: _export,
                  ),
                  IconButton(
                    key: PresetDetailScreen.settingsButtonKey,
                    icon: const Icon(Icons.settings),
                    tooltip: '設定',
                    onPressed: _openSettings,
                  ),
                ],
              ),
        body: Column(
          crossAxisAlignment: .stretch,
          children: [
            if (_controller.permissionDenied)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('画像へのアクセス権限が許可されていません'),
              ),
            Expanded(
              child: _controller.preset.items.isEmpty
                  ? const Center(child: Text('項目がありません'))
                  : _viewMode == PresetViewMode.grid
                      ? _buildItemGrid()
                      : _buildItemList(),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          key: PresetDetailScreen.addItemFabKey,
          onPressed: _showAddItemSheet,
          child: const Icon(Icons.add),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              key: PresetDetailScreen.startButtonKey,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Start slideshow'),
              onPressed:
                  _controller.preset.items.isEmpty ? null : _startSlideshow,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItemList() {
    final items = _controller.preset.items;
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final selected = _controller.selectedItems.contains(item);
        return ListTile(
          key: PresetDetailScreen.itemTileKey(item),
          selected: selected,
          leading: Icon(
            item.type == PresetItemType.directory
                ? Icons.folder
                : Icons.image,
          ),
          title: Text(item.path, maxLines: 1, overflow: .ellipsis),
          trailing: selected
              ? const Icon(Icons.check_circle, color: Colors.lightGreen)
              : null,
          onTap: _tileTapHandler(item),
          onLongPress: () => _controller.startSelection(item),
        );
      },
    );
  }

  Widget _buildItemGrid() {
    final items = _controller.preset.items;
    return GridView.builder(
      padding: const EdgeInsets.all(4),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 150,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) => _buildItemTile(items[index]),
    );
  }

  Widget _buildItemTile(PresetItem item) {
    final selected = _controller.selectedItems.contains(item);
    return GestureDetector(
      key: PresetDetailScreen.itemTileKey(item),
      onTap: _tileTapHandler(item),
      onLongPress: () => _controller.startSelection(item),
      child: Stack(
        fit: .expand,
        children: [
          Opacity(
            opacity: _controller.selectionMode && !selected ? 0.4 : 1,
            child: item.type == PresetItemType.directory
                ? const ColoredBox(
                    color: Colors.black12,
                    child: Icon(Icons.folder, size: 48),
                  )
                : Image.file(
                    File(item.path),
                    fit: .cover,
                    cacheWidth: 256,
                    errorBuilder: (_, _, _) => const ColoredBox(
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
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initialValue});

  final String initialValue;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isValid = _controller.text.trim().isNotEmpty;
    return AlertDialog(
      title: const Text('名前を編集'),
      content: TextField(
        key: PresetDetailScreen.renameFieldKey,
        controller: _controller,
        autofocus: true,
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('キャンセル'),
        ),
        FilledButton(
          key: PresetDetailScreen.renameApplyKey,
          onPressed: isValid
              ? () => Navigator.of(context).pop(_controller.text.trim())
              : null,
          child: const Text('決定'),
        ),
      ],
    );
  }
}

/// Asks for an optional new folder name before copying preset images.
/// Popping with an empty string means "copy directly into the chosen folder".
class _CopyFolderNameDialog extends StatefulWidget {
  const _CopyFolderNameDialog();

  @override
  State<_CopyFolderNameDialog> createState() => _CopyFolderNameDialogState();
}

class _CopyFolderNameDialogState extends State<_CopyFolderNameDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('フォルダにコピー'),
      content: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          const Text('新しいフォルダ名（空欄でコピー先にそのまま保存）'),
          const SizedBox(height: 8),
          TextField(
            key: PresetDetailScreen.copyFolderNameFieldKey,
            controller: _controller,
            autofocus: true,
            decoration: const InputDecoration(hintText: '例: 旅行の写真'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('キャンセル'),
        ),
        FilledButton(
          key: PresetDetailScreen.copyFolderNameApplyKey,
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('コピー先を選ぶ'),
        ),
      ],
    );
  }
}
