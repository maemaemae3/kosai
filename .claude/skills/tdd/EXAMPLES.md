# TDD Examples - 具体的なテストパターン例（Dart / flutter_test）

## Example 1: 計算ロジックのTDD

### 要件

税込価格を計算する関数を実装する。

### Step 1: テストリスト作成

```markdown
□ 100円の商品は110円（税率10%）
□ 0円は0円
□ 小数点以下は切り捨て
□ 負の価格は例外
```

### Step 2: 最初のテスト（RED）

```dart
// test/tax_calculator_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/tax_calculator.dart';

void main() {
  group('calculateTaxIncludedPrice', () {
    test('100円の商品は110円', () {
      // Arrange
      const price = 100;
      const taxRate = 0.1;

      // Act
      final result = calculateTaxIncludedPrice(price, taxRate);

      // Assert
      expect(result, 110);
    });
  });
}
```

テスト実行（`flutter test test/tax_calculator_test.dart`） → 失敗（関数が存在しない）

### Step 3: 最小実装（GREEN）

```dart
// lib/src/tax_calculator.dart
int calculateTaxIncludedPrice(int price, double taxRate) {
  return 110; // 仮実装
}
```

テスト実行 → 成功

### Step 4: 次のテストを追加

```dart
test('0円は0円', () {
  final result = calculateTaxIncludedPrice(0, 0.1);
  expect(result, 0);
});
```

テスト実行 → 失敗（110を返してしまう）

### Step 5: 一般化（GREEN）

```dart
int calculateTaxIncludedPrice(int price, double taxRate) {
  return (price * (1 + taxRate)).floor();
}
```

### Step 6: 境界値テスト追加

```dart
test('小数点以下は切り捨て', () {
  // 99 * 1.10 = 108.9 → 108
  final result = calculateTaxIncludedPrice(99, 0.1);
  expect(result, 108);
});

test('負の価格で例外', () {
  expect(
    () => calculateTaxIncludedPrice(-100, 0.1),
    throwsA(
      isA<ArgumentError>().having(
        (e) => e.message,
        'message',
        contains('価格は0以上'),
      ),
    ),
  );
});
```

### 最終実装

```dart
/// 税込価格を計算する（小数点以下切り捨て）
int calculateTaxIncludedPrice(int price, double taxRate) {
  if (price < 0) {
    throw ArgumentError.value(price, 'price', '価格は0以上である必要があります');
  }
  return (price * (1 + taxRate)).floor();
}
```

---

## Example 2: クラスのTDD

### 要件

カウンターを実装する。

### テストリスト

```markdown
□ 初期値は0
□ incrementで1増える
□ decrementで1減る
□ 0未満にはならない（decrementで例外）
□ resetで0に戻る
```

### テストコード

```dart
// test/counter_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/counter.dart';

void main() {
  group('Counter', () {
    test('初期値は0', () {
      final counter = Counter();
      expect(counter.value, 0);
    });

    test('incrementで1増える', () {
      // Arrange
      final counter = Counter();

      // Act
      counter.increment();

      // Assert
      expect(counter.value, 1);
    });

    test('複数回incrementで正しく増える', () {
      final counter = Counter();
      counter.increment();
      counter.increment();
      counter.increment();
      expect(counter.value, 3);
    });

    test('decrementで1減る', () {
      final counter = Counter();
      counter.increment();
      counter.increment();

      counter.decrement();

      expect(counter.value, 1);
    });

    test('0からdecrementで例外', () {
      final counter = Counter();
      expect(counter.decrement, throwsStateError);
    });

    test('resetで0に戻る', () {
      final counter = Counter();
      counter.increment();
      counter.increment();

      counter.reset();

      expect(counter.value, 0);
    });
  });
}
```

### 実装

```dart
// lib/src/counter.dart
/// シンプルなカウンター
class Counter {
  int _value = 0;

  int get value => _value;

  void increment() {
    _value += 1;
  }

  void decrement() {
    if (_value <= 0) {
      throw StateError('0未満にはできません');
    }
    _value -= 1;
  }

  void reset() {
    _value = 0;
  }
}
```

---

## Example 3: 外部依存のあるコードのTDD

### 要件

天気APIから気温を取得し、服装を提案する。

### テストリスト

```markdown
□ 25度以上は「Tシャツ」
□ 15度以上25度未満は「長袖」
□ 15度未満は「コート」
□ API失敗時は「取得できませんでした」
```

