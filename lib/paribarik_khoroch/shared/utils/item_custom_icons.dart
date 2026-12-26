import 'dart:math' as math;
import 'package:flutter/material.dart';

enum CustomItemIconType {
  rickshaw,
  greenCoconut,
  riceFlour,
}

class CustomItemIcon extends StatelessWidget {
  final CustomItemIconType type;
  final double size;

  const CustomItemIcon({
    super.key,
    required this.type,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: switch (type) {
        CustomItemIconType.rickshaw => _BangladeshiRickshawPainter(),
        CustomItemIconType.greenCoconut => _GreenCoconutPainter(),
        CustomItemIconType.riceFlour => _RiceFlourPainter(),
      },
    );
  }
}

/// Authentic Bangladeshi Rickshaw (colorful red/gold hood, passenger seat, handlebar & 3 spoked wheels)
class _BangladeshiRickshawPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final framePaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..strokeWidth = w * 0.055
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // 1. Rear-back wheel (subtle depth for 3-wheeler)
    _drawWheel(canvas, Offset(w * 0.24, h * 0.72), w * 0.145, const Color(0xFF475569));

    // 2. Colorful Bangladeshi curved hood / canopy
    final hoodPath = Path()
      ..moveTo(w * 0.16, h * 0.56)
      ..quadraticBezierTo(w * 0.14, h * 0.20, w * 0.44, h * 0.22)
      ..lineTo(w * 0.52, h * 0.34)
      ..lineTo(w * 0.25, h * 0.56)
      ..close();
    canvas.drawPath(hoodPath, Paint()..color = const Color(0xFFD32F2F));

    // Gold decorative stripe on hood
    final stripePath = Path()
      ..moveTo(w * 0.19, h * 0.48)
      ..quadraticBezierTo(w * 0.20, h * 0.27, w * 0.43, h * 0.28);
    canvas.drawPath(
      stripePath,
      Paint()
        ..color = const Color(0xFFFFD54F)
        ..strokeWidth = w * 0.05
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    // 3. Passenger seat body (teal/green classic rickshaw panel)
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.22, h * 0.48, w * 0.30, h * 0.18),
      Radius.circular(w * 0.05),
    );
    canvas.drawRRect(bodyRect, Paint()..color = const Color(0xFF00897B));

    // Yellow trim on seat
    canvas.drawLine(
      Offset(w * 0.24, h * 0.54),
      Offset(w * 0.50, h * 0.54),
      Paint()
        ..color = const Color(0xFFFFD54F)
        ..strokeWidth = w * 0.035,
    );

    // 4. Chassis bar connecting passenger cabin to front fork + puller seat + handlebar
    canvas.drawLine(Offset(w * 0.48, h * 0.64), Offset(w * 0.72, h * 0.62), framePaint);
    canvas.drawLine(Offset(w * 0.60, h * 0.63), Offset(w * 0.58, h * 0.46), framePaint); // puller seat post
    canvas.drawLine(Offset(w * 0.54, h * 0.46), Offset(w * 0.63, h * 0.46), framePaint); // puller saddle
    canvas.drawLine(Offset(w * 0.72, h * 0.62), Offset(w * 0.79, h * 0.74), framePaint); // front fork
    canvas.drawLine(Offset(w * 0.72, h * 0.62), Offset(w * 0.69, h * 0.40), framePaint); // stem
    canvas.drawLine(Offset(w * 0.64, h * 0.40), Offset(w * 0.76, h * 0.38), framePaint); // handlebar

    // 5. Rear-front wheel & Front wheel
    _drawWheel(canvas, Offset(w * 0.32, h * 0.74), w * 0.155, const Color(0xFF0F172A));
    _drawWheel(canvas, Offset(w * 0.79, h * 0.74), w * 0.145, const Color(0xFF0F172A));
  }

  void _drawWheel(Canvas canvas, Offset center, double r, Color color) {
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = color
        ..strokeWidth = r * 0.28
        ..style = PaintingStyle.stroke,
    );
    canvas.drawCircle(center, r * 0.25, Paint()..color = const Color(0xFFE2E8F0));
    final spoke = Paint()
      ..color = color.withValues(alpha: 0.65)
      ..strokeWidth = r * 0.12;
    for (int i = 0; i < 4; i++) {
      final a = i * math.pi / 4;
      canvas.drawLine(
        Offset(center.dx - math.cos(a) * r * 0.85, center.dy - math.sin(a) * r * 0.85),
        Offset(center.dx + math.cos(a) * r * 0.85, center.dy + math.sin(a) * r * 0.85),
        spoke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Fresh Bangladeshi Green Coconut (ডাব) with sliced white top & drinking straw
class _GreenCoconutPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Straw sticking out the top-right
    final strawPaint = Paint()
      ..color = const Color(0xFFFF5722)
      ..strokeWidth = w * 0.08
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final strawPath = Path()
      ..moveTo(w * 0.54, h * 0.34)
      ..lineTo(w * 0.68, h * 0.12)
      ..lineTo(w * 0.80, h * 0.16);
    canvas.drawPath(strawPath, strawPaint);

    // Plump green coconut body
    final bodyRect = Rect.fromCenter(center: Offset(w * 0.48, h * 0.60), width: w * 0.64, height: h * 0.62);
    canvas.drawOval(bodyRect, Paint()..color = const Color(0xFF43A047));
    canvas.drawOval(
      bodyRect,
      Paint()
        ..color = const Color(0xFF2E7D32)
        ..strokeWidth = w * 0.045
        ..style = PaintingStyle.stroke,
    );

    // Highlight arc on left side
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.46, h * 0.60), width: w * 0.46, height: h * 0.46),
      math.pi * 0.85,
      math.pi * 0.45,
      false,
      Paint()
        ..color = const Color(0xFFA5D6A7)
        ..strokeWidth = w * 0.06
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    // Sliced white top opening + fresh coconut water center
    final topOval = Rect.fromCenter(center: Offset(w * 0.48, h * 0.34), width: w * 0.40, height: h * 0.16);
    canvas.drawOval(topOval, Paint()..color = const Color(0xFFF1F8E9));
    canvas.drawOval(
      topOval,
      Paint()
        ..color = const Color(0xFF2E7D32)
        ..strokeWidth = w * 0.035
        ..style = PaintingStyle.stroke,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.48, h * 0.34), width: w * 0.24, height: h * 0.09),
      Paint()..color = const Color(0xFFB3E5FC),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Rice Flour (চাউলের আটা): Bowl of white flour on top with rice grains underneath in the background
