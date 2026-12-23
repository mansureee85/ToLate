import 'package:flutter/material.dart';

class ColorPresetGrid extends StatelessWidget {
  final String selectedColorHex;
  final ValueChanged<String> onSelect;

  static const List<Map<String, String>> presets = [
    {'name': 'Indigo (Default)', 'hex': '#3F51B5'},
    {'name': 'Ocean Blue', 'hex': '#1976D2'},
    {'name': 'Forest Green', 'hex': '#2E7D32'},
    {'name': 'Teal', 'hex': '#00796B'},
    {'name': 'Purple', 'hex': '#7B1FA2'},
    {'name': 'Classic Brown', 'hex': '#5D4037'},
  ];

  const ColorPresetGrid({
    super.key,
    required this.selectedColorHex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: presets.map((p) {
        final hex = p['hex']!;
        final name = p['name']!;
        final isSelected = hex.toUpperCase() == selectedColorHex.toUpperCase();
        final color = Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));

        return InkWell(
          onTap: () => onSelect(hex),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isSelected ? color.withOpacity(0.12) : const Color(0xFFF1F5F9),
              border: Border.all(
                color: isSelected ? color : Colors.transparent,
                width: 1.5,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(backgroundColor: color, radius: 7),
                const SizedBox(width: 6),
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected ? color : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

