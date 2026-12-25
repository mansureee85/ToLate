import 'package:flutter/material.dart';
import '../../../../app/app_colors.dart';
import '../../../../app/app_text_styles.dart';
import '../../../../core/localization/app_localizations.dart';

/// Clean, official-styled Google Sign-In button with vector Google 'G' icon.
class GoogleSignInButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isLoading;
  final String? label;

  const GoogleSignInButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      width: double.infinity,
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.textPrimary,
          disabledBackgroundColor: Colors.grey.shade100,
          side: BorderSide(
            color: Colors.grey.shade300,
            width: 1.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          elevation: 0,
        ),
        child: isLoading
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const _GoogleLogoIcon(size: 22),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      label ?? context.tr('Google দিয়ে সাইন ইন / সাইন আপ করুন', 'Continue with Google'),
                      style: AppTextStyles.button.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Standalone vector drawing of Google's official multi-color "G" logo.
class _GoogleLogoIcon extends StatelessWidget {
  final double size;

  const _GoogleLogoIcon({required this.size});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _GoogleLogoPainter(),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double strokeWidth = w * 0.21;
    final center = Offset(w / 2, h / 2);
    final radius = (w - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    const double deg = 3.141592653589793 / 180.0;

    Paint arcPaint(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    // Red (top-left to top-right, stopping cleanly at -42° to leave the iconic 'G' gap)
    canvas.drawArc(rect, 212 * deg, 106 * deg, false, arcPaint(const Color(0xFFEA4335)));

    // Yellow (left side: 148° to 214°)
    canvas.drawArc(rect, 148 * deg, 66 * deg, false, arcPaint(const Color(0xFFFBBC05)));

    // Green (bottom: 42° to 150°)
    canvas.drawArc(rect, 42 * deg, 108 * deg, false, arcPaint(const Color(0xFF34A853)));

    // Blue (right-bottom curve: -6° to +45°)
    canvas.drawArc(rect, -6 * deg, 51 * deg, false, arcPaint(const Color(0xFF4285F4)));

    // Blue horizontal crossbar of 'G' (from center to right edge)
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    final barRect = Rect.fromLTRB(
      w * 0.50,
      h * 0.50 - strokeWidth * 0.48,
      w * 0.98,
      h * 0.50 + strokeWidth * 0.48,
    );
    canvas.drawRect(barRect, barPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

