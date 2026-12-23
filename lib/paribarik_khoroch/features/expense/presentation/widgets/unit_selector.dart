import 'package:flutter/material.dart';
import 'unit_picker_sheet.dart';

class UnitSelector extends StatelessWidget {
  final String selectedUnit;
  final ValueChanged<String> onSelected;

  const UnitSelector({
    super.key,
    required this.selectedUnit,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          builder: (_) => UnitPickerSheet(
            selectedUnit: selectedUnit,
            onSelected: onSelected,
          ),
        );
      },
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'একক',
          labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                selectedUnit,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
            const Icon(Icons.arrow_drop_down, size: 18, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}

