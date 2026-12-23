import 'package:flutter/material.dart';
import '../../../../shared/widgets/transport_location_field.dart';

enum ExpenseFormKind { bazar, mobileRecharge, transportTicket, general }

class DynamicCategoryFields extends StatefulWidget {
  final String category;
  final ExpenseFormKind kind;
  final TextEditingController itemController;
  final TextEditingController noteController;
  final VoidCallback onChanged;

  const DynamicCategoryFields({
    super.key,
    required this.category,
    required this.kind,
    required this.itemController,
    required this.noteController,
    required this.onChanged,
  });

  static const _bazarCategories = {
    'grocery', 'vegetables', 'fruits', 'fish', 'meat', 'rice', 'oil', 'onion', 'office meal',
  };

  static ExpenseFormKind resolveKind(String category) {
    final c = category.trim().toLowerCase();
    if (c.contains('recharge') || c.contains('mobile')) return ExpenseFormKind.mobileRecharge;
    if (c.contains('transport') || c.contains('ticket') || c.contains('travel')) return ExpenseFormKind.transportTicket;
    if (_bazarCategories.contains(c)) return ExpenseFormKind.bazar;
    return ExpenseFormKind.general;
  }

  static List<String> quickChipsFor(String category) {
    final c = category.trim().toLowerCase();
    if (c.contains('recharge') || c.contains('mobile')) return const ['GP Recharge', 'Robi Recharge', 'Banglalink Recharge', 'Airtel Recharge', 'Teletalk Recharge', 'Internet Pack'];
    if (c.contains('transport') || c.contains('ticket') || c.contains('travel')) return const ['Train Ticket', 'Bus Ticket', 'Auto / Rickshaw', 'CNG / Ride', 'Air Ticket'];
    if (c.contains('pamper') || c.contains('baby')) return const ['Pampers Diaper', 'Baby Wipes', 'Baby Milk / Formula', 'Baby Lotion / Oil', 'Baby Food'];
    if (c.contains('medic')) return const ['Medicine', 'Doctor Visit', 'Lab Test', 'Syrup / Vitamin', 'Pharmacy'];
    if (c.contains('education')) return const ['School Fee', 'Tuition / Coaching', 'Books & Khata', 'Exam Fee', 'School Van'];
    if (c.contains('bike') || c.contains('fuel')) return const ['Octane / Petrol', 'Engine Oil (Mobil)', 'Bike Servicing', 'Parts / Tire', 'Bike Wash'];
    if (c.contains('utility') || c.contains('internet')) return const ['Internet / WiFi Bill', 'Electricity Bill', 'Gas Bill', 'Water Bill'];
    if (c.contains('cloth')) return const ['Shirt / Pant', 'Kids Dress', 'Panjabi / Saree', 'Shoes / Sandal', 'Tailoring'];
    if (c.contains('food') || c.contains('snack') || c.contains('tea')) return const ['Breakfast', 'Lunch', 'Dinner', 'Tea & Snacks', 'Restaurant'];
    if (c.contains('support')) return const ['Abba Monthly Support', 'Family Support', 'Medical Support', 'Gift'];
    if (c.contains('personal') || c.contains('care') || c.contains('beauty')) return const ['Cosmetics / Care', 'Salon / Haircut', 'Personal Item', 'Gift'];
    if (c.contains('bank') || c.contains('tax')) return const ['Card Fee / Charge', 'Bank Charge', 'Govt Fee / Tax'];
    return const [];
  }

  @override
  State<DynamicCategoryFields> createState() => _DynamicCategoryFieldsState();
}

class _DynamicCategoryFieldsState extends State<DynamicCategoryFields> {
  final _fromCtrl = TextEditingController();
  final _toCtrl = TextEditingController();
  String _selectedBase = '';

  @override
  void initState() {
    super.initState();
    if (widget.kind == ExpenseFormKind.transportTicket) {
      _prefillRouteFromItem(widget.itemController.text.trim());
    }
  }

