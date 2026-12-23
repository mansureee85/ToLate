import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../office/constants/office_colleagues.dart';
import '../../voice/voice_quantity_parser.dart';
import '../../voice/voice_split_parser.dart';

class VoiceShoppingListCard extends StatelessWidget {
  final List<VoiceSplitItem> items;
  final List<String> memberOptions;
  final List<String> payOptions;
  final String defaultCategory;
  final String defaultPaidBy;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateChanged;
  final VoidCallback onChanged;

  const VoiceShoppingListCard({
    super.key,
    required this.items,
    required this.memberOptions,
    required this.payOptions,
    required this.defaultCategory,
    required this.defaultPaidBy,
    required this.selectedDate,
    required this.onDateChanged,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final total = items.fold(0.0, (s, e) => s + e.amount);
    final safeDefaultPay = payOptions.contains(defaultPaidBy) ? defaultPaidBy : payOptions.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary.withOpacity(0.25)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'বাজার / কেনাকাটার তালিকা (${items.length}টি • মোট ৳${total.toStringAsFixed(0)})',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
                ),
              ),
              InkWell(
                onTap: () async {
                  final p = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (p != null) onDateChanged(p);
                },
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.calendar_today, size: 14, color: AppColors.primary),
                  const SizedBox(width: 4),
                  Text(DateFormatter.formatShortDate(selectedDate), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
                ]),
              ),
            ],
          ),
        ),
        ...items.asMap().entries.map((entry) => _buildItemCard(entry.key, entry.value, safeDefaultPay)),
      ],
    );
  }

  Widget _buildItemCard(int idx, VoiceSplitItem item, String safeDefaultPay) {
    final memberOpts = {...memberOptions, item.forWhom}.toList();
    final rowPay = (item.paidBy != null && payOptions.contains(item.paidBy)) ? item.paidBy! : safeDefaultPay;
    final rowPayOpts = {...payOptions, rowPay}.toList();
    final unitPrice = (item.quantity != null && item.quantity! > 0 && item.amount > 0)
        ? '৳${(item.amount / item.quantity!).toStringAsFixed(0)}/${item.unit ?? 'pcs'}'
        : null;

    return Card(
      elevation: 1.5,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('আইটেম #${idx + 1}${unitPrice != null ? ' • $unitPrice' : ''}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: AppColors.primary)),
              if (items.length > 1)
                InkWell(
                  onTap: () { items.removeAt(idx); onChanged(); },
                  child: const Icon(Icons.close, size: 18, color: Colors.redAccent),
                ),
            ]),
            const SizedBox(height: 8),
            TextFormField(
              initialValue: item.item,
              decoration: const InputDecoration(labelText: 'Item / বিবরণ', isDense: true, border: OutlineInputBorder()),
              onChanged: (v) => item.item = v,
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  initialValue: item.amount.toStringAsFixed(0),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'টাকা (৳)',
                    prefixText: '৳',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) { item.amount = double.tryParse(v.trim()) ?? 0; onChanged(); },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 3,
                child: TextFormField(
                  initialValue: item.quantity != null ? (item.quantity! % 1 == 0 ? item.quantity!.toInt().toString() : item.quantity.toString()) : '',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'পরিমাণ',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) { item.quantity = double.tryParse(v.trim()); onChanged(); },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<String>(
                  value: VoiceQuantityParser.units.contains(item.unit) ? item.unit : 'pcs',
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'একক',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                    border: OutlineInputBorder(),
                  ),
                  items: VoiceQuantityParser.units.map((u) => DropdownMenuItem(value: u, child: Text(u, style: const TextStyle(fontSize: 12)))).toList(),
                  onChanged: (v) { item.unit = v; onChanged(); },
                ),
              ),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: item.forWhom,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'For Whom / খাত', isDense: true, border: OutlineInputBorder()),
                  items: memberOpts.map((m) => DropdownMenuItem(value: m, child: Text(m, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)))).toList(),
                  onChanged: (v) { if (v != null) { item.forWhom = v; onChanged(); } },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Builder(builder: (_) {
                  final catVal = (item.category != null && item.category!.trim().isNotEmpty) ? item.category!.trim() : defaultCategory;
                  final catOpts = {...OfficeColleagues.voiceCategories, catVal}.toList();
                  return DropdownButtonFormField<String>(
                    value: catVal,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Category', isDense: true, border: OutlineInputBorder()),
                    items: catOpts.map((c) => DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)))).toList(),
                    onChanged: (v) { if (v != null) { item.category = v; onChanged(); } },
                  );
                }),
              ),
            ]),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: rowPay,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Paid By / পেমেন্ট মাধ্যম', isDense: true, border: OutlineInputBorder()),
              items: rowPayOpts.map((p) => DropdownMenuItem(value: p, child: Text(p, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)))).toList(),
              onChanged: (v) { if (v != null) { item.paidBy = v; onChanged(); } },
            ),
          ],
        ),
      ),
    );
  }
}
