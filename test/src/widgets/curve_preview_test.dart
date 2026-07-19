// Tests for the easing curve preview
//
// Under test: CurvePreview / TransitionCurveFlutter
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosai/src/models/slideshow_settings.dart';
import 'package:kosai/src/widgets/curve_preview.dart';

void main() {
  group('TransitionCurveFlutter FlutterのCurveへの対応付け', () {
    test('リニアはCurves.linear', () {
      expect(TransitionCurve.linear.flutterCurve, Curves.linear);
    });

    test('加速はCurves.easeIn', () {
      expect(TransitionCurve.easeIn.flutterCurve, Curves.easeIn);
    });

    test('減速はCurves.easeOut', () {
      expect(TransitionCurve.easeOut.flutterCurve, Curves.easeOut);
    });

    test('緩急はCurves.easeInOut', () {
      expect(TransitionCurve.easeInOut.flutterCurve, Curves.easeInOut);
    });

    test('オーバーシュートはCurves.easeOutBack', () {
      expect(TransitionCurve.easeOutBack.flutterCurve, Curves.easeOutBack);
    });
  });

  group('CurvePreview 表示', () {
    testWidgets('カーブのグラフを描画する', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CurvePreview(curve: TransitionCurve.easeInOut),
          ),
        ),
      );

      expect(
        find.descendant(
          of: find.byType(CurvePreview),
          matching: find.byType(CustomPaint),
        ),
        findsOneWidget,
      );
    });

    testWidgets('オーバーシュートのような範囲外へ出るカーブも描画できる', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CurvePreview(curve: TransitionCurve.easeOutBack),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
