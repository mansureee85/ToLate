import 'package:flutter/material.dart';
import 'person_picker_sheet.dart';

class ForWhomSelector extends StatelessWidget {
  final String selectedPerson;
  final ValueChanged<String> onSelected;

  const ForWhomSelector({
    super.key,
    required this.selectedPerson,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          builder: (_) => PersonPickerSheet(
            selectedPerson: selectedPerson,
            onSelected: onSelected,
          ),
        );
      },
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'কার জন্য *',
          labelStyle: const TextStyle(fontWeight: FontWeight.w600),
          prefixIcon: const Icon(Icons.person, size: 16, color: Color(0xFF3F51B5)),
          prefixIconConstraints: const BoxConstraints(minWidth: 30),
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                selectedPerson,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
              ),
            ),
            const Icon(Icons.arrow_drop_down, size: 18, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}

