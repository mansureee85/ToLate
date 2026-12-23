import 'package:flutter/material.dart';
import 'category_picker_sheet.dart';

class CategorySelector extends StatelessWidget {
  final String? forWhom;
  final String selectedCategory;
  final ValueChanged<String> onSelected;

  const CategorySelector({
    super.key,
    this.forWhom,
    required this.selectedCategory,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          builder: (_) => CategoryPickerSheet(
            forWhom: forWhom,
            selectedCategory: selectedCategory,
            onSelected: onSelected,
          ),
        );
      },
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Category / ক্যাটাগরি *',
          prefixIcon: const Icon(Icons.category, size: 20),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              selectedCategory,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            const Icon(Icons.arrow_drop_down, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}

