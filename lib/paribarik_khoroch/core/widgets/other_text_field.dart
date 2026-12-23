import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class OtherTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final VoidCallback? onSaveSuggestion;

  const OtherTextField({
    super.key,
    required this.controller,
    this.label = 'Custom Specific Value',
    this.hint = 'Type custom value...',
    this.onSaveSuggestion,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primaryLight.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryLight.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.edit_note, size: 18, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: controller,
            decoration: InputDecoration(
              hintText: hint,
              fillColor: Colors.white,
              filled: true,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              suffixIcon: onSaveSuggestion != null
                  ? IconButton(
                      icon: const Icon(Icons.bookmark_add_outlined, size: 20),
                      tooltip: 'Save as reusable suggestion',
                      onPressed: onSaveSuggestion,
                    )
                  : null,
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Please type custom value' : null,
          ),
        ],
      ),
    );
  }
}

