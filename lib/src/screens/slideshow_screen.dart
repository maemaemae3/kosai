import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/slideshow_controller.dart';
import '../controllers/theme_controller.dart';
import '../models/slideshow_settings.dart';
import '../services/screen_awake_service.dart';
import '../services/settings_repository.dart';
import 'settings_screen.dart';

/// Slideshow screen that auto-advances through the selected images.
///
/// While shown, [ScreenAwakeService] keeps the screen from turning off.
/// Tapping toggles the back and settings buttons.
class SlideshowScreen extends StatefulWidget {
  const SlideshowScreen({
    super.key,
    required this.imagePaths,
    required this.settingsRepository,
    required this.themeController,
    this.screenAwakeService = const WakelockScreenAwakeService(),
  });

  static const Key backgroundKey = Key('slideshow_background');
  static const Key gestureKey = Key('slideshow_gesture');

  final List<String> imagePaths;
  final SettingsRepository settingsRepository;
  final ThemeController themeController;
  final ScreenAwakeService screenAwakeService;

  @override
  State<SlideshowScreen> createState() => _SlideshowScreenState();
}

class _SlideshowScreenState extends State<SlideshowScreen> {
  SlideshowController? _controller;
  Timer? _timer;
  bool _controlsVisible = false;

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
    setState(() {
      _controller = SlideshowController(
        imageCount: widget.imagePaths.length,
        settings: settings,
      );
    });
    _scheduleNext();
  }

  void _scheduleNext() {
    final controller = _controller;
    if (controller == null || widget.imagePaths.length < 2) {
      return;
    }
    _timer?.cancel();
    _timer = Timer(controller.nextInterval(), () {
      if (!mounted) {
        return;
      }
      setState(controller.advance);
      _scheduleNext();
    });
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
              color: Color(settings.backgroundColorValue),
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
    final path = widget.imagePaths[controller.currentIndex];
    final effect = settings.transitionEffect;
    return AnimatedSwitcher(
      duration: effect == TransitionEffect.none
          ? Duration.zero
          : const Duration(milliseconds: 400),
      transitionBuilder: (child, animation) => _buildTransition(
        effect,
        child,
        animation,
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
    Animation<double> animation,
  ) {
    return switch (effect) {
      TransitionEffect.none => child,
      TransitionEffect.fade => FadeTransition(opacity: animation, child: child),
      TransitionEffect.slide => SlideTransition(
          position: animation.drive(
            Tween(begin: const Offset(1, 0), end: Offset.zero),
          ),
          child: child,
        ),
      TransitionEffect.zoom => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: animation.drive(Tween(begin: 0.85, end: 1)),
            child: child,
          ),
        ),
    };
  }

  Widget _buildControls() {
    return SafeArea(
      child: Align(
        alignment: .topLeft,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            mainAxisAlignment: .spaceBetween,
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
    );
  }
}
