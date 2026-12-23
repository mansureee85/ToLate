import 'package:flutter/material.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../office/constants/office_colleagues.dart';

class OfficeColleaguesSelector extends StatelessWidget {
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;

  const OfficeColleaguesSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final available = OfficeColleagues.all.where((n) => !selected.contains(n)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          value: null,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'সাথে কে কে ছিলেন / কে কে খেয়েছি (অফিস সহকর্মী)',
            hintText: 'সহকর্মীর নাম বেছে নিন',
            prefixIcon: Icon(Icons.groups_outlined, size: 19, color: BrandColors.primary),
            border: OutlineInputBorder(),
          ),
          items: available
              .map((name) => DropdownMenuItem(value: name, child: Text(name, overflow: TextOverflow.ellipsis)))
              .toList(),
          onChanged: (val) {
            if (val == null) return;
            if (val == 'সবাই মিলে') {
              onChanged(['সবাই মিলে']);
            } else {
              final next = [...selected.where((s) => s != 'সবাই মিলে'), val];
              onChanged(next);
            }
          },
        ),
        if (selected.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: selected.map((name) {
              return InputChip(
                label: Text(name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                avatar: const Icon(Icons.person, size: 15, color: BrandColors.primary),
                backgroundColor: BrandColors.primary.withOpacity(0.1),
                deleteIconColor: Colors.redAccent,
                visualDensity: VisualDensity.compact,
                onDeleted: () => onChanged(selected.where((s) => s != name).toList()),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}
