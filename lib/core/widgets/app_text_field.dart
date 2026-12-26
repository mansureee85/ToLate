import 'package:flutter/material.dart';
import '../../app/app_colors.dart';
import '../services/contact_picker_helper.dart';

/// Standard form text field with validation, optional voice-to-text trigger, and clear styling.
class AppTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String? initialValue;
  final String? label;
  final String? hint;
  final String? helperText;
  final String? errorText;
  final bool obscureText;
  final TextInputType keyboardType;
  final int maxLines;
  final Widget? prefix;
  final Widget? suffix;
  final VoidCallback? onVoicePressed;
  final bool isVoiceListening;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final TextInputAction? textInputAction;
  final bool readOnly;
  final VoidCallback? onTap;

  const AppTextField({
    super.key,
    this.controller,
    this.initialValue,
    this.label,
    this.hint,
    this.helperText,
    this.errorText,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.prefix,
    this.suffix,
    this.onVoicePressed,
    this.isVoiceListening = false,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.textInputAction,
    this.readOnly = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Widget? effectiveSuffix = suffix;

    if (keyboardType == TextInputType.phone && controller != null && !readOnly) {
      final contactBtn = ContactPickerHelper.buildPickerButton(
        context: context,
        phoneController: controller!,
        onPicked: () => onChanged?.call(controller!.text),
      );
      effectiveSuffix = effectiveSuffix != null
          ? Row(mainAxisSize: MainAxisSize.min, children: [contactBtn, effectiveSuffix])
          : contactBtn;
    }

    if (onVoicePressed != null) {
      final micButton = IconButton(
        icon: Icon(
          isVoiceListening ? Icons.mic : Icons.mic_none,
          color: isVoiceListening ? AppColors.accent : AppColors.primary,
        ),
        tooltip: 'কন্ঠস্বর দিয়ে লিখুন (Voice-to-Text)',
        onPressed: onVoicePressed,
      );

      if (effectiveSuffix != null) {
        effectiveSuffix = Row(
          mainAxisSize: MainAxisSize.min,
          children: [micButton, effectiveSuffix],
        );
      } else {
        effectiveSuffix = micButton;
      }
    }

    final isDark = context.isDark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.darkTextPrimary : const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 7),
        ],
        TextFormField(
          controller: controller,
          initialValue: initialValue,
          obscureText: obscureText,
          keyboardType: keyboardType,
          maxLines: maxLines,
          readOnly: readOnly,
          onTap: onTap,
          onChanged: onChanged,
          onFieldSubmitted: onFieldSubmitted,
          textInputAction: textInputAction,
          validator: validator,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.darkTextPrimary : const Color(0xFF0F172A),
          ),
          decoration: InputDecoration(
            hintText: hint,
            helperText: helperText,
            errorText: errorText,
            prefixIcon: prefix,
            suffixIcon: effectiveSuffix,
            filled: true,
            fillColor: isDark ? AppColors.darkSurfaceVariant : const Color(0xFFF8FAFC),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: isDark ? AppColors.darkBorder : const Color(0xFF94A3B8),
                width: 1.4,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.primary,
                width: 2.0,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.error, width: 1.5),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.error, width: 2.0),
            ),
          ),
        ),
      ],
    );
  }
}

