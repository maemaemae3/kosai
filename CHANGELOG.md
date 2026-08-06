# Changelog

Notable changes per release, newest first. Versions follow [Semantic Versioning](https://semver.org/).

Entries are added by `dart run tool/bump_version.dart <major|minor|patch> "<change>"`, which also raises the version in `pubspec.yaml` and `lib/src/models/app_version.dart`.

## 1.0.0 - 2026-08-06

- First versioned release
- Slideshow of images picked from a device directory, with presets, tile/list views, and per-preset image management
- Playback settings: fixed or random interval, shuffled order, loop playback, fullscreen fit
- Transition effects with adjustable duration and easing, plus image effects
- Swipe navigation, pinch-to-zoom, and start-from-tapped-image in the slideshow
- Appearance settings: theme mode, background color with a custom color palette
- Version shown at the bottom of the settings screen
