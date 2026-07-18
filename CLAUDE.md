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

## Testing / TDD

This project follows t.wada-style TDD via the `tdd-wada-style` skill (`.claude/skills/tdd/`) — it auto-applies when implementing features, fixing bugs, or refactoring. Key conventions from it:

- Test-first: Red → Green → Refactor, starting from the simplest case
- Tests live under `test/` mirroring `lib/` structure, named `*_test.dart`
- `group`/`test` descriptions are written in Japanese, describing behavior
- AAA (Arrange-Act-Assert) structure, one behavior per test; cover boundary values and error cases
- External boundaries (APIs, platform channels, file I/O) are replaced with hand-written test doubles (`implements`-based Fake/Stub/Spy) — no mocking library is installed
- Keep logic in plain Dart classes tested with `test`; reserve `testWidgets` for display/interaction

See `SKILL.md`, `EXAMPLES.md`, and `PATTERNS.md` in `.claude/skills/tdd/` for full details.
