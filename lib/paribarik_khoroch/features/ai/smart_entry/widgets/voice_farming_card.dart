import 'package:flutter/material.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../office/domain/office_farming_calculator.dart';
import '../../voice/voice_farming_parser.dart';

class VoiceFarmingCard extends StatelessWidget {
  final VoiceFarmingDraft draft;
  final List<String> cropOptions;
  final List<String> expenseTypeOptions;
  final List<String> payOptions;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateChanged;
  final ValueChanged<VoiceFarmingDraft> onChanged;

  const VoiceFarmingCard({
    super.key,
    required this.draft,
    required this.cropOptions,
    required this.expenseTypeOptions,
    required this.payOptions,
    required this.selectedDate,
    required this.onDateChanged,
    required this.onChanged,
  });

  InputDecoration _boxDeco({String? prefixText, String? hintText}) => InputDecoration(
        prefixText: prefixText,
        hintText: hintText,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.green.shade200)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.green.shade200)),
      );

  Widget _labeled(String label, Widget field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 4),
            child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.green.shade900)),
          ),
          field,
        ],
      );

  @override
  Widget build(BuildContext context) {
    final safePay = payOptions.contains(draft.paidBy) ? draft.paidBy : payOptions.first;
    final safeUnit = OfficeFarmingCalculator.harvestUnits.contains(draft.unit) ? draft.unit : 'kg';
    final qtyText = draft.quantity != null
        ? (draft.quantity! % 1 == 0 ? draft.quantity!.toInt().toString() : draft.quantity.toString())
        : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.green.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Icon(draft.isHarvest ? Icons.agriculture : Icons.eco, size: 19, color: Colors.green.shade800),
            const SizedBox(width: 6),
            Text(
              draft.isHarvest ? 'অফিস ফসল প্রাপ্তি (Harvest)' : 'অফিস কৃষি খরচ (Office Farming)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Colors.green.shade900),
            ),
          ]),
          const SizedBox(height: 12),
          _labeled(
            'তারিখ (Date)',
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: selectedDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (picked != null) onDateChanged(picked);
              },
              child: InputDecorator(
                decoration: _boxDeco().copyWith(
                  prefixIcon: const Icon(Icons.calendar_today, size: 17, color: Color(0xFF2E7D32)),
                ),
                child: Text(
                  DateFormatter.formatShortDate(selectedDate),
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _labeled(
            'ফসলের নাম',
            TextFormField(
              initialValue: draft.cropName,
              decoration: _boxDeco(hintText: 'যেমন: আদা, পেঁয়াজ'),
              onChanged: (v) {
                if (v.trim().isNotEmpty) onChanged(draft.copyWith(cropName: v.trim()));
              },
            ),
          ),
          const SizedBox(height: 10),
          if (!draft.isHarvest) ...[
            Row(children: [
              Expanded(
                child: _labeled(
                  'খরচ (৳)',
                  TextFormField(
                    initialValue: draft.amount > 0 ? draft.amount.toStringAsFixed(0) : '',
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: _boxDeco(prefixText: '৳ '),
                    onChanged: (v) => onChanged(draft.copyWith(amount: double.tryParse(v.trim()) ?? 0)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _labeled(
                  'খরচের খাত',
                  DropdownButtonFormField<String>(
                    value: expenseTypeOptions.contains(draft.expenseType) ? draft.expenseType : 'অন্যান্য',
                    isExpanded: true,
                    decoration: _boxDeco(),
                    items: expenseTypeOptions
                        .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13))))
                        .toList(),
                    onChanged: (v) { if (v != null) onChanged(draft.copyWith(expenseType: v)); },
                  ),
                ),
              ),
            ]),
            if (draft.expenseType == 'অন্যান্য') ...[
              const SizedBox(height: 10),
              _labeled(
                'অন্যান্য খরচের নাম (পরবর্তীতে ড্রপডাউনে যুক্ত হবে)',
                TextFormField(
                  initialValue: draft.customExpenseType,
                  decoration: _boxDeco(hintText: 'যেমন: ব্যাগ, বস্তা, দড়ি, বেড়া'),
                  onChanged: (v) => onChanged(draft.copyWith(customExpenseType: v)),
                ),
              ),
            ],
            if (draft.expenseType == 'মজুরি / লেবার') ...[
              const SizedBox(height: 10),
              _labeled(
                'কাজের বিবরণ (ঐচ্ছিক)',
                TextFormField(
                  initialValue: draft.note,
                  maxLines: 2,
                  decoration: _boxDeco(hintText: 'যেমন: কোদাল কোপানো, ১ জন, আধা বেলা'),
                  onChanged: (v) => onChanged(draft.copyWith(note: v)),
                ),
              ),
            ] else if (draft.expenseType != 'সেচ / পানি' && draft.expenseType != 'জমি প্রস্তুত') ...[
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  flex: 3,
                  child: _labeled(
                    'পরিমাণ (ঐচ্ছিক)',
                    TextFormField(
                      initialValue: qtyText,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: _boxDeco(hintText: 'যেমন: 1'),
                      onChanged: (v) => onChanged(draft.copyWith(quantity: double.tryParse(v.trim()))),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: _labeled(
                    'একক',
                    DropdownButtonFormField<String>(
                      value: safeUnit,
                      isExpanded: true,
                      decoration: _boxDeco(),
                      items: OfficeFarmingCalculator.harvestUnits.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                      onChanged: (v) { if (v != null) onChanged(draft.copyWith(unit: v)); },
                    ),
                  ),
                ),
              ]),
            ],
            const SizedBox(height: 10),
            _labeled(
              'কোন অ্যাকাউন্ট থেকে (Paid By)',
              DropdownButtonFormField<String>(
                value: safePay,
                isExpanded: true,
                decoration: _boxDeco(),
                items: payOptions.map((p) => DropdownMenuItem(value: p, child: Text(p, overflow: TextOverflow.ellipsis))).toList(),
                onChanged: (v) { if (v != null) onChanged(draft.copyWith(paidBy: v)); },
              ),
            ),
          ] else ...[
            Row(children: [
              Expanded(
                flex: 3,
                child: _labeled(
                  'ফসলের পরিমাণ',
                  TextFormField(
                    initialValue: qtyText,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: _boxDeco(hintText: 'যেমন: 3'),
                    onChanged: (v) => onChanged(draft.copyWith(quantity: double.tryParse(v.trim()))),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: _labeled(
                  'একক',
                  DropdownButtonFormField<String>(
                    value: safeUnit,
                    isExpanded: true,
                    decoration: _boxDeco(),
                    items: OfficeFarmingCalculator.harvestUnits.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                    onChanged: (v) { if (v != null) onChanged(draft.copyWith(unit: v)); },
                  ),
                ),
              ),
            ]),
          ],
        ],
      ),
    );
  }
}
