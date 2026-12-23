import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Draws two smooth PowerPoint-style curved vector arrows forking from top-center to left & right nodes.
class SplitForkArrowPainter extends CustomPainter {
  final Color leftColor;
  final Color rightColor;

  const SplitForkArrowPainter({required this.leftColor, required this.rightColor});

  @override
  void paint(Canvas canvas, Size size) {
    final start = Offset(size.width / 2, 0);
    final leftEnd = Offset(size.width * 0.24, size.height - 4);
    final rightEnd = Offset(size.width * 0.76, size.height - 4);

    _drawCurvedArrow(
      canvas: canvas,
      start: start,
      c1: Offset(size.width * 0.5, size.height * 0.58),
      c2: Offset(size.width * 0.24, size.height * 0.35),
      end: leftEnd,
      color: leftColor,
    );
    _drawCurvedArrow(
      canvas: canvas,
      start: start,
      c1: Offset(size.width * 0.5, size.height * 0.58),
      c2: Offset(size.width * 0.76, size.height * 0.35),
      end: rightEnd,
      color: rightColor,
    );

    // Center hub dot at top stem
    canvas.drawCircle(start + const Offset(0, 3), 3.5, Paint()..color = leftColor);
  }

  void _drawCurvedArrow({
    required Canvas canvas,
    required Offset start,
    required Offset c1,
    required Offset c2,
    required Offset end,
    required Color color,
  }) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy - 4);
    canvas.drawPath(path, paint);

    // Downward triangular arrowhead
    final head = Path()
      ..moveTo(end.dx, end.dy + 2)
      ..lineTo(end.dx - 5.5, end.dy - 6.5)
      ..lineTo(end.dx + 5.5, end.dy - 6.5)
      ..close();
    canvas.drawPath(head, Paint()..color = color..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(covariant SplitForkArrowPainter old) =>
      old.leftColor != leftColor || old.rightColor != rightColor;
}

/// Draws radial mind-map bezier branches from a central hub circle to left and right account cards.
class RadialMindMapPainter extends CustomPainter {
  final List<Color> leftColors;
  final List<Color> rightColors;

  const RadialMindMapPainter({required this.leftColors, required this.rightColors});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final leftTargetX = size.width * 0.33;
    final rightTargetX = size.width * 0.67;

    _paintSide(canvas, size, center, leftTargetX, leftColors, isLeft: true);
    _paintSide(canvas, size, center, rightTargetX, rightColors, isLeft: false);
  }

  void _paintSide(
    Canvas canvas,
    Size size,
    Offset center,
    double targetX,
    List<Color> colors, {
    required bool isLeft,
  }) {
    if (colors.isEmpty) return;
    final count = colors.length;
    for (int i = 0; i < count; i++) {
      final y = size.height * ((i + 0.5) / count);
      final end = Offset(targetX, y);
      final color = colors[i];

      final paint = Paint()
        ..color = color.withOpacity(0.85)
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      final midX = (center.dx + end.dx) / 2;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..cubicTo(midX, center.dy, midX, end.dy, end.dx, end.dy);
      canvas.drawPath(path, paint);

      // Arrowhead pointing into the card edge
      final dir = isLeft ? -1.0 : 1.0;
      final tipX = end.dx + (dir * 2);
      final head = Path()
        ..moveTo(tipX, end.dy)
        ..lineTo(tipX - dir * 6.5, end.dy - 4.2)
        ..lineTo(tipX - dir * 6.5, end.dy + 4.2)
        ..close();
      canvas.drawPath(head, Paint()..color = color..style = PaintingStyle.fill);
    }
  }

  @override
  bool shouldRepaint(covariant RadialMindMapPainter old) =>
      old.leftColors.length != leftColors.length || old.rightColors.length != rightColors.length;
}

/// PowerPoint Chevron (right-pointing arrow banner) clipper.
class ChevronBannerClipper extends CustomClipper<Path> {
  final double arrowDepth;
  final bool indentLeft;

  const ChevronBannerClipper({this.arrowDepth = 16, this.indentLeft = false});

  @override
  Path getClip(Size size) {
    final d = math.min(arrowDepth, size.width * 0.2);
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width - d, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(size.width - d, size.height)
      ..lineTo(0, size.height);
    if (indentLeft) {
      path.lineTo(d * 0.65, size.height / 2);
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant ChevronBannerClipper old) =>
      old.arrowDepth != arrowDepth || old.indentLeft != indentLeft;
}

/// Vertical arrow spine painter for PowerPoint flowchart steps.
class VerticalSpinePainter extends CustomPainter {
  final Color spineColor;
  final Color arrowColor;
  final bool isFirst;
  final bool isLast;

  const VerticalSpinePainter({
    required this.spineColor,
    required this.arrowColor,
    required this.isFirst,
    required this.isLast,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.34;
    final cy = size.height / 2;
    final linePaint = Paint()
      ..color = spineColor.withOpacity(0.45)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    // Vertical spine segment
    final topY = isFirst ? 0.0 : 0.0;
    final bottomY = isLast ? cy : size.height;
    canvas.drawLine(Offset(cx, topY), Offset(cx, bottomY), linePaint);

    // Horizontal branch arrow pointing right
    final arrowPaint = Paint()
      ..color = arrowColor
      ..strokeWidth = 2.3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx, cy), Offset(size.width - 5, cy), arrowPaint);

    // Arrowhead
    final head = Path()
      ..moveTo(size.width, cy)
      ..lineTo(size.width - 7, cy - 4.5)
      ..lineTo(size.width - 7, cy + 4.5)
      ..close();
    canvas.drawPath(head, Paint()..color = arrowColor..style = PaintingStyle.fill);

    // Node dot on spine
    canvas.drawCircle(Offset(cx, cy), 4.5, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(cx, cy), 3.3, Paint()..color = arrowColor);
  }

  @override
  bool shouldRepaint(covariant VerticalSpinePainter old) =>
      old.arrowColor != arrowColor || old.isLast != isLast || old.isFirst != isFirst;
}
