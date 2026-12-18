import 'package:flutter/material.dart';
import '../../../../app/app_colors.dart';
import '../../../../app/app_text_styles.dart';
import '../../../../core/localization/app_localizations.dart';

/// Clean divider with localized middle label ("অথবা").
class AuthDivider extends StatelessWidget {
  final String? label;

  const AuthDivider({
    super.key,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedLabel = label ?? context.tr('অথবা মোবাইল নম্বর দিয়ে', 'Or with Mobile Number');
    return Row(
      children: [
        const Expanded(
          child: Divider(
            color: AppColors.border,
            thickness: 1,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            resolvedLabel,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const Expanded(
          child: Divider(
            color: AppColors.border,
            thickness: 1,
          ),
        ),
      ],
    );
  }
}

