import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'taka_prefix.dart';

/// Standard reusable Amount input field across the entire Paribarik Khoroch application.
/// Uses the Taka (৳) symbol as prefix icon / prefix widget, avoiding dollar icons.
class AmountField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final bool readOnly;
  final bool autofocus;
  final TextStyle? style;
  final InputDecoration? decoration;

  const AmountField({
    super.key,
    required this.controller,
    this.label = 'Amount',
    this.hint = '0.00',
    this.validator,
    this.onChanged,
    this.readOnly = false,
    this.autofocus = false,
    this.style,
    this.decoration,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      autofocus: autofocus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
      ],
      onChanged: onChanged,
      style: style ??
          const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1F2937),
          ),
      decoration: decoration ??
          InputDecoration(
            labelText: label,
            hintText: hint,
            prefixIcon: const TakaPrefix(),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          ),
      validator: validator ??
          (val) {
            if (val == null || val.trim().isEmpty) {
              return 'Please enter amount';
            }
            final d = double.tryParse(val.trim());
            if (d == null || d <= 0) {
              return 'Amount must be greater than 0';
            }
            return null;
          },
    );
  }
}

