import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Vector 4-color Google "G" emblem that stays sharp at 300 DPI PNG export.
class GoogleGLogo extends StatelessWidget {
  const GoogleGLogo({super.key, this.size = 34});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Logo Google',
      image: true,
      child: CustomPaint(size: Size.square(size), painter: _GoogleGPainter()),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.21;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: (size.width - stroke) / 2,
    );

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Red top arc
    canvas.drawArc(
      rect,
      -math.pi * 0.82,
      math.pi * 0.58,
      false,
      arcPaint(const Color(0xFFEA4335)),
    );
    // Yellow left arc
    canvas.drawArc(
      rect,
      math.pi * 0.78,
      math.pi * 0.42,
      false,
      arcPaint(const Color(0xFFFBBC05)),
    );
    // Green bottom arc
    canvas.drawArc(
      rect,
      math.pi * 0.22,
      math.pi * 0.58,
      false,
      arcPaint(const Color(0xFF34A853)),
    );
    // Blue right arc
    canvas.drawArc(
      rect,
      -math.pi * 0.04,
      math.pi * 0.30,
      false,
      arcPaint(const Color(0xFF4285F4)),
    );

    // Horizontal blue bar
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    final barTop = size.height * 0.5 - stroke * 0.46;
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.5,
        barTop,
        size.width * 0.47,
        stroke * 0.92,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
