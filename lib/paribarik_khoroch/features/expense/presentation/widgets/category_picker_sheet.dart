import 'package:flutter/material.dart';

class CategoryPickerSheet extends StatefulWidget {
  final String? forWhom;
  final String? selectedCategory;
  final ValueChanged<String> onSelected;

  const CategoryPickerSheet({
    super.key,
    this.forWhom,
    this.selectedCategory,
    required this.onSelected,
  });

  @override
  State<CategoryPickerSheet> createState() => _CategoryPickerSheetState();
}

class _CategoryPickerSheetState extends State<CategoryPickerSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  List<String> _getCategoriesForPerson(String? person) {
    switch (person) {
      case 'Sarmin Khatun':
      case 'Sharmin Khatun':
        return ['Personal', 'Mobile Recharge', 'Medicine', 'Clothing', 'Care/Beauty', 'Food', 'Transport & Ticket', 'Other'];
      case 'Samia Rahman':
        return ['Education', 'Mobile Recharge', 'Clothing', 'Medical', 'Food', 'Transport & Ticket', 'Other'];
      case 'Saria Rahman':
        return ['Education', 'Mobile Recharge', 'Medical', 'Clothing', 'Food', 'Transport & Ticket', 'Other'];
      case 'Mayaz Rahman':
        return ['Baby Care', 'Pampers', 'Food', 'Medical', 'Clothing', 'Other'];
      case 'Majibur Rahman (Abba)':
        return ['Mobile Recharge', 'Transport & Ticket', 'Monthly Support', 'Medical', 'Food', 'Other'];
      case 'Manjarul (Vatija)':
        return ['Mobile Recharge', 'Food', 'Education', 'Medical', 'Clothing', 'Transport & Ticket', 'Other'];
      case 'Mansur Rahman':
        return [
          'Transport & Ticket',
          'Mobile Recharge',
          'Bike (Fuel & Servicing)',
          'Food',
          'Tea/Coffee',
          'Snacks',
          'Clothing',
          'Medicine',
          'Personal Purchase',
          'Bank & Card Charges',
          'Tax & Government Fees',
          'Other'
        ];
      case 'Office':
        return ['Transport & Ticket', 'Mobile Recharge', 'Food', 'Purchase', 'Official Travel', 'Miscellaneous', 'Other'];
      case 'Family':
      default:
        return [
          'Grocery',
          'Vegetables',
          'Fruits',
          'Fish',
          'Meat',
          'Rice',
          'Oil',
          'Onion',
          'Mobile Recharge',
          'Transport & Ticket',
          'Utility / Internet',
          'Household',
          'Baby Care',
          'Pampers',
          'Medicine',
          'Clothing',
          'Education',
          'Other',
        ];
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = _getCategoriesForPerson(widget.forWhom);
    final filtered = list.where((c) {
      if (_query.isEmpty) return true;
      return c.toLowerCase().contains(_query.toLowerCase());
    }).toList();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Select Category / ক্যাটাগরি',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search category...',
                prefixIcon: const Icon(Icons.search, size: 20),
                contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: filtered.length,
                itemBuilder: (ctx, i) {
                  final c = filtered[i];
                  final isSelected = c == widget.selectedCategory;
                  return ListTile(
                    title: Text(c, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                    trailing: isSelected ? const Icon(Icons.check, color: Color(0xFF3F51B5)) : null,
                    onTap: () {
                      Navigator.pop(ctx);
                      widget.onSelected(c);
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

