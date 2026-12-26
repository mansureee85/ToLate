import 'package:flutter/material.dart';
import '../../app/app_colors.dart';

/// Clean, uniform labeled form field placing a distinct bold title above
/// a softly tinted rounded input box for clear visual contrast.
class AppLabeledField extends StatelessWidget {
  final String label;
  final Widget child;

  const AppLabeledField({
    super.key,
    required this.label,
    required this.child,
  });

  static InputDecoration decoration({
    String? hint,
    String? helperText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      helperText: helperText,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: context.isDark
                ? const Color(0xFF6EE7B7)
                : AppColors.primaryDark,
            letterSpacing: 0.15,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}
