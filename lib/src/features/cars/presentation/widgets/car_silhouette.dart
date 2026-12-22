import 'package:brisk/src/features/cars/domain/car_look.dart';
import 'package:material_ui/material_ui.dart';

/// Shade used to paint each [CarColor].
Color carPaint(CarColor color) => switch (color) {
  CarColor.white => const Color(0xFFF4F4F2),
  CarColor.silver => const Color(0xFFB9BEC4),
  CarColor.gray => const Color(0xFF6E747B),
  CarColor.black => const Color(0xFF26282B),
  CarColor.red => const Color(0xFFC8302C),
  CarColor.wine => const Color(0xFF7A1F2B),
  CarColor.orange => const Color(0xFFE8732C),
  CarColor.yellow => const Color(0xFFF2C230),
  CarColor.green => const Color(0xFF2F7D4F),
  CarColor.blue => const Color(0xFF2F6FD0),
  CarColor.navy => const Color(0xFF1F2F57),
  CarColor.beige => const Color(0xFFD9C7A3),
  CarColor.brown => const Color(0xFF6B4630),
};

/// Side view of a vehicle of [type] painted [color], facing right.
///
/// Drawn in a 2:1 box; give it a width and the height follows.
class CarSilhouette extends StatelessWidget {
  const new({
    required this.type,
    required this.color,
    this.width = 120,
    super.key,
  });

  final CarType type;
  final CarColor color;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: width / 2,
    child: CustomPaint(painter: _CarPainter(type, carPaint(color))),
  );
}

class _CarPainter extends CustomPainter {
  new(this.type, this.body);

  final CarType type;
  final Color body;

  static const _tire = Color(0xFF1E1F21);
  static const _rim = Color(0xFFC9CDD2);
  static const _glass = Color(0xFF2E3B47);
  static const _headlight = Color(0xFFFFE6A3);
  static const _taillight = Color(0xFFD7262B);

  @override
  void paint(Canvas canvas, Size size) {
    // Every shape is drawn in a 200 × 100 box, ground at y = 92.
    canvas.scale(size.width / 200, size.height / 100);
    final shape = _shapes[type]!;
    final outline = HSLColor.fromColor(body);
    final edge = outline
        .withLightness((outline.lightness - 0.18).clamp(0.08, 1.0))
        .toColor()
        .withValues(alpha: 0.85);

    // Soft ground shadow.
    canvas.drawOval(
      Rect.fromLTRB(shape.shadow.$1, 88, shape.shadow.$2, 96),
      Paint()..color = Colors.black.withValues(alpha: 0.12),
    );

    for (final (from, to, width, chrome) in shape.struts) {
      canvas.drawLine(
        from,
        to,
        Paint()
          ..color = chrome ? _rim : const Color(0xFF3A3D41)
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }
    for (final part in shape.mechanics?.call() ?? const <Path>[]) {
      canvas.drawPath(part, Paint()..color = const Color(0xFF4A4E54));
    }

    for (final wheel in shape.arches ? shape.wheels : const <Offset>[]) {
      // Dark arch behind each wheel.
      canvas.drawCircle(
        wheel,
        shape.wheelRadius + 2.5,
        Paint()..color = _tire.withValues(alpha: 0.85),
      );
    }

    final outlinePath = shape.body();
    canvas
      ..drawPath(outlinePath, Paint()..color = body)
      // Light from above: the lower half is a touch darker.
      ..save()
      ..clipPath(outlinePath)
      ..drawRect(
        Rect.fromLTRB(0, shape.beltLine, 200, 100),
        Paint()..color = Colors.black.withValues(alpha: 0.10),
      )
      ..restore()
      ..drawPath(
        outlinePath,
        Paint()
          ..color = edge
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeJoin = StrokeJoin.round,
      );

    for (final window in shape.windows()) {
      canvas
        ..drawPath(window, Paint()..color = _glass)
        ..save()
        ..clipPath(window)
        ..drawPath(
          Path()
            ..moveTo(0, 100)
            ..lineTo(60, 0)
            ..lineTo(80, 0)
            ..lineTo(20, 100)
            ..close()
            ..shift(Offset(window.getBounds().left, 0)),
          Paint()..color = Colors.white.withValues(alpha: 0.16),
        )
        ..restore();
    }

    for (final line in shape.lines) {
      canvas.drawLine(
        line.$1,
        line.$2,
        Paint()
          ..color = edge.withValues(alpha: 0.7)
          ..strokeWidth = 1.2,
      );
    }

    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(shape.headlight, const Radius.circular(2)),
        Paint()..color = _headlight,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(shape.taillight, const Radius.circular(2)),
        Paint()..color = _taillight,
      );

    for (final wheel in shape.wheels) {
      final r = shape.wheelRadius;
      canvas
        ..drawCircle(wheel, r, Paint()..color = _tire)
        ..drawCircle(wheel, r * 0.58, Paint()..color = _rim)
        ..drawCircle(wheel, r * 0.22, Paint()..color = const Color(0xFF8A9097));
    }
  }

