import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AmountField extends StatelessWidget {
  final TextEditingController controller;
  final String? Function(String?)? validator;

  const AmountField({
    super.key,
    required this.controller,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
      ],
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Color(0xFF1A1A1A), // Never red for standard amount
      ),
      decoration: InputDecoration(
        labelText: 'Total Amount / মোট টাকা *',
        hintText: '0.00',
        prefixIcon: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Text(
            '৳',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A1A),
            ),
          ),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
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

