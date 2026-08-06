/// Pure version bumping logic behind `tool/bump_version.dart`.
///
/// Kept free of `dart:io` so it can be tested directly
/// (see `test/tool/version_bump_test.dart`).
library;

/// How much of the semantic version to raise.
enum VersionBumpLevel { major, minor, patch }

/// Returns the level named [name], or null when the name is unknown.
VersionBumpLevel? parseBumpLevel(String name) {
  for (final level in VersionBumpLevel.values) {
    if (level.name == name) {
      return level;
    }
  }
  return null;
}

final RegExp _versionLinePattern =
    RegExp(r'^version:\s*(\S+?)\+(\d+)\s*$', multiLine: true);

final RegExp _versionConstantPattern =
    RegExp(r"(const String appVersion = ')([^']*)(';)");

/// A `version: x.y.z+n` entry of pubspec.yaml.
class AppVersionInfo {
  const AppVersionInfo({required this.version, required this.buildNumber});

  /// The semantic version, e.g. `1.2.3`.
  final String version;

  /// The Android versionCode, raised on every bump so builds stay installable.
  final int buildNumber;

  /// Returns the next version for [level].
  ///
  /// Throws a [FormatException] when [version] is not `major.minor.patch`.
  AppVersionInfo bump(VersionBumpLevel level) {
    final parts = version.split('.');
    if (parts.length != 3 || parts.any((part) => int.tryParse(part) == null)) {
      throw FormatException('Not a semantic version: $version');
    }
    final numbers = parts.map(int.parse).toList();
    final next = switch (level) {
      VersionBumpLevel.major => [numbers[0] + 1, 0, 0],
      VersionBumpLevel.minor => [numbers[0], numbers[1] + 1, 0],
      VersionBumpLevel.patch => [numbers[0], numbers[1], numbers[2] + 1],
    };
    return AppVersionInfo(
      version: next.join('.'),
      buildNumber: buildNumber + 1,
    );
  }

  @override
  String toString() => '$version+$buildNumber';
}

/// Reads the version out of the pubspec.yaml contents in [pubspec].
///
/// Throws a [FormatException] when there is no `version: x.y.z+n` line.
AppVersionInfo parsePubspecVersion(String pubspec) {
  final match = _versionLinePattern.firstMatch(pubspec);
  if (match == null) {
    throw const FormatException(
      'pubspec.yaml has no "version: <version>+<build number>" line',
    );
  }
  return AppVersionInfo(
    version: match.group(1)!,
    buildNumber: int.parse(match.group(2)!),
  );
}

/// Returns [pubspec] with its version line replaced by [info].
///
/// Throws a [FormatException] when there is no version line to replace.
String replaceVersionLine(String pubspec, AppVersionInfo info) {
  if (!_versionLinePattern.hasMatch(pubspec)) {
    throw const FormatException(
      'pubspec.yaml has no "version: <version>+<build number>" line',
    );
  }
  return pubspec.replaceFirst(_versionLinePattern, 'version: $info');
}

/// Returns the app_version.dart contents in [source] with `appVersion` set to
/// [version].
///
/// Throws a [FormatException] when the constant is not defined there.
String replaceVersionConstant(String source, String version) {
  final match = _versionConstantPattern.firstMatch(source);
  if (match == null) {
    throw const FormatException(
      'app_version.dart has no "const String appVersion = \'...\';"',
    );
  }
  return source.replaceFirst(
    _versionConstantPattern,
    '${match.group(1)}$version${match.group(3)}',
  );
}

/// Returns [changelog] with a section for [version] added above the newest
/// existing one, listing [changes] as bullets.
///
/// Throws an [ArgumentError] when [changes] is empty.
String insertChangelogEntry(
  String changelog, {
  required String version,
  required String date,
  required List<String> changes,
}) {
  if (changes.isEmpty) {
    throw ArgumentError.value(changes, 'changes', 'Must not be empty');
  }
  final entry = '## $version - $date\n'
      '\n'
      '${changes.map((change) => '- $change').join('\n')}\n';
  final headingIndex = changelog.indexOf(RegExp(r'^## ', multiLine: true));
  if (headingIndex < 0) {
    final body = changelog.endsWith('\n') ? changelog : '$changelog\n';
    return '$body\n$entry';
  }
  return changelog.replaceRange(headingIndex, headingIndex, '$entry\n');
}
