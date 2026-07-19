import 'package:flutter/material.dart';

import '../models/slideshow_settings.dart';

/// Maps [TransitionCurve] to Flutter animation curves.
///
/// The mapping lives in the widget layer to keep the model Flutter-independent.
extension TransitionCurveFlutter on TransitionCurve {
  Curve get flutterCurve => switch (this) {
        TransitionCurve.linear => Curves.linear,
        TransitionCurve.easeIn => Curves.easeIn,
        TransitionCurve.easeOut => Curves.easeOut,
        TransitionCurve.easeInOut => Curves.easeInOut,
        TransitionCurve.easeOutBack => Curves.easeOutBack,
      };
}

/// Small graph showing the shape of an easing curve.
///
/// The horizontal axis is time, the vertical axis is progress. Draws the curve from the
/// with dots at both ends.
class CurvePreview extends StatelessWidget {
  const CurvePreview({super.key, required this.curve, this.size = 40});

  /// The easing to display.
  final TransitionCurve curve;

  /// Length of one side (the graph is square).
  final double size;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return CustomPaint(
      size: Size.square(size),
      painter: _CurvePainter(
        curve: curve.flutterCurve,
        lineColor: colorScheme.primary,
        frameColor: colorScheme.outlineVariant,
      ),
    );
  }
}

class _CurvePainter extends CustomPainter {
  const _CurvePainter({
    required this.curve,
    required this.lineColor,
    required this.frameColor,
  });

  final Curve curve;
  final Color lineColor;
  final Color frameColor;

  /// Number of segments used to approximate the curve as a polyline.
  static const int _segments = 32;

  /// Margin ratio, reserved above and below, so overshoot (progress going outside 0-1)
  /// still fits within the frame.
  static const double _overshootMargin = 0.25;

  @override
  void paint(Canvas canvas, Size size) {
    // Transform so progress 0 sits near the bottom and 1 near the top
    final usableHeight = size.height / (1 + _overshootMargin * 2);
    Offset pointAt(double t) => Offset(
          t * size.width,
          size.height - (curve.transform(t) + _overshootMargin) * usableHeight,
        );

    final framePaint = Paint()
      ..style = .stroke
      ..strokeWidth = 1
      ..color = frameColor;
    canvas.drawRect(Offset.zero & size, framePaint);

    final path = Path()..moveTo(pointAt(0).dx, pointAt(0).dy);
    for (var i = 1; i <= _segments; i++) {
      final point = pointAt(i / _segments);
      path.lineTo(point.dx, point.dy);
    }
    final linePaint = Paint()
      ..style = .stroke
      ..strokeWidth = 1.5
      ..color = lineColor;
    canvas.drawPath(path, linePaint);

    final pointPaint = Paint()..color = lineColor;
    canvas.drawCircle(pointAt(0), 2.5, pointPaint);
    canvas.drawCircle(pointAt(1), 2.5, pointPaint);
  }

  @override
  bool shouldRepaint(_CurvePainter oldDelegate) =>
      oldDelegate.curve != curve ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.frameColor != frameColor;
}
