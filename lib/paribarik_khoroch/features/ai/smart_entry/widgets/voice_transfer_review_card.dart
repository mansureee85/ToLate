import 'package:flutter/material.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/enums/transaction_type.dart';

class VoiceTransferReviewCard extends StatelessWidget {
  final TransactionType type;
  final TextEditingController amountController;
  final TextEditingController noteController;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateChanged;
  final String fromAccount;
  final String toAccount;
  final List<String> accountOptions;
  final ValueChanged<String> onFromChanged;
  final ValueChanged<String> onToChanged;

  const VoiceTransferReviewCard({
    super.key,
    required this.type,
    required this.amountController,
    required this.noteController,
    required this.selectedDate,
    required this.onDateChanged,
    required this.fromAccount,
    required this.toAccount,
    required this.accountOptions,
    required this.onFromChanged,
    required this.onToChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isWithdrawal = type == TransactionType.withdrawal;
    final safeFrom = accountOptions.contains(fromAccount) ? fromAccount : accountOptions.first;
    final safeTo = accountOptions.contains(toAccount) ? toAccount : accountOptions.last;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: isWithdrawal ? 'উত্তোলনের পরিমাণ (ATM Withdrawal ৳)' : 'ট্রান্সফারের পরিমাণ (Transfer ৳)',
                prefixText: '৳ ',
                border: const OutlineInputBorder(),
              ),
            ),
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
              value: safeFrom,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'কোথা থেকে (From Account)', border: OutlineInputBorder()),
              items: accountOptions.map((a) => DropdownMenuItem(value: a, child: Text(a, overflow: TextOverflow.ellipsis))).toList(),
              onChanged: (val) { if (val != null) onFromChanged(val); },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: safeTo,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'কোথায় গেল (To Account)', border: OutlineInputBorder()),
              items: accountOptions.map((a) => DropdownMenuItem(value: a, child: Text(a, overflow: TextOverflow.ellipsis))).toList(),
              onChanged: (val) { if (val != null) onToChanged(val); },
            ),
            const SizedBox(height: 14),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(labelText: 'নোট (Note — ঐচ্ছিক)', border: OutlineInputBorder()),
            ),
          ],
        ),
      ),
    );
  }
}
