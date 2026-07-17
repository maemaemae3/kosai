# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

`kosai` is a Flutter app (Dart SDK ^3.12.2), currently at the initial template stage (counter app in `lib/main.dart`). Only the Android platform directory is present. There are no third-party runtime dependencies yet.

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
