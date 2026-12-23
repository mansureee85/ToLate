import 'package:flutter/material.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../voice/voice_office_meal_parser.dart';

class VoiceOfficeMealCard extends StatelessWidget {
  final VoiceOfficeMealDraft draft;
  final List<String> payOptions;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateChanged;
  final double previousMonthPaid;
  final ValueChanged<VoiceOfficeMealDraft> onChanged;

  const VoiceOfficeMealCard({
    super.key,
    required this.draft,
    required this.payOptions,
    required this.selectedDate,
    required this.onDateChanged,
    this.previousMonthPaid = 0.0,
    required this.onChanged,
  });

  InputDecoration _boxDeco({String? prefixText, String? hintText, Widget? prefixIcon}) => InputDecoration(
        prefixText: prefixText,
        hintText: hintText,
        prefixIcon: prefixIcon,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.orange.shade200)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.orange.shade200)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.orange.shade700, width: 1.5)),
      );

  Widget _labeled(String label, Widget field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 4),
            child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.orange.shade900)),
          ),
          field,
        ],
      );

  @override
  Widget build(BuildContext context) {
    final safePay = payOptions.contains(draft.paidBy) ? draft.paidBy : payOptions.first;
    final updatedMonthPaid = previousMonthPaid + draft.amountPaid;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.orange.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Icon(draft.isBazar ? Icons.shopping_basket : Icons.restaurant, size: 19, color: Colors.orange.shade800),
            const SizedBox(width: 6),
            Text(
              draft.isBazar ? 'অফিস মিল বাজার (Office Meal Bazar)' : 'অফিস মিল ও খালার বিল (Office Meal)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Colors.orange.shade900),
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
                decoration: _boxDeco(prefixIcon: Icon(Icons.calendar_today, size: 17, color: Colors.orange.shade800)),
                child: Text(
                  DateFormatter.formatShortDate(selectedDate),
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (draft.isBazar) ...[
            _labeled(
              'বাজারের পরিমাণ (Bazar Amount ৳)',
              TextFormField(
                initialValue: draft.amountPaid > 0 ? draft.amountPaid.toStringAsFixed(0) : '',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: _boxDeco(prefixText: '৳ ', hintText: 'যেমন: 500'),
                onChanged: (v) => onChanged(draft.copyWith(amountPaid: double.tryParse(v.trim()) ?? 0)),
              ),
            ),
            const SizedBox(height: 10),
            _labeled(
              'বাজারের বিবরণ / নোট (ঐচ্ছিক)',
              TextFormField(
                initialValue: draft.note,
                decoration: _boxDeco(
                  hintText: 'যেমন: চাল, ডাল, তেল বা ১২ টা ডিম',
                  prefixIcon: Icon(Icons.notes, size: 18, color: Colors.orange.shade700),
                ),
                onChanged: (v) => onChanged(draft.copyWith(note: v)),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.orange.shade100),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'এই মাসে আগের জমা: ৳${previousMonthPaid.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 12, color: Colors.black87),
                  ),
                  Text(
                    'নতুন মোট: ৳${updatedMonthPaid.toStringAsFixed(0)}',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Colors.green.shade700),
                  ),
                ],
              ),
            ),
          ] else ...[
            Row(children: [
              Expanded(
                child: _labeled(
                  'মোট মিল (Total Meals)',
                  TextFormField(
                    initialValue: draft.totalMeals > 0 ? '${draft.totalMeals}' : '',
                    keyboardType: TextInputType.number,
                    decoration: _boxDeco(hintText: 'যেমন: 25'),
                    onChanged: (v) => onChanged(draft.copyWith(totalMeals: int.tryParse(v.trim()) ?? 0)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _labeled(
                  'মিল রেট (৳)',
                  TextFormField(
                    initialValue: draft.mealRate > 0 ? draft.mealRate.toStringAsFixed(0) : '',
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: _boxDeco(prefixText: '৳ '),
                    onChanged: (v) => onChanged(draft.copyWith(mealRate: double.tryParse(v.trim()) ?? 0)),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: _labeled(
                  'খালার বিল (৳)',
                  TextFormField(
                    initialValue: draft.khalaBill.toStringAsFixed(0),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: _boxDeco(prefixText: '৳ '),
                    onChanged: (v) => onChanged(draft.copyWith(khalaBill: double.tryParse(v.trim()) ?? 0)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _labeled(
                  'পরিশোধ (Amount Paid ৳)',
                  TextFormField(
                    initialValue: draft.amountPaid > 0 ? draft.amountPaid.toStringAsFixed(0) : '',
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: _boxDeco(prefixText: '৳ '),
                    onChanged: (v) => onChanged(draft.copyWith(amountPaid: double.tryParse(v.trim()) ?? 0)),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('মোট খরচ: ৳${draft.totalCost.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                Text(
                  draft.outstanding > 0
                      ? 'বাকি: ৳${draft.outstanding.toStringAsFixed(0)}'
                      : (draft.advance > 0 ? 'অগ্রিম: ৳${draft.advance.toStringAsFixed(0)}' : 'পরিশোধিত'),
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: draft.outstanding > 0 ? Colors.red.shade700 : Colors.green.shade700),
                ),
              ]),
            ),
          ],
          const SizedBox(height: 10),
          _labeled(
            'কোন অ্যাকাউন্ট থেকে (Payment Source)',
            DropdownButtonFormField<String>(
              value: safePay,
              isExpanded: true,
              decoration: _boxDeco(),
              items: payOptions.map((p) => DropdownMenuItem(value: p, child: Text(p, overflow: TextOverflow.ellipsis))).toList(),
              onChanged: (v) { if (v != null) onChanged(draft.copyWith(paidBy: v)); },
            ),
          ),
        ],
      ),
    );
  }
}
