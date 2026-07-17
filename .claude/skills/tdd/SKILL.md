---
name: tdd-wada-style
description: t.wada流TDD（テスト駆動開発）。新機能実装、バグ修正、リファクタリング時に自動適用。Red-Green-Refactorサイクル、AAA構造、振る舞いテストの原則に従う。Dart/Flutter（flutter_test）でテストを書く、テストファーストで実装する、テストコードをレビューする際に使用。
---

# t.wada流 TDD（テスト駆動開発）

和田卓人氏のTDD哲学に基づき、高品質なテスト駆動開発を実践する。
このプロジェクトは **Flutter** で、テストは **flutter_test** を使用する（`flutter test` / 単一ファイルは `flutter test test/xxx_test.dart`）。

## Core Philosophy（中核思想）

> 「テストとは、動くことを証明するものではない。間違いを見つけるためのものだ。」
> — t.wada

### 3つの原則

1. **テストは設計行為** — テストを書くことで、使いやすいAPIを設計する
2. **テストは仕様書** — テストコードが最も正確なドキュメントである
3. **小さく回す** — Red → Green → Refactor を短いサイクルで繰り返す

## TDD Cycle（Red-Green-Refactor）

```
🔴 RED      → 失敗するテストを先に書く
     ↓
🟢 GREEN    → 最小限のコードでテストを通す
     ↓
🔵 REFACTOR → テストが通ったまま設計を改善
     ↓
   （繰り返し）
```

## Instructions

### Step 1: 要件を振る舞いで分解

実装前に「〜したとき、〜となる」形式でテストケースをリストアップする。

```markdown
テストケースリスト:
□ 空のリストを渡すと空のリストを返す
□ 1要素のリストはそのまま返す
□ 複数要素は昇順でソートされる
□ 負の数を含んでも正しくソートされる
```

最も単純なケースから始める。

### Step 2: テスト構造（AAA パターン）

すべてのテストは Arrange-Act-Assert の3フェーズで構成する。
テストファイルは `lib/` の構造をミラーして `test/` 配下に `*_test.dart` として置く
（例: `lib/src/target_class.dart` → `test/src/target_class_test.dart`）。

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/target_class.dart';

void main() {
  group('TargetClass', () {
    test('振る舞いを日本語で記述する', () {
      // Arrange（準備）
      final sut = TargetClass();
      final inputData = createTestData();

      // Act（実行）
      final result = sut.targetMethod(inputData);

      // Assert（検証）
      expect(result, expectedValue);
    });
  });
}
```

**ポイント:**

- `group`/`test` の文字列は日本語で振る舞いを明確に記述する
- 1テスト1アサーション（原則）
- 3つのブロックを空行で明確に分離
- Widgetの振る舞いをテストする場合は `test` の代わりに `testWidgets` を使う

### Step 3: 境界値と異常系

必ず以下をカバーする:

```dart
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('境界値テスト', () {
    test('空入力', () {
      expect(func([]), isEmpty);
    });

    test('単一要素', () {
      expect(func([1]), [1]);
    });

    test('最大値', () {
      expect(func([maxValue]), expected);
    });

    test('最大値プラス1で例外', () {
      expect(() => func([maxValue + 1]), throwsRangeError);
    });
  });

  group('異常系テスト', () {
    test('負の値で例外', () {
      expect(() => func([-1]), throwsArgumentError);
    });

    test('不正な入力で例外', () {
      expect(() => parse('not a number'), throwsFormatException);
    });
  });
}
```

### Step 4: Refactor（リファクタリング）

テストがグリーンの状態を維持しながら:

- 重複の除去
- 命名の改善
- 責務の分離

**ルール:** 振る舞いを変えずに構造を改善する

## Anti-Patterns（避けるべきパターン）

### ❌ 実装詳細のテスト

```dart
// Bad: 内部状態に依存（@visibleForTesting で内部を露出させるなど）
expect(obj.internalCache, {...});
expect(obj.callCount, 3);

// Good: 振る舞いをテスト
expect(obj.getResult(), expected);
```

### ❌ テスト間の依存

```dart
// Bad: 前のテストの状態に依存
void main() {
  final counter = Counter(); // 共有状態

  test('test1', () {
    counter.increment();
  });

  test('test2', () {
    expect(counter.value, 1); // test1に依存
  });
}

// Good: 各テストが独立
void main() {
  test('incrementで1増える', () {
    final counter = Counter();
    counter.increment();
    expect(counter.value, 1);
  });
}
```

### ❌ 過度なモック

```dart
// Bad: すべてをテストダブルに置き換える（何もテストしていない）
final sut = Service(FakeA(), FakeB(), FakeC(), FakeD());

// Good: 外部境界のみ置き換える（HTTP API・プラットフォームチャネル・ファイルI/Oなど）
final sut = Service(FakeApiClient());
```

### ❌ 巨大なテスト

```dart
// Bad: 1テストで複数の振る舞い
test('ユーザー登録', () {
  // 50行のテストコード...
  expect(user.email, ...);
  expect(user.createdAt, isNotNull);
  expect(emailSent, isTrue);
  expect(db.userCount, ...);
});

// Good: 1テスト1振る舞い
test('ユーザー登録でメールアドレスが保存される', () { ... });
test('ユーザー登録で確認メールが送信される', () { ... });
```

## Test Template

新しいテストファイルを作成する際のテンプレート（`test/` 配下に `*_test.dart` として置く）:

```dart
/// {モジュール名}のテスト
///
/// テスト対象: {クラス名/関数名}
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/target_class.dart';

void main() {
  group('TargetClass', () {
    // ========== 正常系 ==========

    test('基本的な使用方法', () {
      // Arrange
      final sut = TargetClass();

      // Act
      final result = sut.doSomething('input');

      // Assert
      expect(result, 'expected');
    });

    // ========== 境界値 ==========

    test('空入力を処理できる', () {
      final sut = TargetClass();
      final result = sut.doSomething('');
      expect(result, '');
    });

    test('最大長入力を処理できる', () {
      final sut = TargetClass();
      final result = sut.doSomething('x' * maxLength);
      expect(result.length, lessThanOrEqualTo(maxLength));
    });

    // ========== 異常系 ==========

    test('負の値を渡すとArgumentErrorが発生する', () {
      final sut = TargetClass();
      expect(() => sut.setCount(-1), throwsArgumentError);
    });

    test('不正な入力でFormatExceptionが発生する', () {
      final sut = TargetClass();
      expect(
        () => sut.doSomething('invalid'),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
```

## Checklist

実装完了時の確認項目:

- [ ] すべてのテストがパス（`flutter test`）
- [ ] 静的解析にエラーがない（`flutter analyze`）
- [ ] 各テストが独立して実行可能
- [ ] テスト名から振る舞いが理解できる
- [ ] AAA構造が明確
- [ ] 境界値がカバーされている
- [ ] 異常系がカバーされている
- [ ] 実装詳細ではなく振る舞いをテスト
- [ ] 過度なモックを使用していない

## References

追加のガイダンスは以下を参照:

- [EXAMPLES.md](EXAMPLES.md) - 具体的なテストパターン例
- [PATTERNS.md](PATTERNS.md) - よくあるテストパターン集
