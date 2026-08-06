import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/slideshow_controller.dart';
import '../controllers/theme_controller.dart';
import '../models/image_effect.dart';
import '../models/slideshow_preset.dart';
import '../models/slideshow_settings.dart';
import '../services/image_cache_service.dart';
import '../services/image_file_service.dart';
import '../services/presets_repository.dart';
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
    this.initialIndex = 0,
    required this.settingsRepository,
    required this.themeController,
    this.screenAwakeService = const WakelockScreenAwakeService(),
    this.imageFileService = const IoImageFileService(),
    this.imageCacheService = const PaintingImageCacheService(),
    this.imagePrecacher = _defaultPrecache,
    this.presetId,
    this.presetsRepository,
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
  static const Key zoomKey = Key('slideshow_zoom');
  static const Key deletePreviewKey = Key('slideshow_delete_preview');
  static const Key presetOnlyCheckboxKey = Key('slideshow_preset_only_checkbox');
  static const Key effectMenuButtonKey = Key('slideshow_effect_menu_button');

  /// Key for the picker row of the given effect. Also used by tests.
  static Key effectOptionKey(ImageEffect effect) =>
      Key('slideshow_effect_option_${effect.name}');

  final List<String> imagePaths;

  /// Position in [imagePaths] to show first. Playback continues from there.
  /// Out-of-range values are clamped to the closest valid position.
  final int initialIndex;

  final SettingsRepository settingsRepository;
  final ThemeController themeController;
  final ScreenAwakeService screenAwakeService;
  final ImageFileService imageFileService;
  final ImageCacheService imageCacheService;
  final ImagePrecacher imagePrecacher;

  /// The preset this slideshow was started from, if any. When set together
  /// with [presetsRepository], the delete dialog offers a "remove from this
  /// preset only" option that keeps the file on disk.
  final String? presetId;
  final PresetsRepository? presetsRepository;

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

  /// Whether the switch being animated is a rewind. Slide transitions flow the
  /// other way while it is set, so going back looks like the reverse of going forward.
  bool _rewinding = false;

  /// Image paths to display. On deletion, the same position is removed to stay in sync with the controller.
  late final List<String> _paths = List.of(widget.imagePaths);

  /// Zoom and pan applied to the displayed image by pinch gestures.
  /// Reset on every image switch so the zoom never carries over to another image.
  final TransformationController _zoomController = TransformationController();

  /// Largest zoom factor a pinch can reach.
  static const double _maxZoomScale = 5;

  /// Scale above which the image counts as zoomed in. A pinch that barely moves
  /// must not be treated as a zoom, or swiping would silently stop working.
  static const double _zoomedInThreshold = 1.01;

  /// Whether the image is currently zoomed in. While it is, a drag pans the
  /// enlarged image instead of switching images.
  bool get _isZoomedIn =>
      _zoomController.value.getMaxScaleOnAxis() > _zoomedInThreshold;

  /// Horizontal distance reported by the ongoing gesture.
  double _swipeDx = 0;

  /// Largest number of fingers seen during the ongoing gesture. Anything with
  /// more than one finger is a pinch, never a swipe.
  int _swipeFingers = 0;

  /// Horizontal travel that counts as a swipe even without any speed.
  static const double _swipeDistanceThreshold = 30;

  /// Flick speed (logical pixels per second) that counts as a swipe on its own.
  static const double _swipeVelocityThreshold = 200;

  void _resetZoom() {
    _zoomController.value = Matrix4.identity();
  }

  void _handleInteractionStart(ScaleStartDetails details) {
    _swipeDx = 0;
    _swipeFingers = details.pointerCount;
  }

  void _handleInteractionUpdate(ScaleUpdateDetails details) {
    if (details.pointerCount > _swipeFingers) {
      _swipeFingers = details.pointerCount;
    }
    _swipeDx += details.focalPointDelta.dx;
  }

  /// Switches to the neighboring image when the gesture travelled far or fast
  /// enough. A swipe to the left advances, a swipe to the right rewinds; on the
  /// first image there is no history, so rewinding does nothing.
  ///
  /// Reads the gesture from the [InteractiveViewer] rather than from a
  /// [GestureDetector] of its own: a second horizontal recognizer would fight
  /// the pinch for the same fingers and win, breaking zoom.
  void _handleInteractionEnd(ScaleEndDetails details) {
    if (_swipeFingers > 1 || _isZoomedIn) {
      return;
    }
    final velocity = details.velocity.pixelsPerSecond.dx;
    final flicked = velocity.abs() >= _swipeVelocityThreshold;
    if (!flicked && _swipeDx.abs() < _swipeDistanceThreshold) {
      return;
    }
    if ((flicked ? velocity : _swipeDx) < 0) {
      _goNext(withEffect: true);
    } else {
      _goBack(withEffect: true);
    }
  }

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
        initialIndex: widget.initialIndex.clamp(0, _paths.length - 1),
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
    // Without looping, playback stops for good on the last image
    if (controller == null || _paused || _paths.length < 2 ||
        !controller.hasNext) {
      return;
    }
    _timer = Timer(controller.nextInterval(), () {
      if (!mounted) {
        return;
      }
      setState(() {
        _rewinding = false;
        controller.advance();
      });
      _resetZoom();
      _scheduleNext();
    });
  }

  void _togglePause() {
    setState(() {
      _paused = !_paused;
    });
    _scheduleNext();
  }

  /// Applies [effect] to the displayed image and persists it, keeping the
  /// picker open so different effects can be compared.
  Future<void> _selectEffect(ImageEffect effect) async {
    final controller = _controller;
    if (controller == null) {
      return;
    }
    final settings = controller.settings.copyWith(imageEffect: effect);
    setState(() {
      controller.settings = settings;
    });
    await widget.settingsRepository.save(settings);
  }

  /// Rewinds to the previously displayed image. The skip button switches
  /// instantly; with [withEffect] the configured transition effect plays.
  void _goBack({bool withEffect = false}) {
    final controller = _controller;
    if (controller == null || !controller.canGoBack) {
      return;
    }
    setState(() {
      if (!withEffect) {
        _instantSwitchCount++;
      }
      _rewinding = true;
      controller.goBack();
    });
    _resetZoom();
    _scheduleNext();
  }

  /// Advances to the next image. The skip button switches instantly; with
  /// [withEffect] the configured transition effect plays.
  void _goNext({bool withEffect = false}) {
    final controller = _controller;
    if (controller == null) {
      return;
    }
    setState(() {
      if (!withEffect) {
        _instantSwitchCount++;
      }
      _rewinding = false;
      controller.advance();
    });
    _resetZoom();
    _scheduleNext();
  }

  bool get _hasPresetContext =>
      widget.presetId != null && widget.presetsRepository != null;

  Future<void> _confirmDelete() async {
    final controller = _controller;
    if (controller == null) {
      return;
    }
    _timer?.cancel();
    final index = controller.currentIndex;
    final path = _paths[index];
    final fileName = path.split(RegExp(r'[/\\]')).last;
    final deleteFile = await showDialog<bool>(
      context: context,
      builder: (context) => _DeleteImageDialog(
        path: path,
        fileName: fileName,
        showPresetOnlyOption: _hasPresetContext,
      ),
    );
    if (!mounted) {
      return;
    }
    if (deleteFile == null) {
      _scheduleNext();
      return;
    }
    if (deleteFile) {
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
    }
    if (_hasPresetContext) {
      await widget.presetsRepository!.removeItemFromPreset(
        widget.presetId!,
        PresetItem(type: PresetItemType.image, path: path),
      );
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
      _rewinding = false;
      controller.removeCurrent();
      _paths.removeAt(index);
    });
    _resetZoom();
    _scheduleNext();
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
    _zoomController.dispose();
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
                  // Pinch to zoom in on the displayed image, then drag to pan.
                  // Left/right swipes are read from the same gesture so that
                  // nothing competes with the pinch for the fingers.
                  : InteractiveViewer(
                      key: SlideshowScreen.zoomKey,
                      transformationController: _zoomController,
                      minScale: 1,
                      maxScale: _maxZoomScale,
                      onInteractionStart: _handleInteractionStart,
                      onInteractionUpdate: _handleInteractionUpdate,
                      onInteractionEnd: _handleInteractionEnd,
                      child: _buildImage(controller, settings),
                    ),
            ),
            if (_controlsVisible) _buildControls(settings),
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
      // The key sits on the outermost widget so the switcher (and
      // _buildTransition) can tell the incoming image from the outgoing one
      child: KeyedSubtree(
        key: ValueKey(path),
        child: _buildFilteredImage(path, settings),
      ),
    );
  }

  /// The image file with the configured [ImageEffect] applied at display time.
  /// The file itself is left untouched; the filter runs on every frame.
  Widget _buildFilteredImage(String path, SlideshowSettings settings) {
    final image = Image.file(
      File(path),
      fit: settings.imageFit == ImageFit.cover ? .cover : .contain,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => const Center(
        child: Icon(Icons.broken_image, size: 64, color: Colors.grey),
      ),
    );
    final matrix = settings.imageEffect.colorMatrix;
    if (matrix == null) {
      return image;
    }
    return ColorFiltered(colorFilter: ColorFilter.matrix(matrix), child: image);
  }

  Widget _buildTransition(
    TransitionEffect effect,
    Widget child,
    Animation<double> animation, {
    required bool isIncoming,
  }) {
    // Rewinding flows the opposite way, so going back undoes the slide that
    // brought the current image in
    final flow = _rewinding ? -1.0 : 1.0;
    return switch (effect) {
      TransitionEffect.none => child,
      TransitionEffect.fade => FadeTransition(opacity: animation, child: child),
      // So the old and new images flow together in one direction, the
      // incoming and outgoing sides start off-screen on opposite sides (the outgoing animation plays in reverse,
      // exiting from center toward its start point)
      TransitionEffect.slideLeft =>
        _buildSlide(child, animation, beginDx: isIncoming ? flow : -flow),
      TransitionEffect.slideRight =>
        _buildSlide(child, animation, beginDx: isIncoming ? -flow : flow),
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

  Widget _buildControls(SlideshowSettings settings) {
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
                    onPressed:
                        (controller?.hasNext ?? false) ? _goNext : null,
                  ),
                  _buildEffectMenu(settings, enabled: controller != null),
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

  /// Effect button that pops a picker bubble anchored to itself. Lists every
  /// [ImageEffect] (including "none" to clear it); tapping one applies it
  /// immediately and keeps the bubble open so effects can be compared.
  ///
  /// The bubble opens upward because the button sits near the bottom edge.
  Widget _buildEffectMenu(SlideshowSettings settings, {required bool enabled}) {
    return MenuAnchor(
      // A small gap between the button and the bubble
      alignmentOffset: const Offset(0, 8),
      consumeOutsideTap: true,
      style: const MenuStyle(
        maximumSize: WidgetStatePropertyAll(Size.fromHeight(360)),
      ),
      menuChildren: [
        for (final effect in ImageEffect.values)
          MenuItemButton(
            key: SlideshowScreen.effectOptionKey(effect),
            closeOnActivate: false,
            trailingIcon: settings.imageEffect == effect
                ? const Icon(Icons.check)
                : null,
            onPressed: () => _selectEffect(effect),
            child: Text(effect.label),
          ),
      ],
      builder: (context, menuController, _) => IconButton.filledTonal(
        key: SlideshowScreen.effectMenuButtonKey,
        icon: Icon(
          menuController.isOpen
              ? Icons.auto_awesome
              : Icons.auto_awesome_outlined,
        ),
        isSelected: menuController.isOpen,
        tooltip: '画像エフェクト',
        onPressed: !enabled
            ? null
            : () => menuController.isOpen
                ? menuController.close()
                : menuController.open(),
      ),
    );
  }
}

/// Confirmation dialog for deleting the current image.
///
/// When [showPresetOnlyOption] is true, a checkbox lets the user choose
/// between removing the image from the source preset only (keeping the file
/// on disk) and also deleting the file itself. Returns true to delete the
/// file, false to only remove the preset reference, or null when cancelled.
class _DeleteImageDialog extends StatefulWidget {
  const _DeleteImageDialog({
    required this.path,
    required this.fileName,
    required this.showPresetOnlyOption,
  });

  final String path;
  final String fileName;
  final bool showPresetOnlyOption;

  @override
  State<_DeleteImageDialog> createState() => _DeleteImageDialogState();
}

class _DeleteImageDialogState extends State<_DeleteImageDialog> {
  bool _presetOnly = true;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('画像を削除'),
      content: Column(
        mainAxisSize: .min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: Image.file(
              File(widget.path),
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
            widget.fileName,
            textAlign: .center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 4),
          if (widget.showPresetOnlyOption) ...[
            const Text('チェックを外すと、画像ファイル自体も端末から削除します。'),
            CheckboxListTile(
              key: SlideshowScreen.presetOnlyCheckboxKey,
              contentPadding: EdgeInsets.zero,
              controlAffinity: .leading,
              value: _presetOnly,
              onChanged: (value) => setState(() => _presetOnly = value ?? true),
              title: const Text('このプリセットからのみ削除'),
            ),
          ] else
            const Text('この画像をデバイスから削除します。'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('キャンセル'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            widget.showPresetOnlyOption ? !_presetOnly : true,
          ),
          child: const Text('削除'),
        ),
      ],
    );
  }
}
