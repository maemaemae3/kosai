// Tests for the home screen (preset list management)
//
// Under test: HomeScreen
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/controllers/preset_list_controller.dart';
import 'package:kosai/src/controllers/theme_controller.dart';
import 'package:kosai/src/models/slideshow_preset.dart';
import 'package:kosai/src/screens/home_screen.dart';
import 'package:kosai/src/screens/preset_detail_screen.dart';
import 'package:kosai/src/screens/settings_screen.dart';
import 'package:kosai/src/screens/slideshow_screen.dart';
import 'package:kosai/src/services/preset_image_resolver.dart';
import 'package:kosai/src/services/presets_repository.dart';
import 'package:kosai/src/services/screen_awake_service.dart';
import 'package:kosai/src/services/settings_repository.dart';

import '../../helpers/in_memory_key_value_store.dart';
import '../../helpers/preset_stubs.dart';

class FakeScreenAwakeService implements ScreenAwakeService {
  @override
  Future<void> enable() async {}

  @override
  Future<void> disable() async {}
}

Future<void> pumpHome(
  WidgetTester tester, {
  List<SlideshowPreset> presets = const [],
  String? importResult,
  Map<String, List<String>>? imagesByPath,
  PresetsRepository? presetsRepository,
}) async {
  final repository = presetsRepository ?? PresetsRepository(InMemoryKeyValueStore());
  await repository.saveAll(presets);
  final controller = PresetListController(
    repository: repository,
    transferService: StubPresetTransferService(importResult: importResult),
  );
  await controller.load();
  final settingsRepository = SettingsRepository(InMemoryKeyValueStore());
  await tester.pumpWidget(
    MaterialApp(
      home: HomeScreen(
        controller: controller,
        settingsRepository: settingsRepository,
        presetsRepository: repository,
        themeController: ThemeController(settingsRepository),
        resolver: PresetImageResolver(
          FakeImageDirectoryService(imagesByPath ?? const {}),
        ),
        screenAwakeService: FakeScreenAwakeService(),
      ),
    ),
  );
}

