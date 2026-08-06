// Raises the app version in one step.
//
// Usage:
//   dart run tool/bump_version.dart <major|minor|patch> "<change>" ["<change>" ...]
//
// Rewrites the version in pubspec.yaml (including the build number),
// lib/src/models/app_version.dart, and adds a CHANGELOG.md entry with the
// given changes. Run it from the repository root.
import 'dart:io';

import 'version_bump.dart';

const String _usage = 'Usage: dart run tool/bump_version.dart '
    '<major|minor|patch> "<change>" ["<change>" ...]';

const String _pubspecPath = 'pubspec.yaml';
const String _versionSourcePath = 'lib/src/models/app_version.dart';
const String _changelogPath = 'CHANGELOG.md';

void main(List<String> arguments) {
  if (arguments.isEmpty) {
    _fail(_usage);
  }
  final level = parseBumpLevel(arguments.first);
  if (level == null) {
    _fail('Unknown bump level "${arguments.first}".\n$_usage');
  }
  final changes = arguments.skip(1).where((c) => c.trim().isNotEmpty).toList();
  if (changes.isEmpty) {
    _fail('Describe at least one change.\n$_usage');
  }

  final pubspec = File(_pubspecPath);
  final versionSource = File(_versionSourcePath);
  final changelog = File(_changelogPath);
  for (final file in [pubspec, versionSource, changelog]) {
    if (!file.existsSync()) {
      _fail('${file.path} not found. Run this from the repository root.');
    }
  }

  final pubspecText = pubspec.readAsStringSync();
  final current = parsePubspecVersion(pubspecText);
  final next = current.bump(level);
  final date = _formatDate(DateTime.now());

  pubspec.writeAsStringSync(replaceVersionLine(pubspecText, next));
  versionSource.writeAsStringSync(
    replaceVersionConstant(versionSource.readAsStringSync(), next.version),
  );
  changelog.writeAsStringSync(
    insertChangelogEntry(
      changelog.readAsStringSync(),
      version: next.version,
      date: date,
      changes: changes,
    ),
  );

  stdout.writeln('$current -> $next');
  for (final change in changes) {
    stdout.writeln('  - $change');
  }
  stdout.writeln('Updated $_pubspecPath, $_versionSourcePath, $_changelogPath.');
}

String _formatDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

Never _fail(String message) {
  stderr.writeln(message);
  exit(1);
}
