// Smoke tests for the whole app
//
// Under test: KosaiApp
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/main.dart';
import 'package:kosai/src/screens/home_screen.dart';

void main() {
  testWidgets('起動するとディレクトリ選択画面が表示される', (tester) async {
    await tester.pumpWidget(KosaiApp());

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byKey(HomeScreen.pickDirectoryButtonKey), findsOneWidget);
  });
}
