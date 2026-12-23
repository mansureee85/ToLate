import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../constants/office_expense_constants.dart';

class OfficeExpenseItemSelector extends StatelessWidget {
  final String subcategory;
  final TextEditingController itemController;
  final VoidCallback onSelectionChanged;

  const OfficeExpenseItemSelector({
    super.key,
    required this.subcategory,
    required this.itemController,
    required this.onSelectionChanged,
  });

  @override
  Widget build(BuildContext context) {
    final items = OfficeExpenseConstants.categoryItems[subcategory];
    if (items == null) {
      return CustomTextField(
        controller: itemController,
        label: 'Item Name / Description (e.g. Paper, Pen, Napkin)',
        hint: 'Type custom item name',
        prefixIcon: Icons.description_outlined,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          decoration: const InputDecoration(
            labelText: 'Select Item / Expense Name',
            prefixIcon: Icon(Icons.list_alt, size: 20),
          ),
          items: items.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
          onChanged: (val) {
            if (val != null) {
              if (val == 'Other') {
                itemController.clear();
              } else {
                itemController.text = val;
              }
              onSelectionChanged();
            }
          },
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: items
              .where((item) => item != 'Other')
              .take(5)
              .map((item) => ActionChip(
                    label: Text(item, style: const TextStyle(fontSize: 12)),
                    backgroundColor: itemController.text == item
                        ? AppColors.primary.withValues(alpha: 0.15)
                        : null,
                    onPressed: () {
                      itemController.text = item;
                      onSelectionChanged();
                    },
                  ))
              .toList(),
        ),
        const SizedBox(height: 12),
        CustomTextField(
          controller: itemController,
          label: 'Item Name / Description (e.g. Paper, Pen, Napkin)',
          hint: 'Type custom item name or select above',
          prefixIcon: Icons.description_outlined,
        ),
      ],
    );
  }
}
