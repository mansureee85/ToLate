import 'package:flutter/material.dart';
import 'taka_prefix.dart';

class CustomTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final IconData? prefixIcon;
  final Widget? prefixIconWidget;
  final Widget? suffix;
  final int maxLines;
  final void Function(String)? onChanged;

  const CustomTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.prefixIcon,
    this.prefixIconWidget,
    this.suffix,
    this.maxLines = 1,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    Widget? prefix;
    if (prefixIconWidget != null) {
      prefix = prefixIconWidget;
    } else if (prefixIcon == Icons.attach_money) {
      prefix = const TakaPrefix();
    } else if (prefixIcon != null) {
      prefix = Icon(prefixIcon, size: 20);
    }

    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      maxLines: maxLines,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: prefix,
        suffix: suffix,
      ),
    );
  }
}

