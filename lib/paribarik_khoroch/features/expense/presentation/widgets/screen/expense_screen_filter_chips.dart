import 'package:flutter/material.dart';

class ExpenseScreenFilterChips extends StatelessWidget {
  final List<String> chips;
  final String? selectedFilter;
  final ValueChanged<String?> onSelected;

  const ExpenseScreenFilterChips({
    super.key,
    required this.chips,
    required this.selectedFilter,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: chips.map((chip) {
          final isSelected = chip == 'All' ? selectedFilter == null : selectedFilter == chip;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: FilterChip(
              label: Text(chip),
              selected: isSelected,
              onSelected: (_) => onSelected(chip == 'All' ? null : chip),
            ),
          );
        }).toList(),
      ),
    );
  }
}

