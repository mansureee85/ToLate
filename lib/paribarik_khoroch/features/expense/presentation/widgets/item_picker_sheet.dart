import 'package:flutter/material.dart';

class ItemPickerSheet extends StatefulWidget {
  final List<String> recentItems;
  final ValueChanged<String> onSelected;

  const ItemPickerSheet({
    super.key,
    this.recentItems = const [],
    required this.onSelected,
  });

  @override
  State<ItemPickerSheet> createState() => _ItemPickerSheetState();
}

class _ItemPickerSheetState extends State<ItemPickerSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  static const List<String> commonItems = [
    'Rice',
    'Soyabean Oil',
    'Mustard Oil',
    'Fish',
    'Meat',
    'Chicken',
    'Beef',
    'Potato',
    'Onion',
    'Tomato',
    'Vegetables',
    'Eggs',
    'Milk',
    'Fruits',
    'Apple',
    'Banana',
    'Baby Milk',
    'Pampers',
    'Baby Food',
    'Medicine',
    'Doctor Consultation Fee',
    'School Tuition Fee',
    'School Books & Notebooks',
    'Bus Fare',
    'Rickshaw Fare',
    'Train Ticket',
    'Bike Octane/Petrol',
    'Bike Servicing',
    'Lunch / Meal',
    'Tea & Snacks',
    'Clothing / Dress',
    'Electricity Bill',
    'Mobile Recharge',
    'Internet Bill',
    'House Rent',
    'Household Cleanser / Soap',
    'Other',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = commonItems.where((it) {
      if (_query.isEmpty) return true;
      return it.toLowerCase().contains(_query.toLowerCase());
    }).toList();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Select or Search Item / আইটেম',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Type item name or search...',
                prefixIcon: const Icon(Icons.search, size: 20),
                contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
            const SizedBox(height: 12),
            if (widget.recentItems.isNotEmpty && _query.isEmpty) ...[
              const Text(
                'Recent Items (সম্প্রতি ব্যবহৃত):',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: widget.recentItems.take(8).map((it) {
                  return ActionChip(
                    label: Text(it, style: const TextStyle(fontSize: 12)),
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onSelected(it);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              const Divider(),
            ],
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: filtered.length,
                itemBuilder: (ctx, i) {
                  final it = filtered[i];
                  return ListTile(
                    title: Text(it),
                    onTap: () {
                      Navigator.pop(ctx);
                      widget.onSelected(it);
                    },
                  );
                },
              ),
            ),
            if (_query.isNotEmpty && !filtered.contains(_query)) ...[
              const Divider(),
              ListTile(
                leading: const Icon(Icons.add, color: Color(0xFF3F51B5)),
                title: Text('Use custom item: "$_query"'),
                onTap: () {
                  Navigator.pop(context);
                  widget.onSelected(_query);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

