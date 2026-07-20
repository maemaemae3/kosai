// Tests for the preset view mode
//
// Under test: PresetViewMode
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/models/preset_view_mode.dart';

void main() {
  group('PresetViewMode', () {
    test('グリッド・リストの2種類がある', () {
      expect(PresetViewMode.values, hasLength(2));
    });
  });
}
