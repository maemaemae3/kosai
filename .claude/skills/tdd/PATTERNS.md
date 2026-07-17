# TDD Patterns - よくあるテストパターン集（Dart / flutter_test）

## Fixture Patterns（準備パターン）

### Setup/Teardown

```dart
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Database', () {
    late TestDatabase db;

    setUp(() {
      // 各テスト前に実行
      db = createTestDatabase();
    });

    tearDown(() {
      // 各テスト後に実行（クリーンアップ）
      db.cleanup();
    });

    test('insertできる', () {
      db.insert({'id': 1});
      expect(db.count(), 1);
    });
  });
}
```

### Shared Fixture（ヘルパー関数）

```dart
User createSampleUser() {
  return User(email: 'test@example.com', name: 'Test User', age: 25);
}

void main() {
  group('User', () {
    test('ユーザー名が取得できる', () {
      final user = createSampleUser();
      expect(user.name, 'Test User');
    });

    test('成人判定', () {
      final user = createSampleUser();
      expect(user.isAdult, isTrue);
    });
  });
}
```

### Factory Function

```dart
User createUser({String name = 'Test', int age = 20}) {
  return User(name: name, age: age);
}

void main() {
  group('User.isAdult', () {
    test('未成年', () {
      final user = createUser(age: 17);
      expect(user.isAdult, isFalse);
    });

    test('成人', () {
      final user = createUser(age: 20);
      expect(user.isAdult, isTrue);
    });
  });
}
```

---

## Assertion Patterns（検証パターン）

### 複数条件の検証

```dart
// Bad: 最初の失敗で後続のアサーションが実行されない
test('ユーザー作成', () {
  final user = createUser();
  expect(user.id, isNotNull);
  expect(user.createdAt, isNotNull);
  expect(user.status, UserStatus.active);
});

// Good: 1テスト1振る舞いに分割する
group('ユーザー作成', () {
  test('idが発行される', () {
    expect(createUser().id, isNotNull);
  });

  test('作成日時が設定される', () {
    expect(createUser().createdAt, isNotNull);
  });

  test('ステータスがactiveになる', () {
    expect(createUser().status, UserStatus.active);
  });
});
```

### カスタムアサーション（ヘルパー関数）

```dart
void expectValidEmail(String email) {
  final pattern = RegExp(r'^[\w.-]+@[\w.-]+\.\w+$');
  expect(email, matches(pattern), reason: '無効なメール形式: $email');
}

test('ユーザー登録でメールが設定される', () {
  final user = registerUser('test@example.com');
  expectValidEmail(user.email);
});
```

### 近似値の検証

```dart
test('浮動小数点の計算', () {
  final result = calculatePi();
  expect(result, closeTo(3.14159, 0.00001));
});

test('リストの近似値', () {
  final result = normalizeVector([3, 4]);
  expect(result[0], closeTo(0.6, 0.001));
  expect(result[1], closeTo(0.8, 0.001));
});
```

---

## Exception Patterns（例外パターン）

### 例外の型を検証

```dart
test('ゼロ除算で例外', () {
  expect(() => divide(10, 0), throwsA(isA<IntegerDivisionByZeroException>()));
});

// よく使う型にはショートカットがある:
// throwsArgumentError / throwsRangeError / throwsStateError /
// throwsFormatException / throwsUnsupportedError
```

### 例外メッセージを検証

```dart
test('無効な年齢でエラー', () {
  expect(
    () => validateAge(-1),
    throwsA(
      isA<ArgumentError>().having(
        (e) => e.message,
        'message',
        contains('年齢は0以上'),
      ),
    ),
  );
});
```

### 例外が発生しないことを検証

```dart
test('有効な入力で例外なし', () {
  expect(() => processData(validInput), returnsNormally);
});
```

---

## Test Double Patterns（テストダブルパターン）

Dartでは `implements` による手書きのFake/Stub/Spyがライブラリなしで書ける。
まず手書きを検討し、対象が多く煩雑になる場合のみ `mocktail` の導入を検討する。

### 戻り値のスタブ

```dart
class StubApiClient implements ApiClient {
  @override
  Future<ApiResponse> fetch(Request request) async =>
      ApiResponse(status: 'ok');
}

test('API成功時', () async {
  final service = MyService(StubApiClient());

  final result = await service.process();

  expect(result, 'success');
});
```

### 例外のスタブ

```dart
class FailingApiClient implements ApiClient {
  @override
  Future<ApiResponse> fetch(Request request) async =>
      throw TimeoutException('timeout');
}

test('API失敗時', () async {
  final service = MyService(FailingApiClient());

  final result = await service.process();

  expect(result, 'error');
});
```

### 呼び出しの検証（Spy）

```dart
class SpyApiClient implements ApiClient {
  final List<Request> requests = [];

  @override
  Future<ApiResponse> fetch(Request request) async {
    requests.add(request);
    return ApiResponse(status: 'ok');
  }
}

test('正しい引数でAPI呼び出し', () async {
  final spy = SpyApiClient();
  final service = MyService(spy);

  await service.fetchUser(123);

  expect(spy.requests, hasLength(1));
  expect(spy.requests.single.endpoint, '/users/123');
  expect(spy.requests.single.method, 'GET');
});
```

