import 'package:flutter/material.dart';
import 'item_picker_sheet.dart';

class ItemSelector extends StatelessWidget {
  final TextEditingController controller;
  final List<String> recentItems;
  final ValueChanged<String> onSelected;

  const ItemSelector({
    super.key,
    required this.controller,
    this.recentItems = const [],
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: 'Item / খরচের নাম *',
        hintText: 'e.g. Rice, Medicine, School fee',
        prefixIcon: const Icon(Icons.shopping_bag_outlined, size: 20),
        suffixIcon: IconButton(
          icon: const Icon(Icons.list_alt, size: 20, color: Color(0xFF3F51B5)),
          tooltip: 'Select from list / recent items',
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => ItemPickerSheet(
                recentItems: recentItems,
                onSelected: (val) {
                  controller.text = val;
                  onSelected(val);
                },
              ),
            );
          },
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      validator: (v) {
        if (v == null || v.trim().isEmpty) return 'Item name is required / খরচের নাম দিন';
        return null;
      },
    );
  }
}

