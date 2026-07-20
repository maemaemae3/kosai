// Smoke tests for the whole app
//
// Under test: KosaiApp
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/main.dart';
import 'package:kosai/src/models/app_theme_mode.dart';
import 'package:kosai/src/screens/home_screen.dart';
import 'package:kosai/src/screens/settings_screen.dart';
import 'package:kosai/src/services/presets_repository.dart';
import 'package:kosai/src/services/settings_repository.dart';

import 'helpers/in_memory_key_value_store.dart';

void main() {
  testWidgets('起動するとプリセット一覧画面が表示される', (tester) async {
    await tester.pumpWidget(
      KosaiApp(
        settingsRepository: SettingsRepository(InMemoryKeyValueStore()),
        presetsRepository: PresetsRepository(InMemoryKeyValueStore()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byKey(HomeScreen.newPresetFabKey), findsOneWidget);
  });

  group('KosaiApp テーマ', () {
    testWidgets('未設定ならシステム設定に従う(テスト環境ではライト)', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());

      await tester.pumpWidget(
        KosaiApp(
          settingsRepository: repository,
          presetsRepository: PresetsRepository(InMemoryKeyValueStore()),
        ),
      );
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(HomeScreen));
      expect(Theme.of(context).brightness, Brightness.light);
    });

    testWidgets('ダーク設定で起動するとダークテーマで表示される', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await repository.saveThemeMode(AppThemeMode.dark);

      await tester.pumpWidget(
        KosaiApp(
          settingsRepository: repository,
          presetsRepository: PresetsRepository(InMemoryKeyValueStore()),
        ),
      );
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(HomeScreen));
      expect(Theme.of(context).brightness, Brightness.dark);
    });

    testWidgets('設定画面でダークを選ぶと即座にダークテーマになる', (tester) async {
      final repository = SettingsRepository(InMemoryKeyValueStore());
      await tester.pumpWidget(
        KosaiApp(
          settingsRepository: repository,
          presetsRepository: PresetsRepository(InMemoryKeyValueStore()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(HomeScreen.settingsButtonKey));
      await tester.pumpAndSettle();
      // With ListView(children:) the off-screen children are already built, so scrollUntilVisible
      // does not scroll; use ensureVisible to reliably bring the target on screen
      await tester.ensureVisible(find.text('高度な設定'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('高度な設定'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(SettingsScreen.themeModeSelectorKey),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('ダーク'));
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(SettingsScreen));
      expect(Theme.of(context).brightness, Brightness.dark);
    });
  });
}
