import 'package:flutter/material.dart';

class OtherCustomField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? Function(String?)? validator;

  const OtherCustomField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: '$label *',
        hintText: hint ?? 'Specify custom value',
        prefixIcon: const Icon(Icons.edit_note, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      validator: validator ??
          (val) {
            if (val == null || val.trim().isEmpty) {
              return 'Please specify custom $label';
            }
            return null;
          },
    );
  }
}

