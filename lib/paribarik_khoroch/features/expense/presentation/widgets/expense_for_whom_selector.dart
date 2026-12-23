import 'package:flutter/material.dart';
import '../../../../core/widgets/other_text_field.dart';

class ExpenseForWhomSelector extends StatelessWidget {
  final String selectedForWhom;
  final ValueChanged<String> onSelected;
  final TextEditingController customController;
  final List<String> familyMembers;

  const ExpenseForWhomSelector({
    super.key,
    required this.selectedForWhom,
    required this.onSelected,
    required this.customController,
    required this.familyMembers,
  });

  @override
  Widget build(BuildContext context) {
    final options = [
      ...familyMembers,
      'Family',
      'Office',
      'Other',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: options.contains(selectedForWhom) ? selectedForWhom : 'Other',
          decoration: const InputDecoration(labelText: 'For Whom / কার জন্য খরচ'),
          items: options
              .map((name) => DropdownMenuItem(value: name, child: Text(name)))
              .toList(),
          onChanged: (val) {
            if (val != null) onSelected(val);
          },
        ),
        if (selectedForWhom == 'Other') ...[
          const SizedBox(height: 8),
          OtherTextField(
            controller: customController,
            label: 'Custom Person / Beneficiary',
            hint: 'e.g. Relative, Neighbor, Guest',
          ),
        ],
      ],
    );
  }
}

