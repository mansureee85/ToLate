import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class UnitPriceField extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback? onChanged;

  const UnitPriceField({
    super.key,
    required this.controller,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
      ],
      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
      decoration: InputDecoration(
        labelText: 'দর (৳)',
        labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        hintText: '120',
        prefixText: '৳ ',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      ),
      onChanged: (_) => onChanged?.call(),
    );
  }
}

