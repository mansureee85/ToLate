import 'package:flutter/material.dart';
import '../../../../app/app_colors.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/validation/phone_validator.dart';
import '../../../../core/widgets/app_text_field.dart';

/// Modular input field specifically calibrated for Bangladesh mobile numbers (+880).
class PhoneInputField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

  const PhoneInputField({
    super.key,
    required this.controller,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      controller: controller,
      label: context.tr('মোবাইল নম্বর', 'Mobile Number'),
      hint: context.tr('017XXXXXXXX বা 17XXXXXXXX', '017XXXXXXXX or 17XXXXXXXX'),
      keyboardType: TextInputType.phone,
      onChanged: onChanged,
      prefix: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: const Text(
          '+880',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return context.trRead('মোবাইল নম্বর দেওয়া আবশ্যক', 'Mobile number is required');
        }
        if (!PhoneValidator.isValidBdPhone(value)) {
          return context.trRead('সঠিক ১১ বা ১০ ডিজিটের বাংলাদেশি নম্বর দিন', 'Enter a valid 10 or 11-digit BD mobile number');
        }
        return null;
      },
    );
  }
}

