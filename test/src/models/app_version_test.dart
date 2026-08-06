// Tests for the app version constant
//
// Under test: appVersion / appVersionLabel
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/models/app_version.dart';

void main() {
  group('appVersion', () {
    test('セマンティックバージョニングの形式である', () {
      expect(appVersion, matches(RegExp(r'^\d+\.\d+\.\d+$')));
    });

    test('pubspec.yamlのバージョンと一致する', () {
      final line = File('pubspec.yaml')
          .readAsLinesSync()
          .firstWhere((line) => line.startsWith('version:'));

      expect(line.trim(), startsWith('version: $appVersion+'));
    });

    test('CHANGELOG.mdの一番上の見出しと一致する', () {
      final heading = File('CHANGELOG.md')
          .readAsLinesSync()
          .firstWhere((line) => line.startsWith('## '));

      expect(heading, startsWith('## $appVersion '));
    });
  });

  group('appVersionLabel', () {
    test('vを付けた表示用の文字列になる', () {
      expect(appVersionLabel, 'v$appVersion');
    });
  });
}
