// Tests for the version bump logic used by tool/bump_version.dart
//
// Under test: parsePubspecVersion / AppVersionInfo / replaceVersionLine /
// replaceVersionConstant / insertChangelogEntry
import 'package:flutter_test/flutter_test.dart';

import '../../tool/version_bump.dart';

void main() {
  group('parsePubspecVersion', () {
    test('version行からバージョンとビルド番号を読み取る', () {
      const pubspec = 'name: kosai\nversion: 1.2.3+4\n';

      final info = parsePubspecVersion(pubspec);

      expect(info.version, '1.2.3');
      expect(info.buildNumber, 4);
    });

    test('version行がないときは例外を投げる', () {
      const pubspec = 'name: kosai\n';

      expect(
        () => parsePubspecVersion(pubspec),
        throwsA(isA<FormatException>()),
      );
    });

    test('ビルド番号がないときは例外を投げる', () {
      const pubspec = 'name: kosai\nversion: 1.2.3\n';

      expect(
        () => parsePubspecVersion(pubspec),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('AppVersionInfo.bump', () {
    test('patchはパッチ番号とビルド番号を1つ上げる', () {
      const info = AppVersionInfo(version: '1.2.3', buildNumber: 4);

      final next = info.bump(VersionBumpLevel.patch);

      expect(next.version, '1.2.4');
      expect(next.buildNumber, 5);
    });

    test('minorはマイナー番号を上げてパッチを0に戻す', () {
      const info = AppVersionInfo(version: '1.2.3', buildNumber: 4);

      final next = info.bump(VersionBumpLevel.minor);

      expect(next.version, '1.3.0');
      expect(next.buildNumber, 5);
    });

    test('majorはメジャー番号を上げてマイナーとパッチを0に戻す', () {
      const info = AppVersionInfo(version: '1.2.3', buildNumber: 4);

      final next = info.bump(VersionBumpLevel.major);

      expect(next.version, '2.0.0');
      expect(next.buildNumber, 5);
    });

    test('バージョンが3つの数字でないときは例外を投げる', () {
      const info = AppVersionInfo(version: '1.2', buildNumber: 4);

      expect(
        () => info.bump(VersionBumpLevel.patch),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('replaceVersionLine', () {
    test('version行だけを書き換える', () {
      const pubspec = 'name: kosai\nversion: 1.2.3+4\ndescription: x\n';

      final updated = replaceVersionLine(
        pubspec,
        const AppVersionInfo(version: '1.3.0', buildNumber: 5),
      );

      expect(updated, 'name: kosai\nversion: 1.3.0+5\ndescription: x\n');
    });

    test('version行がないときは例外を投げる', () {
      expect(
        () => replaceVersionLine(
          'name: kosai\n',
          const AppVersionInfo(version: '1.3.0', buildNumber: 5),
        ),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('replaceVersionConstant', () {
    test('appVersionの値を書き換える', () {
      const source = "const String appVersion = '1.2.3';\n";

      final updated = replaceVersionConstant(source, '1.3.0');

      expect(updated, "const String appVersion = '1.3.0';\n");
    });

    test('appVersionの定義がないときは例外を投げる', () {
      expect(
        () => replaceVersionConstant('const x = 1;\n', '1.3.0'),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('insertChangelogEntry', () {
    const changelog = '# Changelog\n'
        '\n'
        'Preamble.\n'
        '\n'
        '## 1.2.3 - 2026-08-01\n'
        '\n'
        '- Old change\n';

    test('新しい見出しを既存の見出しの前に差し込む', () {
      final updated = insertChangelogEntry(
        changelog,
        version: '1.3.0',
        date: '2026-08-06',
        changes: ['New change'],
      );

      expect(
        updated,
        '# Changelog\n'
        '\n'
        'Preamble.\n'
        '\n'
        '## 1.3.0 - 2026-08-06\n'
        '\n'
        '- New change\n'
        '\n'
        '## 1.2.3 - 2026-08-01\n'
        '\n'
        '- Old change\n',
      );
    });

    test('変更点は箇条書きで並ぶ', () {
      final updated = insertChangelogEntry(
        changelog,
        version: '1.3.0',
        date: '2026-08-06',
        changes: ['First', 'Second'],
      );

      expect(updated, contains('- First\n- Second\n'));
    });

    test('見出しがまだないときは末尾に追加する', () {
      final updated = insertChangelogEntry(
        '# Changelog\n',
        version: '1.0.0',
        date: '2026-08-06',
        changes: ['First release'],
      );

      expect(
        updated,
        '# Changelog\n'
        '\n'
        '## 1.0.0 - 2026-08-06\n'
        '\n'
        '- First release\n',
      );
    });

    test('変更点が空のときは例外を投げる', () {
      expect(
        () => insertChangelogEntry(
          changelog,
          version: '1.3.0',
          date: '2026-08-06',
          changes: const [],
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('parseBumpLevel', () {
    test('レベル名を対応する値に変換する', () {
      expect(parseBumpLevel('major'), VersionBumpLevel.major);
      expect(parseBumpLevel('minor'), VersionBumpLevel.minor);
      expect(parseBumpLevel('patch'), VersionBumpLevel.patch);
    });

    test('未知のレベル名ではnullを返す', () {
      expect(parseBumpLevel('build'), isNull);
    });
  });
}
