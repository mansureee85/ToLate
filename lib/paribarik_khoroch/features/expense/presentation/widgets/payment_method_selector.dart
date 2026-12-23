import 'package:flutter/material.dart';

class PaymentMethodSelector extends StatelessWidget {
  final String selectedPaymentMethod;
  final ValueChanged<String> onSelected;

  static const List<String> standardMethods = [
    'Cash',
    'Bank Transfer',
    'Card',
    'Mobile Banking',
    'Other',
  ];

  const PaymentMethodSelector({
    super.key,
    required this.selectedPaymentMethod,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: standardMethods.contains(selectedPaymentMethod) ? selectedPaymentMethod : 'Other',
      decoration: InputDecoration(
        labelText: 'Payment Method / পেমেন্ট মাধ্যম *',
        prefixIcon: const Icon(Icons.payment, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      items: standardMethods.map((m) {
        return DropdownMenuItem<String>(
          value: m,
          child: Text(m),
        );
      }).toList(),
      onChanged: (val) {
        if (val != null) onSelected(val);
      },
    );
  }
}

