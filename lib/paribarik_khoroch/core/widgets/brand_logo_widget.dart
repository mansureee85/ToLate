import 'package:flutter/material.dart';
import '../constants/brand_colors.dart';

class BrandLogoWidget extends StatelessWidget {
  final double size;
  final bool showBackground;

  const BrandLogoWidget({
    super.key,
    this.size = 120,
    this.showBackground = false,
  });

  @override
  Widget build(BuildContext context) {
    final logoBody = CustomPaint(
      size: Size(size, size),
      painter: _BrandLogoPainter(),
    );

    if (!showBackground) {
      return SizedBox(
        width: size,
        height: size,
        child: logoBody,
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: BrandColors.primary,
        borderRadius: BorderRadius.circular(size * 0.22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: size * 0.1,
            offset: Offset(0, size * 0.05),
          ),
        ],
      ),
      padding: EdgeInsets.all(size * 0.15),
      child: logoBody,
    );
  }
}

class _BrandLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Draw House Outline (White #FFFFFF per Section 4.1)
    final housePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final roofPath = Path();
    // Roof triangle
    roofPath.moveTo(w * 0.5, h * 0.10);
    roofPath.lineTo(w * 0.90, h * 0.44);
    roofPath.lineTo(w * 0.80, h * 0.44);
    roofPath.lineTo(w * 0.80, h * 0.88);
    roofPath.lineTo(w * 0.20, h * 0.88);
    roofPath.lineTo(w * 0.20, h * 0.44);
    roofPath.lineTo(w * 0.10, h * 0.44);
    roofPath.close();

    canvas.drawPath(roofPath, housePaint);

    // 2. Draw ৳ symbol in center (Bengali Gold #FFB300 per Section 4.1)
    final textPainter = TextPainter(
      text: TextSpan(
        text: '৳',
        style: TextStyle(
          color: BrandColors.accent,
          fontSize: h * 0.44,
          fontWeight: FontWeight.w900,
          fontFamily: 'Roboto',
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        (w - textPainter.width) / 2,
        h * 0.36,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

