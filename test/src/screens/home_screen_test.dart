// Tests for the home screen (directory and image selection)
//
// Under test: HomeScreen
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/controllers/home_controller.dart';
import 'package:kosai/src/controllers/theme_controller.dart';
import 'package:kosai/src/screens/home_screen.dart';
import 'package:kosai/src/screens/settings_screen.dart';
import 'package:kosai/src/screens/slideshow_screen.dart';
import 'package:kosai/src/services/directory_picker.dart';
import 'package:kosai/src/services/image_directory_service.dart';
import 'package:kosai/src/services/media_permission_service.dart';
import 'package:kosai/src/services/screen_awake_service.dart';
import 'package:kosai/src/services/settings_repository.dart';

import '../../helpers/in_memory_key_value_store.dart';

class StubDirectoryPicker implements DirectoryPicker {
  StubDirectoryPicker(this.result);

  final String? result;

  @override
  Future<String?> pickDirectory() async => result;
}

class StubMediaPermissionService implements MediaPermissionService {
  StubMediaPermissionService({this.granted = true});

  final bool granted;

  @override
  Future<bool> ensurePhotoAccess() async => granted;
}

class FakeImageDirectoryService implements ImageDirectoryService {
  FakeImageDirectoryService(this.images);

  final List<String> images;

  @override
  Future<List<String>> listImages(String directoryPath) async => images;
}

class FakeScreenAwakeService implements ScreenAwakeService {
  @override
  Future<void> enable() async {}

  @override
  Future<void> disable() async {}
}

Future<void> pumpHome(
  WidgetTester tester, {
  String? pickedPath = '/photos',
  bool permissionGranted = true,
  List<String> images = const ['/photos/a.jpg', '/photos/b.jpg'],
}) async {
  final controller = HomeController(
    directoryPicker: StubDirectoryPicker(pickedPath),
    permissionService: StubMediaPermissionService(granted: permissionGranted),
    imageDirectoryService: FakeImageDirectoryService(images),
  );
  final repository = SettingsRepository(InMemoryKeyValueStore());
  await tester.pumpWidget(
    MaterialApp(
      home: HomeScreen(
        controller: controller,
        settingsRepository: repository,
        themeController: ThemeController(repository),
        screenAwakeService: FakeScreenAwakeService(),
      ),
    ),
  );
}

void main() {
  group('HomeScreen 初期表示', () {
    testWidgets('ディレクトリ選択ボタンが表示される', (tester) async {
      await pumpHome(tester);

      expect(find.byKey(HomeScreen.pickDirectoryButtonKey), findsOneWidget);
    });

    testWidgets('スライドショー開始ボタンは無効になっている', (tester) async {
      await pumpHome(tester);

      final button = tester.widget<FilledButton>(
        find.byKey(HomeScreen.startButtonKey),
      );
      expect(button.onPressed, isNull);
    });
  });

  group('HomeScreen ディレクトリ選択', () {
    testWidgets('選択したディレクトリのパスが表示される', (tester) async {
      await pumpHome(tester);

      await tester.tap(find.byKey(HomeScreen.pickDirectoryButtonKey));
      await tester.pumpAndSettle();

      expect(find.text('/photos'), findsOneWidget);
    });

    testWidgets('画像が無いディレクトリではメッセージが表示される', (tester) async {
      await pumpHome(tester, images: const []);

      await tester.tap(find.byKey(HomeScreen.pickDirectoryButtonKey));
      await tester.pumpAndSettle();

      expect(find.text('画像が見つかりません'), findsOneWidget);
    });

    testWidgets('権限が拒否されるとメッセージが表示される', (tester) async {
      await pumpHome(tester, permissionGranted: false);

      await tester.tap(find.byKey(HomeScreen.pickDirectoryButtonKey));
      await tester.pumpAndSettle();

      expect(find.textContaining('権限'), findsOneWidget);
    });
  });

  group('HomeScreen 画像選択とスライドショー開始', () {
    testWidgets('画像を読み込むと開始ボタンが有効になる', (tester) async {
      await pumpHome(tester);
      await tester.tap(find.byKey(HomeScreen.pickDirectoryButtonKey));
      await tester.pumpAndSettle();

      final button = tester.widget<FilledButton>(
        find.byKey(HomeScreen.startButtonKey),
      );
      expect(button.onPressed, isNotNull);
    });

    testWidgets('全解除すると開始ボタンが無効になる', (tester) async {
      await pumpHome(tester);
      await tester.tap(find.byKey(HomeScreen.pickDirectoryButtonKey));
      await tester.pumpAndSettle();

      await tester.tap(find.text('全解除'));
      await tester.pumpAndSettle();

      final button = tester.widget<FilledButton>(
        find.byKey(HomeScreen.startButtonKey),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('開始ボタンでスライドショー画面に遷移する', (tester) async {
      await pumpHome(tester);
      await tester.tap(find.byKey(HomeScreen.pickDirectoryButtonKey));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(HomeScreen.startButtonKey));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(SlideshowScreen), findsOneWidget);

      // Dispose the screen to release pending timers
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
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
