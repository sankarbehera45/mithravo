import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/brand.dart';

/// Original illustration of the cable bridge across Durgam Cheruvu.
class LakeBridge extends CustomPainter {
  const LakeBridge(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 400, size.height / 128);
    final paint = Paint();
    void line(
      double x,
      double y,
      double endX,
      double endY,
      double width,
      Color color,
    ) {
      paint
        ..strokeWidth = width
        ..color = color;
      canvas.drawLine(Offset(x, y), Offset(endX, endY), paint);
    }

    const mist = Color(0xff30625e);
    const near = Color(0xff245652);
    const light = Color(0xff87b6a8);
    const stone = Color(0xffd3e4cd);
    // Keep the sun circular even when the skyline fills a wider screen.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(327, 45 + 37 * (1 - progress)),
        width: 72 * (size.height / 128) / (size.width / 400),
        height: 72,
      ),
      paint..color = Brand.gold,
    );
    for (final block in const <(double, double, double)>[
      (0, 74, 38),
      (42, 81, 32),
      (69, 71, 20),
      (93, 80, 28),
      (120, 75, 6),
      (128, 68, 13),
      (144, 59, 11),
      (157, 72, 11),
      (174, 66, 10),
      (187, 55, 14),
      (201, 61, 5),
      (209, 65, 7),
      (219, 71, 12),
      (235, 46, 14),
      (250, 57, 10),
      (264, 63, 8),
      (277, 69, 14),
      (297, 61, 8),
      (340, 69, 16),
      (360, 56, 8),
      (372, 41, 12),
      (385, 50, 18),
    ]) {
      canvas.drawRect(
        Rect.fromLTWH(block.$1, block.$2, block.$3, 96 - block.$2),
        paint..color = mist,
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(0, 56)
        ..quadraticBezierTo(27, 66, 64, 74)
        ..quadraticBezierTo(104, 78, 130, 92)
        ..lineTo(400, 92)
        ..lineTo(400, 128)
        ..lineTo(0, 128)
        ..close(),
      paint..color = near,
    );
    for (final x in [199.0, 293.0]) {
      final top = x == 199 ? 39.0 : 15.0;
      final stretch = x == 199 ? 1.0 : 1.33;
      for (var i = 1; i <= 7; i++) {
        for (final sign in [-1, 1]) {
          line(
            x,
            top + (7 - i) * 3,
            x + sign * i * 6.2 * stretch,
            81,
            .85,
            light,
          );
        }
      }
      line(x, top - 3, x, 96, 4, stone);
      line(x + 2, top - 3, x + 2, 96, 1.4, light);
      line(x - 5, 96, x + 6, 96, 3, light);
    }
    line(100, 84, 400, 84, 4, Brand.deep);
    line(93, 81, 400, 81, 2, stone);
    for (final x in [136.0, 164.0, 244.0, 359.0, 389.0]) {
      line(x, 84, x, 95, 3, Brand.deep);
    }
    canvas.drawPath(
      Path()
        ..moveTo(0, 61)
        ..quadraticBezierTo(43, 68, 76, 79)
        ..lineTo(147, 98)
        ..lineTo(0, 98)
        ..close(),
      paint..color = Brand.deep,
    );
    for (var i = 0; i < 25; i++) {
      final x = (i * 137 % 400).toDouble();
      final y = 100.0 + i * 11 % 27;
      line(x, y, x + 6 + (i % 4) * 6, y, 1.3, mist);
    }
    for (var i = 0; i < 5; i++) {
      final x = 302.0 + i * 13 % 21 + (1 - progress) * 12;
      line(
        x,
        98.0 + i * 6,
        x + (36 - i * 6) * progress,
        98.0 + i * 6,
        1.4,
        Brand.gold,
      );
    }
  }

  @override
  bool shouldRepaint(LakeBridge oldDelegate) =>
      progress != oldDelegate.progress;
}

class Monogram extends CustomPainter {
  const Monogram();
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..color = Brand.gold;
    canvas.drawPath(
      Path()
        ..moveTo(3, 22)
        ..lineTo(3, 12)
        ..cubicTo(3, 4, 14, 4, 14, 12)
        ..lineTo(14, 22)
        ..moveTo(14, 12)
        ..cubicTo(14, 4, 25, 4, 25, 12)
        ..lineTo(25, 22),
      stroke,
    );
    canvas.drawCircle(const Offset(14, 2), 2, Paint()..color = Brand.gold);
  }

  @override
  bool shouldRepaint(Monogram oldDelegate) => false;
}