  @override
  bool shouldRepaint(_CarPainter old) => old.type != type || old.body != body;
}

/// Geometry of one vehicle type in the 200 × 100 box.
class _Shape {
  const new({
    required this.body,
    required this.windows,
    required this.wheels,
    required this.wheelRadius,
    required this.headlight,
    required this.taillight,
    required this.beltLine,
    required this.shadow,
    this.lines = const [],
    this.mechanics,
    this.struts = const [],
    this.arches = true,
  });

  final Path Function() body;
  final List<Path> Function() windows;
  final List<Offset> wheels;
  final double wheelRadius;
  final Rect headlight;
  final Rect taillight;
  final double beltLine;
  final (double, double) shadow;
  final List<(Offset, Offset)> lines;

  /// Dark mechanical parts drawn behind the body (motorcycle engine).
  final List<Path> Function()? mechanics;

  /// Thick bars: from, to, width, and whether it is chrome (else dark).
  final List<(Offset, Offset, double, bool)> struts;

  /// Whether wheels sit in dark arches cut into the body.
  final bool arches;
}

final _shapes = <CarType, _Shape>{
  CarType.sedan: _Shape(
    body: () => Path()
      ..moveTo(14, 80)
      ..lineTo(12, 66)
      ..quadraticBezierTo(12, 58, 22, 57)
      ..lineTo(54, 54)
      ..quadraticBezierTo(70, 37, 92, 34)
      ..lineTo(122, 34)
      ..quadraticBezierTo(136, 36, 152, 52)
      ..lineTo(180, 56)
      ..quadraticBezierTo(190, 58, 190, 68)
      ..lineTo(189, 80)
      ..close(),
    windows: () => [
      Path()
        ..moveTo(62, 54)
        ..quadraticBezierTo(74, 41, 92, 39)
        ..lineTo(100, 39)
        ..lineTo(100, 54)
        ..close(),
      Path()
        ..moveTo(105, 39)
        ..lineTo(121, 39)
        ..quadraticBezierTo(132, 41, 144, 53)
        ..lineTo(105, 54)
        ..close(),
    ],
    wheels: const [Offset(50, 80), Offset(155, 80)],
    wheelRadius: 12,
    headlight: const Rect.fromLTWH(181, 60, 8, 4),
    taillight: const Rect.fromLTWH(12, 60, 6, 5),
    beltLine: 68,
    shadow: (14, 190),
    lines: const [(Offset(102, 56), Offset(102, 78))],
  ),
  CarType.hatchback: _Shape(
    body: () => Path()
      ..moveTo(20, 80)
      ..lineTo(18, 62)
      ..lineTo(28, 38)
      ..quadraticBezierTo(32, 33, 44, 33)
      ..lineTo(108, 33)
      ..quadraticBezierTo(122, 35, 140, 52)
      ..lineTo(168, 56)
      ..quadraticBezierTo(180, 58, 181, 68)
      ..lineTo(180, 80)
      ..close(),
    windows: () => [
      Path()
        ..moveTo(26, 53)
        ..lineTo(33, 40)
        ..quadraticBezierTo(36, 38, 44, 38)
        ..lineTo(60, 38)
        ..lineTo(60, 53)
        ..close(),
      Path()
        ..moveTo(64, 38)
        ..lineTo(89, 38)
        ..lineTo(89, 53)
        ..lineTo(64, 53)
        ..close(),
      Path()
        ..moveTo(94, 38)
        ..lineTo(107, 38)
        ..quadraticBezierTo(118, 40, 132, 53)
        ..lineTo(94, 53)
        ..close(),
    ],
    wheels: const [Offset(50, 80), Offset(150, 80)],
    wheelRadius: 12,
    headlight: const Rect.fromLTWH(172, 60, 8, 4),
    taillight: const Rect.fromLTWH(18, 56, 5, 7),
    beltLine: 66,
    shadow: (18, 182),
    lines: const [(Offset(91, 55), Offset(91, 78))],
  ),
  CarType.suv: _Shape(
    body: () => Path()
      ..moveTo(14, 80)
      ..lineTo(13, 50)
      ..quadraticBezierTo(13, 30, 30, 28)
      ..lineTo(124, 26)
      ..quadraticBezierTo(136, 27, 150, 46)
      ..lineTo(180, 50)
      ..quadraticBezierTo(190, 52, 190, 62)
      ..lineTo(189, 80)
      ..close(),
    windows: () => [
      Path()
        ..moveTo(20, 46)
        ..lineTo(21, 38)
        ..quadraticBezierTo(23, 33, 32, 33)
        ..lineTo(56, 33)
        ..lineTo(56, 47)
        ..close(),
      Path()
        ..moveTo(61, 32)
        ..lineTo(96, 32)
        ..lineTo(96, 47)
        ..lineTo(61, 47)
        ..close(),
      Path()
        ..moveTo(101, 32)
        ..lineTo(122, 31)
        ..quadraticBezierTo(132, 33, 142, 47)
        ..lineTo(101, 47)
        ..close(),
    ],
    wheels: const [Offset(48, 79), Offset(156, 79)],
    wheelRadius: 14,
    headlight: const Rect.fromLTWH(180, 54, 9, 5),
    taillight: const Rect.fromLTWH(13, 50, 5, 9),
    beltLine: 62,
    shadow: (12, 192),
    lines: const [
      (Offset(98, 50), Offset(98, 76)),
      (Offset(14, 80), Offset(189, 80)),
    ],
  ),
  CarType.pickup: _Shape(
    body: () => Path()
      ..moveTo(10, 80)
      ..lineTo(10, 50)
      ..lineTo(84, 50)
      ..lineTo(86, 28)
      ..lineTo(126, 27)
      ..quadraticBezierTo(136, 28, 150, 46)
      ..lineTo(182, 50)
      ..quadraticBezierTo(192, 52, 192, 62)
      ..lineTo(191, 80)
      ..close(),
    windows: () => [
      Path()
        ..moveTo(92, 33)
        ..lineTo(124, 32)
        ..quadraticBezierTo(132, 34, 142, 47)
        ..lineTo(92, 47)
        ..close(),
    ],
    wheels: const [Offset(44, 79), Offset(160, 79)],
    wheelRadius: 14,
    headlight: const Rect.fromLTWH(182, 54, 9, 5),
    taillight: const Rect.fromLTWH(10, 52, 5, 9),
    beltLine: 62,
    shadow: (10, 192),
    lines: const [
      (Offset(84, 50), Offset(84, 78)),
      (Offset(12, 56), Offset(82, 56)),
    ],
  ),
  CarType.van: _Shape(
    body: () => Path()
      ..moveTo(12, 80)
      ..lineTo(12, 26)
      ..quadraticBezierTo(12, 16, 24, 16)
      ..lineTo(138, 16)
      ..quadraticBezierTo(150, 17, 168, 42)
      ..lineTo(184, 48)
      ..quadraticBezierTo(191, 51, 191, 60)
      ..lineTo(190, 80)
      ..close(),
    windows: () => [
      Path()
        ..moveTo(20, 24)
        ..lineTo(58, 24)
        ..lineTo(58, 42)
        ..lineTo(20, 42)
        ..close(),
      Path()
        ..moveTo(64, 24)
        ..lineTo(110, 24)
        ..lineTo(110, 42)
        ..lineTo(64, 42)
        ..close(),
      Path()
        ..moveTo(116, 24)
        ..lineTo(138, 24)
        ..quadraticBezierTo(148, 26, 160, 43)
        ..lineTo(116, 43)
        ..close(),
    ],
    wheels: const [Offset(44, 80), Offset(160, 80)],
    wheelRadius: 12,
    headlight: const Rect.fromLTWH(182, 52, 8, 5),
    taillight: const Rect.fromLTWH(12, 46, 5, 12),
    beltLine: 56,
    shadow: (12, 192),
    lines: const [
      (Offset(112, 46), Offset(112, 78)),
      (Offset(61, 46), Offset(61, 78)),
    ],
  ),
  CarType.motorcycle: _Shape(
    body: () => Path()
      // Rear fender and seat.
      ..moveTo(30, 60)
      ..quadraticBezierTo(40, 50, 62, 50)
      ..lineTo(88, 50)
      // Tank.
      ..quadraticBezierTo(96, 36, 118, 38)
      ..quadraticBezierTo(132, 40, 134, 50)
      ..lineTo(124, 58)
      ..lineTo(92, 60)
      ..lineTo(60, 58)
      ..quadraticBezierTo(44, 58, 34, 64)
      ..close()
      // Front fender.
      ..moveTo(140, 62)
      ..quadraticBezierTo(156, 56, 172, 66)
      ..lineTo(168, 68)
      ..quadraticBezierTo(156, 62, 142, 66)
      ..close(),
    windows: () => [
      // Small windscreen above the headlight.
      Path()
        ..moveTo(136, 40)
        ..lineTo(140, 28)
        ..lineTo(146, 29)
        ..lineTo(143, 42)
        ..close(),
    ],
    mechanics: () => [
      // Engine block.
      Path()
        ..moveTo(88, 60)
        ..lineTo(124, 58)
        ..lineTo(118, 78)
        ..lineTo(92, 78)
        ..close(),
    ],
    struts: const [
      // Fork, handlebar, swingarm and exhaust.
      (Offset(138, 38), Offset(156, 76), 5, false),
      (Offset(132, 34), Offset(144, 34), 3.5, false),
      (Offset(92, 72), Offset(50, 76), 5, false),
      (Offset(96, 80), Offset(40, 74), 4, true),
    ],
    wheels: const [Offset(50, 76), Offset(156, 76)],
    wheelRadius: 16,
    headlight: const Rect.fromLTWH(140, 42, 7, 6),
    taillight: const Rect.fromLTWH(28, 58, 6, 4),
    beltLine: 54,
    shadow: (30, 176),
    arches: false,
  ),
};
