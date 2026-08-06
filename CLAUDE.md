# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

`kosai` is a Flutter app (Dart SDK ^3.12.2) for Android that plays a slideshow of images picked from a device directory. Only the Android platform directory is present.

Structure: `lib/src/models` (settings model), `lib/src/services` (external boundaries: file_picker, permission_handler, shared_preferences, wakelock_plus, file I/O — each behind an abstract interface with a hand-written fake in tests), `lib/src/controllers` (plain-Dart screen logic), `lib/src/screens` (HomeScreen → SlideshowScreen, SettingsScreen reachable from both).

Note: AGP is pinned to 8.x in `android/settings.gradle.kts` (file_picker fails to configure under AGP 9), and `wakelock_plus` is held at 1.4.x to avoid a `win32` version conflict with `file_picker` 10.x.

Note: the codebase uses Dart's dot-shorthand syntax (e.g. `colorScheme: .fromSeed(...)`), available in this SDK version — don't "fix" it back to the long form.

## Commands

```
flutter pub get                        # install dependencies
flutter run                            # run the app
flutter analyze                        # static analysis (flutter_lints via analysis_options.yaml)
flutter test                           # run all tests
flutter test test/foo_test.dart        # run a single test file
flutter test --plain-name "テスト名"    # run tests matching a name
```

## Versioning

The version lives in three places: `pubspec.yaml` (with the build number), `lib/src/models/app_version.dart` (the constant shown at the bottom of the settings screen), and `CHANGELOG.md`. Do not edit them by hand — run the script, which updates all three at once and raises the build number:

```
dart run tool/bump_version.dart <major|minor|patch> "<change>" ["<change>" ...]
```

Run it on your own judgment, without being asked, once the finished work adds up to something a user would notice — after a user-visible feature, or after a handful of fixes. Bump after the feature's own commit(s) and commit the bump separately (`chore: Release vX.Y.Z`). Choose the level:

- `major` — breaking change to saved data or to how the app is used
- `minor` — new user-visible feature
- `patch` — bug fixes, or changes users don't see

Each `<change>` is one short English line, written the way a release note reads.

`test/src/models/app_version_test.dart` fails when the three files disagree, so `flutter test` catches a hand-edited or half-applied bump.

## Testing / TDD

This project follows t.wada-style TDD via the `tdd-wada-style` skill (`.claude/skills/tdd/`) — it auto-applies when implementing features, fixing bugs, or refactoring. Key conventions from it:

- Test-first: Red → Green → Refactor, starting from the simplest case
- Tests live under `test/` mirroring `lib/` structure, named `*_test.dart`
- `group`/`test` descriptions are written in Japanese, describing behavior
- AAA (Arrange-Act-Assert) structure, one behavior per test; cover boundary values and error cases
- External boundaries (APIs, platform channels, file I/O) are replaced with hand-written test doubles (`implements`-based Fake/Stub/Spy) — no mocking library is installed
- Keep logic in plain Dart classes tested with `test`; reserve `testWidgets` for display/interaction

See `SKILL.md`, `EXAMPLES.md`, and `PATTERNS.md` in `.claude/skills/tdd/` for full details.
