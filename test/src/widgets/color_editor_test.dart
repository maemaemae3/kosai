// Tests for the color editor (picker + RGB numeric input)
//
// Under test: ColorEditor
import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/widgets/color_editor.dart';

void main() {
  Future<List<Color>> pumpEditor(
    WidgetTester tester, {
    Color initialColor = const Color(0xFF000000),
  }) async {
    final changes = <Color>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ColorEditor(
              initialColor: initialColor,
              onColorChanged: changes.add,
            ),
          ),
        ),
      ),
    );
    return changes;
  }

  String fieldText(WidgetTester tester, Key key) =>
      tester.widget<TextField>(find.byKey(key)).controller!.text;

  group('ColorEditor 表示', () {
    testWidgets('R・G・Bの入力欄が表示される', (tester) async {
      await pumpEditor(tester);

      expect(find.byKey(ColorEditor.redFieldKey), findsOneWidget);
      expect(find.byKey(ColorEditor.greenFieldKey), findsOneWidget);
      expect(find.byKey(ColorEditor.blueFieldKey), findsOneWidget);
    });

    testWidgets('ピッカー組み込みの数値表示は表示されない', (tester) async {
      await pumpEditor(tester);

      // The read-only numeric display (with the RGB dropdown) is hidden;
      // only the editable text boxes are shown
      expect(find.byType(DropdownButton<ColorLabelType>), findsNothing);
    });

    testWidgets('初期色が各入力欄に反映される', (tester) async {
      await pumpEditor(tester, initialColor: const Color(0xFF123456));

      expect(fieldText(tester, ColorEditor.redFieldKey), '18');
      expect(fieldText(tester, ColorEditor.greenFieldKey), '52');
      expect(fieldText(tester, ColorEditor.blueFieldKey), '86');
    });
  });

  group('ColorEditor RGB入力', () {
    testWidgets('RGBを入力すると色の変更が通知される', (tester) async {
      final changes = await pumpEditor(tester);

      await tester.enterText(find.byKey(ColorEditor.redFieldKey), '18');
      await tester.enterText(find.byKey(ColorEditor.greenFieldKey), '52');
      await tester.enterText(find.byKey(ColorEditor.blueFieldKey), '86');
      await tester.pump();

      expect(changes.last, const Color(0xFF123456));
    });

    testWidgets('範囲外の値では色が変わらない', (tester) async {
      final changes = await pumpEditor(tester);

      await tester.enterText(find.byKey(ColorEditor.redFieldKey), '999');
      await tester.pump();

      expect(changes, isEmpty);
    });
  });
}
