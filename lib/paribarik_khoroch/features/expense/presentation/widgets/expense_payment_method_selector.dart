import 'package:flutter/material.dart';
import '../../../../core/widgets/other_text_field.dart';

class ExpensePaymentMethodSelector extends StatelessWidget {
  final String selectedMethod;
  final ValueChanged<String> onSelected;
  final TextEditingController customController;

  static const List<String> standardMethods = [
    'Cash',
    'Bank Transfer',
    'Card',
    'Mobile Banking',
    'Other',
  ];

  const ExpensePaymentMethodSelector({
    super.key,
    required this.selectedMethod,
    required this.onSelected,
    required this.customController,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: standardMethods.contains(selectedMethod) ? selectedMethod : 'Other',
          decoration: const InputDecoration(labelText: 'Payment Method'),
          items: standardMethods
              .map((m) => DropdownMenuItem(value: m, child: Text(m)))
              .toList(),
          onChanged: (val) {
            if (val != null) onSelected(val);
          },
        ),
        if (selectedMethod == 'Other') ...[
          const SizedBox(height: 8),
          OtherTextField(
            controller: customController,
            label: 'Custom Payment Method',
            hint: 'e.g. Cheque, Coupon',
          ),
        ],
      ],
    );
  }
}

