// Tests for the preset detail screen (item management)
//
// Under test: PresetDetailScreen
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/controllers/theme_controller.dart';
import 'package:kosai/src/models/slideshow_preset.dart';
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

Future<void> pumpDetail(
  WidgetTester tester, {
  SlideshowPreset? preset,
  String? pickedDirectory = '/photos',
  List<String>? pickedImages,
  bool permissionGranted = true,
  Map<String, List<String>>? imagesByPath,
  StubPresetTransferService? transferService,
  SpyImageCopyService? copyService,
  PresetsRepository? presetsRepository,
}) async {
  final settingsRepository = SettingsRepository(InMemoryKeyValueStore());
  final directoryService = FakeImageDirectoryService(imagesByPath ?? const {});
  await tester.pumpWidget(
    MaterialApp(
      home: PresetDetailScreen(
        preset: preset ?? SlideshowPreset(id: '1', name: '旅行'),
        presetsRepository:
            presetsRepository ?? PresetsRepository(InMemoryKeyValueStore()),
        settingsRepository: settingsRepository,
        themeController: ThemeController(settingsRepository),
        directoryPicker: StubDirectoryPicker(pickedDirectory),
        imageDirectoryService: directoryService,
        imageFilePicker: StubImageFilePicker(pickedImages ?? const ['/img/a.jpg']),
        permissionService: StubMediaPermissionService(granted: permissionGranted),
        resolver: PresetImageResolver(directoryService),
        transferService: transferService ?? StubPresetTransferService(),
        copyService: copyService ?? SpyImageCopyService(),
        screenAwakeService: FakeScreenAwakeService(),
      ),
    ),
  );
}