### テストコード（手書きテストダブル使用）

Dartでは抽象クラス（インターフェース）を `implements` した手書きのFake/Stubが
ライブラリなしで使える。外部境界の置き換えにはまずこれを検討する。

```dart
// test/clothing_advisor_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/clothing_advisor.dart';

class StubWeatherApi implements WeatherApi {
  StubWeatherApi(this._temperature);

  final double _temperature;

  @override
  Future<double> getTemperature() async => _temperature;
}

class FailingWeatherApi implements WeatherApi {
  @override
  Future<double> getTemperature() async => throw Exception('API error');
}

void main() {
  group('ClothingAdvisor', () {
    test('25度以上はTシャツ', () async {
      // Arrange
      final advisor = ClothingAdvisor(StubWeatherApi(28));

      // Act
      final result = await advisor.suggest();

      // Assert
      expect(result, 'Tシャツ');
    });

    test('15度以上25度未満は長袖', () async {
      final advisor = ClothingAdvisor(StubWeatherApi(20));
      expect(await advisor.suggest(), '長袖');
    });

    test('15度未満はコート', () async {
      final advisor = ClothingAdvisor(StubWeatherApi(10));
      expect(await advisor.suggest(), 'コート');
    });

    test('API失敗時のメッセージ', () async {
      final advisor = ClothingAdvisor(FailingWeatherApi());

      final result = await advisor.suggest();

      expect(result, '取得できませんでした');
    });

    // 境界値テスト
    test('ちょうど25度はTシャツ', () async {
      final advisor = ClothingAdvisor(StubWeatherApi(25));
      expect(await advisor.suggest(), 'Tシャツ');
    });

    test('ちょうど15度は長袖', () async {
      final advisor = ClothingAdvisor(StubWeatherApi(15));
      expect(await advisor.suggest(), '長袖');
    });
  });
}
```

### 実装

```dart
// lib/src/clothing_advisor.dart
abstract interface class WeatherApi {
  Future<double> getTemperature();
}

/// 天気に基づいた服装アドバイザー
class ClothingAdvisor {
  ClothingAdvisor(this._api);

  final WeatherApi _api;

  Future<String> suggest() async {
    final double temp;
    try {
      temp = await _api.getTemperature();
    } on Exception {
      return '取得できませんでした';
    }

    if (temp >= 25) return 'Tシャツ';
    if (temp >= 15) return '長袖';
    return 'コート';
  }
}
```

---

## Example 4: WidgetのTDD

### 要件

気温を渡すと服装の提案を表示するWidgetを実装する。

### テストコード（`testWidgets`）

```dart
// test/clothing_suggestion_card_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/clothing_suggestion_card.dart';

void main() {
  group('ClothingSuggestionCard', () {
    testWidgets('提案テキストが表示される', (tester) async {
      // Arrange & Act
      await tester.pumpWidget(
        const MaterialApp(
          home: ClothingSuggestionCard(suggestion: 'Tシャツ'),
        ),
      );

      // Assert
      expect(find.text('Tシャツ'), findsOneWidget);
    });

    testWidgets('タップでコールバックが呼ばれる', (tester) async {
      // Arrange
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: ClothingSuggestionCard(
            suggestion: 'コート',
            onTap: () => tapped = true,
          ),
        ),
      );

      // Act
      await tester.tap(find.byType(ClothingSuggestionCard));
      await tester.pump();

      // Assert
      expect(tapped, isTrue);
    });
  });
}
```

**Widgetテストのポイント:**

- `MaterialApp`（または `Directionality`）でラップしないと多くのWidgetは描画できない
- 状態変化後は `tester.pump()`、アニメーション完了待ちは `tester.pumpAndSettle()`
- 検索は `find.text` / `find.byType` / `find.byKey` を振る舞いに近いものから選ぶ

---

## ポイントまとめ

1. **最小のテストから始める** - 最も単純なケースを最初に
2. **仮実装でもOK** - まずはハードコードでグリーンに
3. **三角測量** - 複数のテストで実装を一般化
4. **境界値を忘れない** - ちょうど25度、ちょうど15度など
5. **外部依存はテストダブル** - API・プラットフォームチャネル・ファイルI/Oは手書きFake/Stubで置き換える
6. **ロジックはWidgetから分離** - 純Dartのクラスに切り出せば高速な `test` で回せる
