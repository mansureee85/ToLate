import 'package:flutter/material.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/other_text_field.dart';

class ExpenseQuantityUnitSelector extends StatelessWidget {
  final TextEditingController quantityController;
  final TextEditingController unitPriceController;
  final TextEditingController customUnitController;
  final String selectedUnit;
  final ValueChanged<String> onUnitChanged;
  final VoidCallback onCalculateAmount;

  static const List<String> defaultUnits = [
    'kg',
    'gram',
    'liter',
    'ml',
    'pc',
    'packet',
    'bottle',
    'dozen',
    'pair',
    'box',
    'set',
    'meter',
    'feet',
    'trip',
    'meal',
    'day',
    'month',
    'unit',
    'Other',
  ];

  const ExpenseQuantityUnitSelector({
    super.key,
    required this.quantityController,
    required this.unitPriceController,
    required this.customUnitController,
    required this.selectedUnit,
    required this.onUnitChanged,
    required this.onCalculateAmount,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: CustomTextField(
                controller: quantityController,
                label: 'Quantity',
                hint: '0',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => onCalculateAmount(),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              flex: 4,
              child: DropdownButtonFormField<String>(
                initialValue: defaultUnits.contains(selectedUnit) ? selectedUnit : 'Other',
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Unit',
                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                ),
                items: defaultUnits
                    .map((u) => DropdownMenuItem(value: u, child: Text(u, overflow: TextOverflow.ellipsis)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) onUnitChanged(val);
                },
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              flex: 5,
              child: CustomTextField(
                controller: unitPriceController,
                label: 'Unit Price (৳)',
                hint: '0',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => onCalculateAmount(),
              ),
            ),
          ],
        ),
        if (selectedUnit == 'Other') ...[
          const SizedBox(height: 8),
          OtherTextField(
            controller: customUnitController,
            label: 'Custom Unit',
            hint: 'e.g. sack, tin, bundle',
          ),
        ],
      ],
    );
  }
}