void main() {
  group('PresetDetailScreen 初期表示', () {
    testWidgets('項目が無い場合は空状態が表示され開始ボタンは無効', (tester) async {
      await pumpDetail(tester);

      expect(find.text('旅行'), findsOneWidget);
      final button = tester.widget<FilledButton>(
        find.byKey(PresetDetailScreen.startButtonKey),
      );
      expect(button.onPressed, isNull);
    });
  });

  group('PresetDetailScreen 項目の追加', () {
    testWidgets('FABをタップするとディレクトリ追加と画像追加の選択肢が表示される', (tester) async {
      await pumpDetail(tester);

      await tester.tap(find.byKey(PresetDetailScreen.addItemFabKey));
      await tester.pumpAndSettle();

      expect(find.byKey(PresetDetailScreen.addDirectoryOptionKey), findsOneWidget);
      expect(find.byKey(PresetDetailScreen.addImagesOptionKey), findsOneWidget);
    });

    testWidgets('ディレクトリを追加すると中の画像が一覧に表示される', (tester) async {
      await pumpDetail(
        tester,
        imagesByPath: const {
          '/photos': ['/photos/a.jpg', '/photos/b.jpg'],
        },
      );

      await tester.tap(find.byKey(PresetDetailScreen.addItemFabKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(PresetDetailScreen.addDirectoryOptionKey));
      await tester.pumpAndSettle();

      expect(
        find.byKey(
          PresetDetailScreen.itemTileKey(
            PresetItem(type: PresetItemType.image, path: '/photos/a.jpg'),
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          PresetDetailScreen.itemTileKey(
            PresetItem(type: PresetItemType.image, path: '/photos/b.jpg'),
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('画像を追加すると一覧に表示される', (tester) async {
      await pumpDetail(tester, pickedImages: const ['/img/a.jpg', '/img/b.jpg']);

      await tester.tap(find.byKey(PresetDetailScreen.addItemFabKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(PresetDetailScreen.addImagesOptionKey));
      await tester.pumpAndSettle();

      expect(
        find.byKey(
          PresetDetailScreen.itemTileKey(
            PresetItem(type: PresetItemType.image, path: '/img/a.jpg'),
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          PresetDetailScreen.itemTileKey(
            PresetItem(type: PresetItemType.image, path: '/img/b.jpg'),
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('権限が拒否されている場合は警告文が表示される', (tester) async {
      await pumpDetail(tester, permissionGranted: false);

      await tester.tap(find.byKey(PresetDetailScreen.addItemFabKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(PresetDetailScreen.addDirectoryOptionKey));
      await tester.pumpAndSettle();

      expect(find.textContaining('権限'), findsOneWidget);
    });
  });

  group('PresetDetailScreen 項目の選択と削除', () {
    testWidgets('長押しで選択モードになり削除できる', (tester) async {
      await pumpDetail(tester, pickedImages: const ['/img/a.jpg']);
      await tester.tap(find.byKey(PresetDetailScreen.addItemFabKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(PresetDetailScreen.addImagesOptionKey));
      await tester.pumpAndSettle();

      final itemKey = PresetDetailScreen.itemTileKey(
        PresetItem(type: PresetItemType.image, path: '/img/a.jpg'),
      );
      await tester.longPress(find.byKey(itemKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(PresetDetailScreen.removeSelectedButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(PresetDetailScreen.removeSelectedConfirmKey));
      await tester.pumpAndSettle();

      expect(find.byKey(itemKey), findsNothing);
    });
  });

  group('PresetDetailScreen 表示切替', () {
    testWidgets('デフォルトはタイル(グリッド)表示になっている', (tester) async {
      await pumpDetail(tester, pickedImages: const ['/img/a.jpg']);
      await tester.tap(find.byKey(PresetDetailScreen.addItemFabKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(PresetDetailScreen.addImagesOptionKey));
      await tester.pumpAndSettle();

      expect(find.byType(GridView), findsOneWidget);
      expect(find.byType(ListView), findsNothing);
    });

    testWidgets('表示切替ボタンでリスト表示になる', (tester) async {
      await pumpDetail(tester, pickedImages: const ['/img/a.jpg']);
      await tester.tap(find.byKey(PresetDetailScreen.addItemFabKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(PresetDetailScreen.addImagesOptionKey));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(PresetDetailScreen.viewModeButtonKey));
      await tester.pumpAndSettle();

      expect(find.byType(ListView), findsOneWidget);
      expect(find.byType(GridView), findsNothing);
      expect(find.text('/img/a.jpg'), findsOneWidget);
    });
  });

  group('PresetDetailScreen 名前の変更', () {
    testWidgets('名前を編集するとAppBarのタイトルが変わる', (tester) async {
      await pumpDetail(tester);

      await tester.tap(find.byKey(PresetDetailScreen.renameButtonKey));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(PresetDetailScreen.renameFieldKey),
        '旅行2',
      );
      await tester.tap(find.byKey(PresetDetailScreen.renameApplyKey));
      await tester.pumpAndSettle();

      expect(find.text('旅行2'), findsOneWidget);
      expect(find.text('旅行'), findsNothing);
    });
  });

  group('PresetDetailScreen エクスポート', () {
    testWidgets('エクスポートボタンをタップするとスナックバーが表示される', (tester) async {
      await pumpDetail(tester);

      await tester.tap(find.byKey(PresetDetailScreen.exportButtonKey));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
    });
  });

  group('PresetDetailScreen フォルダにコピー', () {
    SlideshowPreset presetWithDir() => SlideshowPreset(
          id: '1',
          name: '旅行',
          items: [PresetItem(type: PresetItemType.directory, path: '/photos')],
        );

    testWidgets('項目が無い場合はコピーボタンが無効', (tester) async {
      await pumpDetail(tester);

      final button = tester.widget<IconButton>(
        find.byKey(PresetDetailScreen.copyToFolderButtonKey),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('コピーボタンをタップするとフォルダ名の入力ダイアログが表示される', (tester) async {
      await pumpDetail(
        tester,
        preset: presetWithDir(),
        imagesByPath: const {
          '/photos': ['/photos/a.jpg'],
        },
      );

      await tester.tap(find.byKey(PresetDetailScreen.copyToFolderButtonKey));
      await tester.pumpAndSettle();

      expect(find.byKey(PresetDetailScreen.copyFolderNameFieldKey),
          findsOneWidget);
    });

    testWidgets('コピー先を選ぶと解決した画像がコピーされスナックバーが表示される', (tester) async {
      final copyService = SpyImageCopyService(copiedCount: 1);
      await pumpDetail(
        tester,
        preset: presetWithDir(),
        pickedDirectory: '/dest',
        imagesByPath: const {
          '/photos': ['/photos/a.jpg'],
        },
        copyService: copyService,
      );

      await tester.tap(find.byKey(PresetDetailScreen.copyToFolderButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(PresetDetailScreen.copyFolderNameApplyKey));
      await tester.pumpAndSettle();

      expect(copyService.lastSourcePaths, ['/photos/a.jpg']);
      expect(copyService.lastDirectoryPath, '/dest');
      expect(find.text('1枚コピーしました'), findsOneWidget);
    });

    testWidgets('権限が拒否されている場合はコピーされず警告のスナックバーが出る', (tester) async {
      final copyService = SpyImageCopyService();
      await pumpDetail(
        tester,
        preset: presetWithDir(),
        permissionGranted: false,
        imagesByPath: const {
          '/photos': ['/photos/a.jpg'],
        },
        copyService: copyService,
      );

      await tester.tap(find.byKey(PresetDetailScreen.copyToFolderButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(PresetDetailScreen.copyFolderNameApplyKey));
      await tester.pumpAndSettle();

      expect(copyService.callCount, 0);
      expect(find.byType(SnackBar), findsOneWidget);
    });
  });

  group('PresetDetailScreen 設定への導線', () {
    testWidgets('設定アイコンで設定画面に遷移する', (tester) async {
      await pumpDetail(tester);

      await tester.tap(find.byKey(PresetDetailScreen.settingsButtonKey));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsScreen), findsOneWidget);
    });
  });

  group('PresetDetailScreen スライドショー開始', () {
    testWidgets('解決した画像とともにスライドショー画面へ遷移する', (tester) async {
      await pumpDetail(
        tester,
        preset: SlideshowPreset(
          id: '1',
          name: '旅行',
          items: [PresetItem(type: PresetItemType.directory, path: '/photos')],
        ),
        imagesByPath: const {
          '/photos': ['/photos/a.jpg'],
        },
      );

      await tester.tap(find.byKey(PresetDetailScreen.startButtonKey));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(SlideshowScreen), findsOneWidget);

      // Dispose the screen to release pending timers
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('解決結果が0枚の場合はスナックバーが表示される', (tester) async {
      await pumpDetail(
        tester,
        preset: SlideshowPreset(
          id: '1',
          name: '旅行',
          items: [PresetItem(type: PresetItemType.directory, path: '/photos')],
        ),
        imagesByPath: const {},
      );

      await tester.tap(find.byKey(PresetDetailScreen.startButtonKey));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.byType(SlideshowScreen), findsNothing);
    });

    testWidgets('画像をタップするとその画像からスライドショーが始まる', (tester) async {
      await pumpDetail(
        tester,
        preset: SlideshowPreset(
          id: '1',
          name: '旅行',
          items: [
            PresetItem(type: PresetItemType.image, path: '/img/a.jpg'),
            PresetItem(type: PresetItemType.image, path: '/img/b.jpg'),
            PresetItem(type: PresetItemType.image, path: '/img/c.jpg'),
          ],
        ),
      );

      await tester.tap(
        find.byKey(
          PresetDetailScreen.itemTileKey(
            PresetItem(type: PresetItemType.image, path: '/img/c.jpg'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(SlideshowScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('/img/c.jpg')), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('リスト表示でも画像をタップするとその画像から始まる', (tester) async {
      await pumpDetail(
        tester,
        preset: SlideshowPreset(
          id: '1',
          name: '旅行',
          items: [
            PresetItem(type: PresetItemType.image, path: '/img/a.jpg'),
            PresetItem(type: PresetItemType.image, path: '/img/b.jpg'),
          ],
        ),
      );
      await tester.tap(find.byKey(PresetDetailScreen.viewModeButtonKey));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(
          PresetDetailScreen.itemTileKey(
            PresetItem(type: PresetItemType.image, path: '/img/b.jpg'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byKey(const ValueKey('/img/b.jpg')), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('ディレクトリ内の画像も展開後の位置から始まる', (tester) async {
      await pumpDetail(
        tester,
        preset: SlideshowPreset(
          id: '1',
          name: '旅行',
          items: [
            PresetItem(type: PresetItemType.directory, path: '/photos'),
            PresetItem(type: PresetItemType.image, path: '/img/z.jpg'),
          ],
        ),
        imagesByPath: const {
          '/photos': ['/photos/a.jpg', '/photos/b.jpg'],
        },
      );

      await tester.tap(
        find.byKey(
          PresetDetailScreen.itemTileKey(
            PresetItem(type: PresetItemType.image, path: '/img/z.jpg'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byKey(const ValueKey('/img/z.jpg')), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('選択モード中は画像をタップしてもスライドショーは始まらない', (tester) async {
      await pumpDetail(
        tester,
        preset: SlideshowPreset(
          id: '1',
          name: '旅行',
          items: [
            PresetItem(type: PresetItemType.image, path: '/img/a.jpg'),
            PresetItem(type: PresetItemType.image, path: '/img/b.jpg'),
          ],
        ),
      );
      await tester.longPress(
        find.byKey(
          PresetDetailScreen.itemTileKey(
            PresetItem(type: PresetItemType.image, path: '/img/a.jpg'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(
          PresetDetailScreen.itemTileKey(
            PresetItem(type: PresetItemType.image, path: '/img/b.jpg'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SlideshowScreen), findsNothing);
      expect(find.text('2件選択'), findsOneWidget);
    });

    testWidgets('ディレクトリ項目をタップしてもスライドショーは始まらない', (tester) async {
      await pumpDetail(
        tester,
        preset: SlideshowPreset(
          id: '1',
          name: '旅行',
          items: [PresetItem(type: PresetItemType.directory, path: '/photos')],
        ),
        imagesByPath: const {
          '/photos': ['/photos/a.jpg'],
        },
      );

      await tester.tap(
        find.byKey(
          PresetDetailScreen.itemTileKey(
            PresetItem(type: PresetItemType.directory, path: '/photos'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SlideshowScreen), findsNothing);
    });

    testWidgets('スライドショー中に画像を削除すると詳細画面に戻ったときに一覧へ反映される', (tester) async {
      final presetsRepository = PresetsRepository(InMemoryKeyValueStore());
      final preset = SlideshowPreset(
        id: '1',
        name: '旅行',
        items: [PresetItem(type: PresetItemType.image, path: '/img/a.jpg')],
      );
      await presetsRepository.saveAll([preset]);
      await pumpDetail(
        tester,
        preset: preset,
        presetsRepository: presetsRepository,
      );

      await tester.tap(find.byKey(PresetDetailScreen.startButtonKey));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SlideshowScreen), findsOneWidget);

      await tester.tap(find.byKey(SlideshowScreen.gestureKey));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();
      await tester.tap(find.text('削除'));
      await tester.pumpAndSettle();

      // The last image was deleted, so the slideshow screen closes itself.
      expect(find.byType(SlideshowScreen), findsNothing);
      expect(find.text('項目がありません'), findsOneWidget);
    });
  });
}
