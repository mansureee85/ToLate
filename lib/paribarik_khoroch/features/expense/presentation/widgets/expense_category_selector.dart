import 'package:flutter/material.dart';
import '../../../../core/widgets/other_text_field.dart';

class ExpenseCategorySelector extends StatelessWidget {
  final String selectedCategory;
  final ValueChanged<String> onSelected;
  final TextEditingController customController;
  final List<String> availableCategories;

  const ExpenseCategorySelector({
    super.key,
    required this.selectedCategory,
    required this.onSelected,
    required this.customController,
    required this.availableCategories,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: availableCategories.contains(selectedCategory) ? selectedCategory : 'Other',
          decoration: const InputDecoration(labelText: 'Category'),
          items: availableCategories
              .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
              .toList(),
          onChanged: (val) {
            if (val != null) onSelected(val);
          },
        ),
        if (selectedCategory == 'Other') ...[
          const SizedBox(height: 8),
          OtherTextField(
            controller: customController,
            label: 'Custom Category',
            hint: 'e.g. Renovation, Gift, Charity',
          ),
        ],
      ],
    );
  }
}

