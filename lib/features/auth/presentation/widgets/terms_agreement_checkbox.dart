import 'package:flutter/material.dart';
import '../../../../app/app_colors.dart';
import '../../../../app/app_text_styles.dart';
import '../../../../core/localization/app_localizations.dart';

/// Terms of Service and Privacy Policy acceptance checkbox.
class TermsAgreementCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool?> onChanged;

  const TermsAgreementCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(
          value: value,
          activeColor: AppColors.primary,
          onChanged: onChanged,
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 10.0),
            child: Text(
              context.tr(
                'আমি ToLate এর সেবা শর্তাবলী ও গোপনীয়তা নীতিমালার সাথে একমত।',
                'I agree to ToLate\'s Terms of Service and Privacy Policy.',
              ),
              style: AppTextStyles.bodySmall,
            ),
          ),
        ),
      ],
    );
  }
}

