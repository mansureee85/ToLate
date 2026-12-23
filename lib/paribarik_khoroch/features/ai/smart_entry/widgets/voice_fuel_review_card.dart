import 'package:flutter/material.dart';
import '../../../../core/utils/date_formatter.dart';
import 'office_reimbursable_question_box.dart';

class VoiceFuelReviewCard extends StatelessWidget {
  final TextEditingController amountController;
  final TextEditingController qtyController;
  final TextEditingController noteController;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateChanged;
  final String purpose;
  final String paidBy;
  final List<String> payOptions;
  final bool isReimbursable;
  final ValueChanged<String> onPurposeChanged;
  final ValueChanged<String> onPaidByChanged;
  final ValueChanged<bool> onReimbursableChanged;

  const VoiceFuelReviewCard({
    super.key,
    required this.amountController,
    required this.qtyController,
    required this.noteController,
    required this.selectedDate,
    required this.onDateChanged,
    required this.purpose,
    required this.paidBy,
    required this.payOptions,
    required this.isReimbursable,
    required this.onPurposeChanged,
    required this.onPaidByChanged,
    required this.onReimbursableChanged,
  });

  static const purposes = ['Personal', 'Office', 'Family', 'Office + Personal'];

  @override
  Widget build(BuildContext context) {
    final safePurpose = purposes.contains(purpose) ? purpose : 'Personal';
    final safePaidBy = payOptions.contains(paidBy) ? paidBy : payOptions.first;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'জ্বালানি / বাইক খরচ (Amount ৳)', prefixText: '৳ ', border: OutlineInputBorder()),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: qtyController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'লিটার (ঐচ্ছিক)', suffixText: 'L', border: OutlineInputBorder()),
                ),
              ),
            ]),
            const SizedBox(height: 14),
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(context: context, initialDate: selectedDate, firstDate: DateTime(2020), lastDate: DateTime.now().add(const Duration(days: 365)));
                if (picked != null) onDateChanged(picked);
              },
              child: InputDecorator(
                decoration: const InputDecoration(labelText: 'তারিখ (Date)', prefixIcon: Icon(Icons.calendar_today, size: 18), border: OutlineInputBorder()),
                child: Text(DateFormatter.formatShortDate(selectedDate), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: safePurpose,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'উদ্দেশ্য (Purpose)', border: OutlineInputBorder()),
              items: purposes.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
              onChanged: (val) { if (val != null) onPurposeChanged(val); },
            ),
            if (safePurpose == 'Office')
              OfficeReimbursableQuestionBox(isReimbursable: isReimbursable, onChanged: onReimbursableChanged),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: safePaidBy,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'কোন অ্যাকাউন্ট থেকে (Paid From)', border: OutlineInputBorder()),
              items: payOptions.map((p) => DropdownMenuItem(value: p, child: Text(p, overflow: TextOverflow.ellipsis))).toList(),
              onChanged: (val) { if (val != null) onPaidByChanged(val); },
            ),
            const SizedBox(height: 14),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(labelText: 'বিবরণ / নোট (Item / Note)', border: OutlineInputBorder()),
            ),
          ],
        ),
      ),
    );
  }
}
