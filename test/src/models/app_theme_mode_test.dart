// Tests for the app theme mode
//
// Under test: AppThemeMode
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/models/app_theme_mode.dart';

void main() {
  group('AppThemeMode', () {
    test('システム・ライト・ダークの3種類がある', () {
      expect(AppThemeMode.values, hasLength(3));
    });

    test('システムのラベルは「システム」', () {
      expect(AppThemeMode.system.label, 'システム');
    });

    test('ライトのラベルは「ライト」', () {
      expect(AppThemeMode.light.label, 'ライト');
    });

    test('ダークのラベルは「ダーク」', () {
      expect(AppThemeMode.dark.label, 'ダーク');
    });
  });
}
