import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/slideshow_controller.dart';
import '../controllers/theme_controller.dart';
import '../models/slideshow_settings.dart';
import '../services/image_cache_service.dart';
import '../services/image_file_service.dart';
import '../services/screen_awake_service.dart';
import '../services/settings_repository.dart';
import '../widgets/curve_preview.dart';
import 'settings_screen.dart';

/// Function that pre-caches an image. Replaced with a spy in tests.
typedef ImagePrecacher = Future<void> Function(
  BuildContext context,
  ImageProvider provider,
);

/// Slideshow screen that auto-advances through the selected images.
///
/// While shown, [ScreenAwakeService] keeps the screen from turning off.
/// Tapping toggles the control buttons (back, settings, rewind, pause,
/// forward, delete). Deletion goes through [ImageFileService] after a
/// confirmation dialog showing a preview and the file name.
class SlideshowScreen extends StatefulWidget {
  const SlideshowScreen({
    super.key,
    required this.imagePaths,
    required this.settingsRepository,
    required this.themeController,
    this.screenAwakeService = const WakelockScreenAwakeService(),
    this.imageFileService = const IoImageFileService(),
    this.imageCacheService = const PaintingImageCacheService(),
    this.imagePrecacher = _defaultPrecache,
  });

  /// Puts the neighboring images into the [ImageCache] to avoid a blackout when switching.
  /// Does nothing when the file cannot be read (the errorBuilder catches it at display time).
  static Future<void> _defaultPrecache(
    BuildContext context,
    ImageProvider provider,
  ) =>
      precacheImage(provider, context, onError: (_, _) {});

  static const Key backgroundKey = Key('slideshow_background');
  static const Key gestureKey = Key('slideshow_gesture');
  static const Key deletePreviewKey = Key('slideshow_delete_preview');

  final List<String> imagePaths;
  final SettingsRepository settingsRepository;
  final ThemeController themeController;
  final ScreenAwakeService screenAwakeService;
  final ImageFileService imageFileService;
  final ImageCacheService imageCacheService;
  final ImagePrecacher imagePrecacher;

  @override
  State<SlideshowScreen> createState() => _SlideshowScreenState();
}

class _SlideshowScreenState extends State<SlideshowScreen> {
  SlideshowController? _controller;
  Timer? _timer;
  bool _controlsVisible = false;
  bool _paused = false;

  /// Count of manual rewinds/forwards. Used as the key to rebuild the
  /// [AnimatedSwitcher] so those switches happen instantly with no effect.
  int _instantSwitchCount = 0;

  /// Image paths to display. On deletion, the same position is removed to stay in sync with the controller.
  late final List<String> _paths = List.of(widget.imagePaths);

  @override
  void initState() {
    super.initState();
    widget.screenAwakeService.enable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _start();
  }

  Future<void> _start() async {
    final settings = await widget.settingsRepository.load();
    if (!mounted) {
      return;
    }
    widget.imageCacheService.setMaximumSizeMegabytes(
      settings.imageCacheMegabytes,
    );
    setState(() {
      _controller = SlideshowController(
        imageCount: _paths.length,
        settings: settings,
      );
    });
    _scheduleNext();
  }

  /// Pre-caches the neighboring images so rewind/forward switches can be
  /// drawn immediately.
  void _precacheNeighbors() {
    final controller = _controller;
    if (controller == null || controller.isEmpty) {
      return;
    }
    final neighbors = {controller.nextIndex, ?controller.previousIndex}
      ..remove(controller.currentIndex);
    for (final index in neighbors) {
      widget.imagePrecacher(context, FileImage(File(_paths[index])));
    }
  }

  void _scheduleNext() {
    final controller = _controller;
    _precacheNeighbors();
    _timer?.cancel();
    if (controller == null || _paused || _paths.length < 2) {
      return;
    }
    _timer = Timer(controller.nextInterval(), () {
      if (!mounted) {
        return;
      }
      setState(controller.advance);
      _scheduleNext();
    });
  }

  void _togglePause() {
    setState(() {
      _paused = !_paused;
    });
    _scheduleNext();
  }

  void _goBack() {
    final controller = _controller;
    if (controller == null || !controller.canGoBack) {
      return;
    }
    setState(() {
      _instantSwitchCount++;
      controller.goBack();
    });
    _scheduleNext();
  }

  void _goNext() {
    final controller = _controller;
    if (controller == null) {
      return;
    }
    setState(() {
      _instantSwitchCount++;
      controller.advance();
    });
    _scheduleNext();
  }

