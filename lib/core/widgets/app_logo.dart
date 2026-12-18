import 'package:flutter/material.dart';
import '../../app/app_colors.dart';

/// Custom vector brand logo for ToLate Bangladesh Property Marketplace.
/// Matches the official launcher icon: open-doorway house roofline framing
/// a coral-amber location pin with a crisp keyhole accent.
class AppLogo extends StatelessWidget {
  final double size;
  final bool inverted;
  final bool showShadow;

  const AppLogo({
    super.key,
    this.size = 56,
    this.inverted = false,
    this.showShadow = true,
  });

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(size * 0.26);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: inverted
            ? const LinearGradient(
                colors: [Colors.white, Color(0xFFF0FAF6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : const LinearGradient(
                colors: [Color(0xFF007F5F), AppColors.primary, AppColors.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: (inverted ? Colors.black : AppColors.primaryDark)
                      .withOpacity(inverted ? 0.16 : 0.25),
                  blurRadius: size * 0.28,
                  offset: Offset(0, size * 0.1),
                ),
              ]
            : null,
      ),
      child: CustomPaint(
        size: Size(size, size),
        painter: _ToLateLogoMarkPainter(
          houseColor: inverted ? AppColors.primary : Colors.white,
          pinColor: AppColors.accent,
        ),
      ),
    );
  }
}

class _ToLateLogoMarkPainter extends CustomPainter {
  final Color houseColor;
  final Color pinColor;

  const _ToLateLogoMarkPainter({
    required this.houseColor,
    required this.pinColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Continuous modern rounded house outline with open center doorway
    final housePaint = Paint()
      ..color = houseColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.082
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final housePath = Path()
      ..moveTo(w * 0.36, h * 0.78)
      ..lineTo(w * 0.24, h * 0.78)
      ..quadraticBezierTo(w * 0.19, h * 0.78, w * 0.19, h * 0.72)
      ..lineTo(w * 0.19, h * 0.45)
      ..quadraticBezierTo(w * 0.19, h * 0.41, w * 0.23, h * 0.38)
      ..lineTo(w * 0.46, h * 0.20)
      ..quadraticBezierTo(w * 0.50, h * 0.17, w * 0.54, h * 0.20)
      ..lineTo(w * 0.77, h * 0.38)
      ..quadraticBezierTo(w * 0.81, h * 0.41, w * 0.81, h * 0.45)
      ..lineTo(w * 0.81, h * 0.72)
      ..quadraticBezierTo(w * 0.81, h * 0.78, w * 0.76, h * 0.78)
      ..lineTo(w * 0.64, h * 0.78);
    canvas.drawPath(housePath, housePaint);

    // 2. Coral-Amber Location Pin in the center
    final pinPaint = Paint()
      ..color = pinColor
      ..style = PaintingStyle.fill;

    final pinPath = Path()
      ..moveTo(w * 0.50, h * 0.79)
      ..cubicTo(w * 0.43, h * 0.69, w * 0.33, h * 0.58, w * 0.33, h * 0.49)
      ..arcToPoint(
        Offset(w * 0.67, h * 0.49),
        radius: Radius.circular(w * 0.17),
        clockwise: true,
      )
      ..cubicTo(w * 0.67, h * 0.58, w * 0.57, h * 0.69, w * 0.50, h * 0.79)
      ..close();
    canvas.drawPath(pinPath, pinPaint);

    // 3. Crisp white keyhole silhouette inside the location pin
    final keyholePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final headCenter = Offset(w * 0.50, h * 0.475);
    canvas.drawCircle(headCenter, w * 0.052, keyholePaint);

    final bodyPath = Path()
      ..moveTo(w * 0.472, h * 0.50)
      ..lineTo(w * 0.455, h * 0.60)
      ..quadraticBezierTo(w * 0.455, h * 0.615, w * 0.47, h * 0.615)
      ..lineTo(w * 0.53, h * 0.615)
      ..quadraticBezierTo(w * 0.545, h * 0.615, w * 0.545, h * 0.60)
      ..lineTo(w * 0.528, h * 0.50)
      ..close();
    canvas.drawPath(bodyPath, keyholePaint);
  }

  @override
  bool shouldRepaint(covariant _ToLateLogoMarkPainter oldDelegate) {
    return oldDelegate.houseColor != houseColor ||
        oldDelegate.pinColor != pinColor;
  }
}
