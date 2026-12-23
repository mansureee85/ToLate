import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/widgets/balance_impact_preview_box.dart';
import '../../domain/charity_calculator.dart';

class AddCharityDialog {
  static Future<void> show(BuildContext context, {TransactionModel? existing}) {
    final finance = context.read<FinanceProvider>();
    final accounts = finance.accounts.map((a) => a.name).toList();
    final amountCtrl = TextEditingController(text: existing != null ? existing.amount.toStringAsFixed(0) : '');
    final noteCtrl = TextEditingController(text: existing?.note ?? '');
    String purpose = (existing?.subcategory != null && CharityCalculator.purposes.contains(existing!.subcategory))
        ? existing.subcategory!
        : CharityCalculator.purposes.first;
    String paidBy = existing != null && accounts.contains(existing.paidBy)
        ? existing.paidBy
        : (accounts.contains(AppConstants.accountMansurPocket) ? AppConstants.accountMansurPocket : accounts.first);
    DateTime date = existing?.date ?? DateTime.now();

    return showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'দান / সাদাকা যোগ করুন' : 'দান এডিট করুন', style: const TextStyle(fontSize: 16)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('কোথায় দান করলেন:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: CharityCalculator.purposes.map((p) => ChoiceChip(
                  label: Text(p, style: const TextStyle(fontSize: 11.5)),
                  selected: purpose == p,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => setState(() => purpose = p),
                )).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(labelText: 'দানের পরিমাণ (৳)', prefixText: '৳ ', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(context: ctx, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime.now().add(const Duration(days: 365)));
                  if (picked != null) setState(() => date = picked);
                },
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'তারিখ (Date)', prefixIcon: Icon(Icons.calendar_today, size: 18), border: OutlineInputBorder()),
                  child: Text(DateFormatter.formatShortDate(date), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: paidBy,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'কোন অ্যাকাউন্ট থেকে (Paid By)', border: OutlineInputBorder()),
                items: accounts.map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
                onChanged: (v) { if (v != null) setState(() => paidBy = v); },
              ),
              if (existing == null)
                BalanceImpactPreviewBox(finance: finance, sourceName: paidBy, amount: double.tryParse(amountCtrl.text.trim()) ?? 0),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'কোথায় / কাকে দান করলেন (ঐচ্ছিক)',
                  hintText: 'যেমন: নওশেরা মসজিদ, মাদ্রাসা বা ব্যক্তির নাম',
                  border: OutlineInputBorder(),
                ),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF00796B)),
              onPressed: () async {
                final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
                if (amount <= 0) return;
                final tx = TransactionModel(
                  id: existing?.id ?? const Uuid().v4(),
                  type: TransactionType.expense,
                  date: date,
                  amount: amount,
                  paidBy: paidBy,
                  enteredBy: finance.settings.activeUser,
                  forWhom: 'Family',
                  category: CharityCalculator.categoryName,
                  subcategory: purpose,
                  item: noteCtrl.text.trim().isNotEmpty ? 'দান — ${noteCtrl.text.trim()}' : 'দান — $purpose',
                  note: noteCtrl.text.trim().isNotEmpty ? noteCtrl.text.trim() : 'দান ($purpose)',
                );
                if (existing == null) {
                  await finance.addTransaction(tx);
                } else {
                  await finance.updateTransaction(tx);
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('সেভ করুন'),
            ),
          ],
        ),
      ),
    );
  }
}
