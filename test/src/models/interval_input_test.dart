// Tests for the interval input helpers
//
// Under test: intervalPresets / parseIntervalSeconds / parseRandomRange
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/models/interval_input.dart';

void main() {
  group('intervalPresets', () {
    test('プリセットは5秒・10秒・30秒・1分・5分の5種類', () {
      expect(
        intervalPresets.map((preset) => preset.label),
        ['5秒', '10秒', '30秒', '1分', '5分'],
      );
    });

    test('1分は60秒・5分は300秒に対応する', () {
      expect(
        intervalPresets.map((preset) => preset.seconds),
        [5, 10, 30, 60, 300],
      );
    });
  });

  group('parseIntervalSeconds', () {
    // ========== Normal cases ==========

    test('数値文字列を秒数として解釈する', () {
      expect(parseIntervalSeconds('45'), 45);
    });

    // ========== Boundary values ==========

    test('最小値1を受け付ける', () {
      expect(parseIntervalSeconds('1'), 1);
    });

    test('最大値600を受け付ける', () {
      expect(parseIntervalSeconds('600'), 600);
    });

    test('0はnullを返す', () {
      expect(parseIntervalSeconds('0'), isNull);
    });

    test('601はnullを返す', () {
      expect(parseIntervalSeconds('601'), isNull);
    });

    // ========== Error cases ==========

    test('空文字はnullを返す', () {
      expect(parseIntervalSeconds(''), isNull);
    });

    test('数値でない文字列はnullを返す', () {
      expect(parseIntervalSeconds('abc'), isNull);
    });
  });

  group('parseRandomRange', () {
    // ========== Normal cases ==========

    test('最小と最大の組を解釈する', () {
      expect(parseRandomRange('3', '10'), (min: 3, max: 10));
    });

    test('最小と最大が等しくても有効', () {
      expect(parseRandomRange('5', '5'), (min: 5, max: 5));
    });

    // ========== Error cases ==========

    test('最小が最大を超えるとnullを返す', () {
      expect(parseRandomRange('10', '3'), isNull);
    });

    test('最小が不正ならnullを返す', () {
      expect(parseRandomRange('abc', '10'), isNull);
    });

    test('最大が不正ならnullを返す', () {
      expect(parseRandomRange('3', ''), isNull);
    });

    test('範囲外の値を含むとnullを返す', () {
      expect(parseRandomRange('3', '601'), isNull);
    });
  });
}