class _RiceFlourPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Background rice grains (চাউল) scattered across bottom/sides
    final grainFill = Paint()..color = const Color(0xFFFFF8E1);
    final grainStroke = Paint()
      ..color = const Color(0xFFD7CCC8)
      ..strokeWidth = w * 0.025
      ..style = PaintingStyle.stroke;

    final grains = <({double x, double y, double angle})>[
      (x: 0.18, y: 0.72, angle: -0.4),
      (x: 0.28, y: 0.80, angle: 0.3),
      (x: 0.42, y: 0.84, angle: -0.2),
      (x: 0.58, y: 0.84, angle: 0.25),
      (x: 0.72, y: 0.79, angle: -0.35),
      (x: 0.82, y: 0.70, angle: 0.45),
      (x: 0.22, y: 0.62, angle: 0.5),
      (x: 0.78, y: 0.60, angle: -0.5),
      (x: 0.34, y: 0.74, angle: 0.15),
      (x: 0.66, y: 0.73, angle: -0.15),
      (x: 0.50, y: 0.78, angle: 0.05),
    ];

    for (final g in grains) {
      canvas.save();
      canvas.translate(w * g.x, h * g.y);
      canvas.rotate(g.angle);
      final r = Rect.fromCenter(center: Offset.zero, width: w * 0.17, height: h * 0.075);
      canvas.drawOval(r, grainFill);
      canvas.drawOval(r, grainStroke);
      canvas.restore();
    }

    // 2. Soft heap of white flour (আটা) sitting in the bowl
    final flourPath = Path()
      ..moveTo(w * 0.23, h * 0.46)
      ..quadraticBezierTo(w * 0.36, h * 0.16, w * 0.50, h * 0.18)
      ..quadraticBezierTo(w * 0.64, h * 0.16, w * 0.77, h * 0.46)
      ..close();
    canvas.drawPath(flourPath, Paint()..color = Colors.white);
    canvas.drawPath(
      flourPath,
      Paint()
        ..color = const Color(0xFFCFD8DC)
        ..strokeWidth = w * 0.03
        ..style = PaintingStyle.stroke,
    );

    // 3. Bowl holding the white flour on top of the rice
    final bowlPath = Path()
      ..moveTo(w * 0.20, h * 0.45)
      ..lineTo(w * 0.80, h * 0.45)
      ..quadraticBezierTo(w * 0.76, h * 0.70, w * 0.50, h * 0.70)
      ..quadraticBezierTo(w * 0.24, h * 0.70, w * 0.20, h * 0.45)
      ..close();
    canvas.drawPath(bowlPath, Paint()..color = const Color(0xFF8D6E63));
    canvas.drawLine(
      Offset(w * 0.20, h * 0.45),
      Offset(w * 0.80, h * 0.45),
      Paint()
        ..color = const Color(0xFF5D4037)
        ..strokeWidth = w * 0.045
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
