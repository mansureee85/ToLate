import 'package:flutter/material.dart';

class UnitPickerSheet extends StatelessWidget {
  final String? selectedUnit;
  final ValueChanged<String> onSelected;

  const UnitPickerSheet({
    super.key,
    this.selectedUnit,
    required this.onSelected,
  });

  static const List<String> units = [
    'kg',
    'gram',
    'liter',
    'ml',
    'pc',
    'piece',
    'packet',
    'bottle',
    'dozen',
    'pair',
    'box',
    'set',
    'meter',
    'feet',
    'trip',
    'meal',
    'day',
    'month',
    'unit',
    'Other',
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Select Unit / একক নির্বাচন করুন',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: units.length,
                itemBuilder: (ctx, i) {
                  final u = units[i];
                  final isSelected = u == selectedUnit;
                  return ListTile(
                    title: Text(u, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                    trailing: isSelected ? const Icon(Icons.check, color: Color(0xFF3F51B5)) : null,
                    onTap: () {
                      Navigator.pop(ctx);
                      onSelected(u);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

