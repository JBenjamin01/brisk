import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The Brisk mark: a steering wheel whose top spoke is the power symbol.
///
/// Painted on the same 108-unit grid as the Android adaptive icon
/// (`res/drawable/ic_launcher_foreground.xml`), so at the same size it lines
/// up exactly with the native splash screen.
class BriskMark extends StatelessWidget {
  const new({super.key, this.size = 108, this.color = const Color(0xFFFFFFFF)});

  /// Side of the square the 108-unit grid is scaled to.
  final double size;

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _BriskMarkPainter(color)),
  );
}

class _BriskMarkPainter extends CustomPainter {
  new(this.color);

  final Color color;

  static double _rad(double degrees) => degrees * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 108);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round;
    const hub = Offset(54, 56);

    // Wheel rim, open at the top like the power symbol.
    canvas
      ..drawArc(
        Rect.fromCircle(center: hub, radius: 22),
        _rad(-62),
        _rad(304),
        false,
        paint,
      )
      // Power bar, which doubles as the top spoke.
      ..drawLine(const Offset(54, 30), const Offset(54, 50), paint)
      // Side spokes.
      ..drawLine(const Offset(48.2, 57.6), const Offset(32.6, 61), paint)
      ..drawLine(const Offset(59.8, 57.6), const Offset(75.4, 61), paint)
      ..drawCircle(hub, 6, paint);
  }

  @override
  bool shouldRepaint(_BriskMarkPainter oldDelegate) =>
      oldDelegate.color != color;
}
