/// The app version shown at the bottom of the settings screen.
///
/// Do not edit by hand: `dart run tool/bump_version.dart <major|minor|patch>`
/// rewrites this together with `pubspec.yaml` and `CHANGELOG.md`.
/// `test/src/models/app_version_test.dart` checks that the three stay in sync.
const String appVersion = '1.0.0';

/// The version formatted for display (e.g. `v1.0.0`).
const String appVersionLabel = 'v$appVersion';