  Future<void> _confirmDelete() async {
    final controller = _controller;
    if (controller == null) {
      return;
    }
    _timer?.cancel();
    final index = controller.currentIndex;
    final path = _paths[index];
    final fileName = path.split(RegExp(r'[/\\]')).last;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _buildDeleteDialog(context, path, fileName),
    );
    if (!mounted) {
      return;
    }
    if (confirmed != true) {
      _scheduleNext();
      return;
    }
    try {
      await widget.imageFileService.delete(path);
    } on FileSystemException {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$fileName を削除できませんでした')),
      );
      _scheduleNext();
      return;
    }
    if (!mounted) {
      return;
    }
    if (controller.imageCount == 1) {
      // Nothing left to show after deleting the last image, so close the screen
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      controller.removeCurrent();
      _paths.removeAt(index);
    });
    _scheduleNext();
  }

  Widget _buildDeleteDialog(BuildContext context, String path, String fileName) {
    return AlertDialog(
      title: const Text('画像を削除'),
      content: Column(
        mainAxisSize: .min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: Image.file(
              File(path),
              key: SlideshowScreen.deletePreviewKey,
              fit: .contain,
              errorBuilder: (_, _, _) => const Icon(
                Icons.broken_image,
                size: 64,
                color: Colors.grey,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            fileName,
            textAlign: .center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 4),
          const Text('この画像をデバイスから削除します。'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('キャンセル'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('削除'),
        ),
      ],
    );
  }

  Future<void> _openSettings() async {
    _timer?.cancel();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          repository: widget.settingsRepository,
          themeController: widget.themeController,
        ),
      ),
    );
    if (!mounted) {
      return;
    }
    final settings = await widget.settingsRepository.load();
    if (!mounted) {
      return;
    }
    widget.imageCacheService.setMaximumSizeMegabytes(
      settings.imageCacheMegabytes,
    );
    setState(() {
      _controller?.settings = settings;
    });
    _scheduleNext();
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.screenAwakeService.disable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final settings = controller?.settings ?? SlideshowSettings();
    return Scaffold(
      body: GestureDetector(
        key: SlideshowScreen.gestureKey,
        behavior: .opaque,
        onTap: () => setState(() {
          _controlsVisible = !_controlsVisible;
        }),
        child: Stack(
          fit: .expand,
          children: [
            ColoredBox(
              key: SlideshowScreen.backgroundKey,
              color: settings.backgroundColorValue ==
                      SlideshowSettings.systemBackgroundColorValue
                  ? Theme.of(context).colorScheme.surface
                  : Color(settings.backgroundColorValue),
              child: controller == null
                  ? const SizedBox.shrink()
                  : _buildImage(controller, settings),
            ),
            if (_controlsVisible) _buildControls(),
          ],
        ),
      ),
    );
  }

  Widget _buildImage(
    SlideshowController controller,
    SlideshowSettings settings,
  ) {
    final path = _paths[controller.currentIndex];
    final effect = settings.transitionEffect;
    return AnimatedSwitcher(
      // Manual rewinds/forwards change the key to rebuild the whole switcher,
      // switching instantly with no effect
      key: ValueKey(_instantSwitchCount),
      duration: settings.transitionDuration,
      switchInCurve: settings.transitionCurve.flutterCurve,
      switchOutCurve: settings.transitionCurve.flutterCurve,
      transitionBuilder: (child, animation) => _buildTransition(
        effect,
        child,
        animation,
        isIncoming: child.key == ValueKey(path),
      ),
      child: Image.file(
        File(path),
        key: ValueKey(path),
        fit: settings.imageFit == ImageFit.cover ? .cover : .contain,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, _, _) => const Center(
          child: Icon(Icons.broken_image, size: 64, color: Colors.grey),
        ),
      ),
    );
  }

  Widget _buildTransition(
    TransitionEffect effect,
    Widget child,
    Animation<double> animation, {
    required bool isIncoming,
  }) {
    return switch (effect) {
      TransitionEffect.none => child,
      TransitionEffect.fade => FadeTransition(opacity: animation, child: child),
      // So the old and new images flow together in one direction, the
      // incoming and outgoing sides start off-screen on opposite sides (the outgoing animation plays in reverse,
      // exiting from center toward its start point)
      TransitionEffect.slideLeft =>
        _buildSlide(child, animation, beginDx: isIncoming ? 1 : -1),
      TransitionEffect.slideRight =>
        _buildSlide(child, animation, beginDx: isIncoming ? -1 : 1),
      TransitionEffect.zoom => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: animation.drive(Tween(begin: 0.85, end: 1)),
            child: child,
          ),
        ),
    };
  }

  Widget _buildSlide(
    Widget child,
    Animation<double> animation, {
    required double beginDx,
  }) {
    return SlideTransition(
      position: animation.drive(
        Tween(begin: Offset(beginDx, 0), end: Offset.zero),
      ),
      child: child,
    );
  }

  Widget _buildControls() {
    final controller = _controller;
    return SafeArea(
      child: Stack(
        children: [
          Align(
            alignment: .topLeft,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  IconButton.filledTonal(
                    icon: const Icon(Icons.arrow_back),
                    tooltip: '戻る',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Spacer(),
                  IconButton.filledTonal(
                    icon: const Icon(Icons.settings),
                    tooltip: '設定',
                    onPressed: _openSettings,
                  ),
                ],
              ),
            ),
          ),
          Align(
            alignment: .bottomCenter,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisSize: .min,
                spacing: 8,
                children: [
                  IconButton.filledTonal(
                    icon: const Icon(Icons.skip_previous),
                    tooltip: '前の画像',
                    onPressed:
                        (controller?.canGoBack ?? false) ? _goBack : null,
                  ),
                  IconButton.filledTonal(
                    icon: Icon(_paused ? Icons.play_arrow : Icons.pause),
                    tooltip: _paused ? '再生' : '一時停止',
                    onPressed: _togglePause,
                  ),
                  IconButton.filledTonal(
                    icon: const Icon(Icons.skip_next),
                    tooltip: '次の画像',
                    onPressed: controller == null ? null : _goNext,
                  ),
                  IconButton.filledTonal(
                    icon: const Icon(Icons.delete),
                    tooltip: '画像を削除',
                    onPressed: controller == null ? null : _confirmDelete,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
