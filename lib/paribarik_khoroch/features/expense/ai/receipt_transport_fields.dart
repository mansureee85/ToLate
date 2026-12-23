import 'package:flutter/material.dart';
import '../../../shared/widgets/transport_location_field.dart';
import '../presentation/widgets/dynamic_category_fields.dart';
import 'receipt_parser.dart';

class ReceiptTransportFields extends StatefulWidget {
  final ReceiptLineItem item;
  final InputDecoration Function({String? prefixText, String? hintText, Widget? prefixIcon}) boxDeco;
  final VoidCallback onChanged;

  const ReceiptTransportFields({
    super.key,
    required this.item,
    required this.boxDeco,
    required this.onChanged,
  });

  @override
  State<ReceiptTransportFields> createState() => _ReceiptTransportFieldsState();
}

class _ReceiptTransportFieldsState extends State<ReceiptTransportFields> {
  late final TextEditingController _itemCtrl;
  final _fromCtrl = TextEditingController();
  final _toCtrl = TextEditingController();
  String _selectedBase = '';

  @override
  void initState() {
    super.initState();
    _itemCtrl = TextEditingController(text: widget.item.item);
    _prefill(widget.item.item.trim());
  }

  void _prefill(String raw) {
    final paren = RegExp(r'^(.+?)\s*\((.+?)\s*(?:➔|→|->)\s*(.+?)\)$').firstMatch(raw);
    if (paren != null) {
      _selectedBase = paren.group(1)!.trim();
      _fromCtrl.text = paren.group(2)!.trim();
      _toCtrl.text = paren.group(3)!.trim();
      return;
    }
    final arrow = RegExp(r'^(.+?)\s*(?:➔|→|->)\s*(.+?)(?:\s*\(([^)]+)\))?$').firstMatch(raw);
    if (arrow != null) {
      _fromCtrl.text = arrow.group(1)!.trim();
      _toCtrl.text = arrow.group(2)!.trim();
      _selectedBase = (arrow.group(3) ?? '').trim();
    }
  }

  void _syncItem() {
    final from = _fromCtrl.text.trim();
    final to = _toCtrl.text.trim();
    final base = _selectedBase.isNotEmpty ? _selectedBase : 'Transport';
    final next = (from.isNotEmpty && to.isNotEmpty)
        ? '$base ($from ➔ $to)'
        : (from.isNotEmpty || to.isNotEmpty)
            ? '$base (${from.isNotEmpty ? from : to})'
            : base;
    _itemCtrl.text = next;
    widget.item.item = next;
    widget.onChanged();
  }

  @override
  void dispose() {
    _itemCtrl.dispose();
    _fromCtrl.dispose();
    _toCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chips = DynamicCategoryFields.quickChipsFor('Transport');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: chips.map((chip) {
            final selected = _selectedBase.toLowerCase() == chip.toLowerCase() ||
                _itemCtrl.text.toLowerCase().startsWith(chip.toLowerCase());
            return ChoiceChip(
              label: Text(chip, style: const TextStyle(fontSize: 11.5)),
              visualDensity: VisualDensity.compact,
              selected: selected,
              onSelected: (_) {
                setState(() => _selectedBase = chip);
                _syncItem();
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TransportLocationField(
                controller: _fromCtrl,
                decoration: widget.boxDeco(hintText: 'কোথা থেকে (যেমন: ঢাকা)'),
                onChanged: (_) => _syncItem(),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Icon(Icons.arrow_forward, size: 17, color: Colors.teal),
            ),
            Expanded(
              child: TransportLocationField(
                controller: _toCtrl,
                decoration: widget.boxDeco(hintText: 'কোথায় (যেমন: রাজশাহী)'),
                onChanged: (_) => _syncItem(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _itemCtrl,
          decoration: widget.boxDeco(hintText: 'যাতায়াতের বিবরণ'),
          onChanged: (v) {
            widget.item.item = v;
            widget.onChanged();
          },
        ),
      ],
    );
  }
}