void main() {
  group('HomeScreen 初期表示', () {
    testWidgets('プリセットが無い場合は空状態が表示される', (tester) async {
      await pumpHome(tester);

      expect(find.text('プリセットがありません'), findsOneWidget);
    });

    testWidgets('プリセットがあるとカードが表示される', (tester) async {
      await pumpHome(
        tester,
        presets: [SlideshowPreset(id: '1', name: '旅行')],
      );

      expect(find.text('旅行'), findsOneWidget);
    });
  });

  group('HomeScreen プリセットの作成', () {
    testWidgets('空の名前ではOKボタンが無効', (tester) async {
      await pumpHome(tester);

      await tester.tap(find.byKey(HomeScreen.newPresetFabKey));
      await tester.pumpAndSettle();

      final button = tester.widget<FilledButton>(
        find.byKey(HomeScreen.createNameApplyKey),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('名前を入力して作成すると詳細画面へ遷移する', (tester) async {
      await pumpHome(tester);

      await tester.tap(find.byKey(HomeScreen.newPresetFabKey));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(HomeScreen.createNameFieldKey),
        '旅行',
      );
      await tester.pump();
      await tester.tap(find.byKey(HomeScreen.createNameApplyKey));
      await tester.pumpAndSettle();

      expect(find.byType(PresetDetailScreen), findsOneWidget);
    });
  });

  group('HomeScreen プリセットの選択', () {
    testWidgets('カードをタップすると詳細画面へ遷移する', (tester) async {
      await pumpHome(
        tester,
        presets: [SlideshowPreset(id: '1', name: '旅行')],
      );

      await tester.tap(find.text('旅行'));
      await tester.pumpAndSettle();

      expect(find.byType(PresetDetailScreen), findsOneWidget);
    });

    testWidgets('長押しで選択モードになり削除できる', (tester) async {
      await pumpHome(
        tester,
        presets: [SlideshowPreset(id: '1', name: '旅行')],
      );

      await tester.longPress(find.text('旅行'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(HomeScreen.deleteSelectedButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(HomeScreen.deleteSelectedConfirmKey));
      await tester.pumpAndSettle();

      expect(find.text('旅行'), findsNothing);
    });
  });

  group('HomeScreen スライドショー再生', () {
    testWidgets('再生ボタンでスライドショー画面へ遷移する', (tester) async {
      await pumpHome(
        tester,
        presets: [
          SlideshowPreset(
            id: '1',
            name: '旅行',
            items: [PresetItem(type: PresetItemType.image, path: '/img/a.jpg')],
          ),
        ],
      );

      await tester.tap(find.byKey(HomeScreen.presetPlayButtonKey('1')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(SlideshowScreen), findsOneWidget);

      // Dispose the screen to release pending timers
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('解決結果が0枚の場合はスナックバーが表示される', (tester) async {
      await pumpHome(
        tester,
        presets: [SlideshowPreset(id: '1', name: '旅行')],
      );

      await tester.tap(find.byKey(HomeScreen.presetPlayButtonKey('1')));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.byType(SlideshowScreen), findsNothing);
    });

    testWidgets('スライドショー中に画像を削除するとカードの件数に反映される', (tester) async {
      final presetsRepository = PresetsRepository(InMemoryKeyValueStore());
      await pumpHome(
        tester,
        presets: [
          SlideshowPreset(
            id: '1',
            name: '旅行',
            items: [PresetItem(type: PresetItemType.image, path: '/img/a.jpg')],
          ),
        ],
        presetsRepository: presetsRepository,
      );

      await tester.tap(find.byKey(HomeScreen.presetPlayButtonKey('1')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SlideshowScreen), findsOneWidget);

      await tester.tap(find.byKey(SlideshowScreen.gestureKey));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();
      await tester.tap(find.text('削除'));
      await tester.pumpAndSettle();

      expect(find.byType(SlideshowScreen), findsNothing);
      expect(find.text('0件'), findsOneWidget);
    });
  });

  group('HomeScreen 表示切替', () {
    testWidgets('表示切替ボタンでリスト表示になる', (tester) async {
      await pumpHome(
        tester,
        presets: [SlideshowPreset(id: '1', name: '旅行')],
      );
      expect(find.byType(GridView), findsOneWidget);

      await tester.tap(find.byKey(HomeScreen.viewModeButtonKey));
      await tester.pumpAndSettle();

      expect(find.byType(ListView), findsOneWidget);
      expect(find.byType(GridView), findsNothing);
    });

    // The color the play arrow is actually painted in: its own color when set,
    // otherwise the surrounding IconTheme's
    Color playIconColorOf(WidgetTester tester, String id) {
      final iconFinder = find.descendant(
        of: find.byKey(HomeScreen.presetPlayButtonKey(id)),
        matching: find.byIcon(Icons.play_arrow),
      );
      final icon = tester.widget<Icon>(iconFinder);
      return icon.color ?? IconTheme.of(tester.element(iconFinder)).color!;
    }

    testWidgets('タイル表示の再生ボタンのアイコンは塗りに合う配色になる', (tester) async {
      await pumpHome(
        tester,
        presets: [SlideshowPreset(id: '1', name: '旅行')],
      );

      final context = tester.element(find.byType(GridView));
      expect(
        playIconColorOf(tester, '1'),
        Theme.of(context).colorScheme.onPrimary,
      );
    });

    testWidgets('リスト表示の再生ボタンのアイコンも同じ配色になる', (tester) async {
      await pumpHome(
        tester,
        presets: [SlideshowPreset(id: '1', name: '旅行')],
      );

      await tester.tap(find.byKey(HomeScreen.viewModeButtonKey));
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(ListView));
      expect(
        playIconColorOf(tester, '1'),
        Theme.of(context).colorScheme.onPrimary,
      );
    });
  });

  group('HomeScreen インポート', () {
    testWidgets('インポートメニューからプリセットを取り込める', (tester) async {
      final exported = encodePresetExport([
        SlideshowPreset(id: 'old', name: 'インポート'),
      ]);
      await pumpHome(tester, importResult: exported);

      await tester.tap(find.byKey(HomeScreen.importMenuButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(HomeScreen.importMenuItemKey));
      await tester.pumpAndSettle();

      expect(find.text('インポート'), findsOneWidget);
    });
  });

  group('HomeScreen 設定への導線', () {
    testWidgets('設定アイコンで設定画面に遷移する', (tester) async {
      await pumpHome(tester);

      await tester.tap(find.byKey(HomeScreen.settingsButtonKey));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsScreen), findsOneWidget);
    });
  });
}