### プラットフォームチャネルのモック（Flutter固有の外部境界）

```dart
testWidgets('メソッドチャネルの呼び出しを差し替える', (tester) async {
  final log = <MethodCall>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('app/settings'),
    (call) async {
      log.add(call);
      return null;
    },
  );

  await openSettings();

  expect(log, hasLength(1));
  expect(log.single.method, 'openSettings');
});
```

---

## Parameterized Tests（パラメータ化テスト）

flutter_test に専用APIはないが、ループで `test()` を生成すれば同等になる。

### 複数入力パターン

```dart
void main() {
  const cases = [
    (input: 0, expected: 'zero'),
    (input: 1, expected: 'one'),
    (input: 2, expected: 'two'),
    (input: -1, expected: 'negative'),
  ];

  for (final c in cases) {
    test('numberToWord(${c.input}) は ${c.expected} を返す', () {
      expect(numberToWord(c.input), c.expected);
    });
  }
}
```

### 境界値テスト

```dart
const cases = [
  (age: 17, isAdult: false), // 境界値-1
  (age: 18, isAdult: true), // 境界値
  (age: 19, isAdult: true), // 境界値+1
  (age: 0, isAdult: false), // 最小値
  (age: 120, isAdult: true), // 最大値
];

for (final c in cases) {
  test('checkAdult(${c.age}) は ${c.isAdult} を返す', () {
    expect(checkAdult(c.age), c.isAdult);
  });
}
```

### 名前付きケース

```dart
const cases = [
  (name: '正常なメール', email: 'test@example.com', valid: true),
  (name: '@なし', email: 'invalid', valid: false),
  (name: 'ローカル部なし', email: '@example.com', valid: false),
  (name: 'ドメインなし', email: 'test@', valid: false),
];

for (final c in cases) {
  test(c.name, () {
    expect(validateEmail(c.email), c.valid);
  });
}
```

---

## Async Test Patterns（非同期テスト）

```dart
test('非同期データ取得', () async {
  final result = await fetchDataAsync();
  expect(result, isNotNull);
});

test('非同期タイムアウトで例外', () async {
  await expectLater(
    fetchWithTimeout(const Duration(milliseconds: 1)),
    throwsA(isA<TimeoutException>()),
  );
});

test('Streamの検証', () async {
  await expectLater(countStream(3), emitsInOrder([1, 2, 3, emitsDone]));
});
```

---

## Widget Test Patterns（Widgetテスト）

```dart
testWidgets('ボタンタップでカウントが増える', (tester) async {
  // Arrange
  await tester.pumpWidget(const MaterialApp(home: CounterPage()));

  // Act
  await tester.tap(find.byIcon(Icons.add));
  await tester.pump(); // 再描画を反映

  // Assert
  expect(find.text('1'), findsOneWidget);
});
```

**ポイント:**

- `pump()` は1フレーム進める、`pumpAndSettle()` はアニメーション完了まで進める
- Finderは振る舞いに近いもの（`find.text` > `find.byKey` > `find.byType`）を優先
- ロジックはWidgetから分離し、純Dartの `test` でカバーするのが基本。
  Widgetテストは「表示とインタラクション」の検証に絞る

---

## Test Organization（テスト構成）

### `group` によるグループ化

```dart
void main() {
  group('UserRegistration', () {
    group('正常系', () {
      test('有効なデータで登録成功', () {
        /* ... */
      });
      test('登録後に確認メール送信', () {
        /* ... */
      });
    });

    group('異常系', () {
      test('重複メールで失敗', () {
        /* ... */
      });
      test('無効なメール形式で失敗', () {
        /* ... */
      });
    });

    group('境界値', () {
      test('名前が最大長', () {
        /* ... */
      });
      test('名前が最大長プラス1で失敗', () {
        /* ... */
      });
    });
  });
}
```

### タグ・スキップによる分類

```dart
test('実行に時間がかかるテスト', () {
  /* ... */
}, tags: ['slow'], skip: '手動実行のみ');

// 実行時: flutter test --exclude-tags slow で除外、
//         flutter test --tags slow で対象のみ実行
// （タグは dart_test.yaml に宣言しておくと警告が出ない）
```

---

## チェックリスト

テスト作成時の確認項目:

- [ ] テスト名（`group`/`test`）が振る舞いを説明している
- [ ] AAA構造が明確
- [ ] 1テスト1アサーション（原則）
- [ ] 境界値をカバー
- [ ] 異常系をカバー
- [ ] 外部依存（API・プラットフォームチャネル・ファイルI/O）は適切にテストダブル化
- [ ] テスト間の依存がない
- [ ] ロジックは純Dartの `test`、表示・操作は `testWidgets` で分担
- [ ] 実行が高速（ユニットテストは100ms以内が理想）