  void _prefillRouteFromItem(String raw) {
    if (raw.isEmpty) return;
    // Format 1: "Train Ticket (ঢাকা ➔ রাজশাহী)"
    final parenRoute = RegExp(r'^(.+?)\s*\((.+?)\s*(?:➔|→|->)\s*(.+?)\)$').firstMatch(raw);
    if (parenRoute != null) {
      _selectedBase = parenRoute.group(1)!.trim();
      _fromCtrl.text = parenRoute.group(2)!.trim();
      _toCtrl.text = parenRoute.group(3)!.trim();
      return;
    }
    // Format 2: "নদীর ঘাট → রাজশাহী বাসা পর্যন্ত (Auto)" or "নদীর ঘাট → রাজশাহী"
    final arrowRoute = RegExp(r'^(.+?)\s*(?:➔|→|->)\s*(.+?)(?:\s*\(([^)]+)\))?$').firstMatch(raw);
    if (arrowRoute != null) {
      _fromCtrl.text = arrowRoute.group(1)!.trim();
      _toCtrl.text = arrowRoute.group(2)!.trim();
      final mode = (arrowRoute.group(3) ?? '').trim().toLowerCase();
      if (mode.contains('train')) _selectedBase = 'Train Ticket';
      if (mode.contains('bus')) _selectedBase = 'Bus Ticket';
      if (mode.contains('auto') || mode.contains('rickshaw')) _selectedBase = 'Auto / Rickshaw';
      if (mode.contains('cng') || mode.contains('uber') || mode.contains('ride')) _selectedBase = 'CNG / Ride';
      if (mode.contains('air')) _selectedBase = 'Air Ticket';
    }
  }

  @override
  void dispose() {
    _fromCtrl.dispose();
    _toCtrl.dispose();
    super.dispose();
  }

  void _syncRouteItem() {
    final from = _fromCtrl.text.trim();
    final to = _toCtrl.text.trim();
    final base = _selectedBase.isNotEmpty ? _selectedBase : 'Ticket';
    if (from.isNotEmpty && to.isNotEmpty) {
      widget.itemController.text = '$base ($from ➔ $to)';
    } else if (from.isNotEmpty || to.isNotEmpty) {
      widget.itemController.text = '$base (${from.isNotEmpty ? from : to})';
    } else if (_selectedBase.isNotEmpty) {
      widget.itemController.text = _selectedBase;
    }
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final chips = DynamicCategoryFields.quickChipsFor(widget.category);
    final showRoute = widget.kind == ExpenseFormKind.transportTicket;
    final current = widget.itemController.text.trim();
    final icon = widget.kind == ExpenseFormKind.mobileRecharge
        ? Icons.phone_android
        : (showRoute ? Icons.confirmation_number_outlined : Icons.shopping_bag_outlined);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (chips.isNotEmpty) ...[
          Text('${widget.category} — দ্রুত বেছে নিন:', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: chips.map((chip) {
              final selected = (_selectedBase.isNotEmpty && _selectedBase.toLowerCase() == chip.toLowerCase()) ||
                  current.toLowerCase().startsWith(chip.toLowerCase());
              return ChoiceChip(
                label: Text(chip, style: const TextStyle(fontSize: 12)),
                selected: selected,
                onSelected: (_) {
                  _selectedBase = chip;
                  if (showRoute && (_fromCtrl.text.isNotEmpty || _toCtrl.text.isNotEmpty)) {
                    _syncRouteItem();
                  } else {
                    widget.itemController.text = chip;
                    widget.onChanged();
                  }
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
        ],
        if (showRoute) ...[
          Row(children: [
            Expanded(
              child: TransportLocationField(
                controller: _fromCtrl,
                labelText: 'কোথা থেকে',
                hintText: 'ঢাকা',
                onChanged: (_) => _syncRouteItem(),
              ),
            ),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.arrow_forward, size: 18, color: Colors.teal)),
            Expanded(
              child: TransportLocationField(
                controller: _toCtrl,
                labelText: 'কোথায়',
                hintText: 'রাজশাহী',
                onChanged: (_) => _syncRouteItem(),
              ),
            ),
          ]),
          const SizedBox(height: 10),
        ],
        TextFormField(
          controller: widget.itemController,
          decoration: InputDecoration(
            labelText: 'খরচের বিবরণ (Item) *',
            hintText: 'যেমন: ${chips.isNotEmpty ? chips.first : widget.category}',
            prefixIcon: Icon(icon, size: 20),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'বিবরণ লিখুন' : null,
          onChanged: (_) => widget.onChanged(),
        ),
      ],
    );
  }
}
