import 'package:flutter/material.dart';
import '../../../../app/app_text_styles.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/widgets/app_logo.dart';

/// Top branding header for auth flows featuring the custom ToLate brand logo.
class AuthHeader extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final bool showBadge;

  const AuthHeader({
    super.key,
    this.title,
    this.subtitle,
    this.showBadge = true,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedTitle = title ?? context.tr('স্বাগতম ToLate-এ', 'Welcome to ToLate');
    final resolvedSubtitle = subtitle ??
        context.tr(
          'আপনার কাঙ্ক্ষিত বাসা, ফ্ল্যাট বা মেস সহজে খুঁজে পেতে অথবা বিজ্ঞাপন দিতে সাইন ইন করুন।',
          'Sign in to easily find or post houses, flats, mess seats, and land.',
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showBadge) ...[
          const AppLogo(size: 54),
          const SizedBox(height: 16),
        ],
        Text(
          resolvedTitle,
          style: AppTextStyles.headingMedium,
        ),
        const SizedBox(height: 6),
        Text(
          resolvedSubtitle,
          style: AppTextStyles.bodyMedium,
        ),
      ],
    );
  }
}
