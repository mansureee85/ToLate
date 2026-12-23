import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/widgets/balance_impact_preview_box.dart';

class SarminQuickExpenseDialog {
  static const _categories = ['Grocery', 'Food', 'Medicine', 'Education', 'Clothes', 'Transport', 'Charity / Donation', 'Other'];

  static Future<void> show(BuildContext context) {
    final finance = context.read<FinanceProvider>();
    final amountCtrl = TextEditingController();
    final itemCtrl = TextEditingController();
    String category = 'Grocery';
    DateTime date = DateTime.now();

    return showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('খরচ যোগ করুন', style: TextStyle(fontSize: 16)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(labelText: 'টাকার পরিমাণ (৳)', prefixText: '৳ ', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: itemCtrl,
                decoration: const InputDecoration(labelText: 'কী কিনলেন / বিবরণ', hintText: 'যেমন: সবজি, মাছ, ওষুধ', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: category,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'ক্যাটাগরি', border: OutlineInputBorder()),
                items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) { if (v != null) setState(() => category = v); },
              ),
              const SizedBox(height: 10),
              InkWell(
                onTap: () async {
                  final p = await showDatePicker(context: ctx, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime.now().add(const Duration(days: 365)));
                  if (p != null) setState(() => date = p);
                },
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'তারিখ', prefixIcon: Icon(Icons.calendar_today, size: 18), border: OutlineInputBorder()),
                  child: Text(DateFormatter.formatShortDate(date), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                ),
              ),
              BalanceImpactPreviewBox(
                finance: finance,
                sourceName: AppConstants.accountSarminMoney,
                amount: double.tryParse(amountCtrl.text.trim()) ?? 0,
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF00796B)),
              onPressed: () async {
                final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
                if (amt <= 0) return;
                await finance.addTransaction(TransactionModel(
                  id: const Uuid().v4(),
                  type: TransactionType.expense,
                  date: date,
                  amount: amt,
                  paidBy: AppConstants.accountSarminMoney,
                  enteredBy: AppConstants.userSarmin,
                  forWhom: 'Family',
                  category: category,
                  item: itemCtrl.text.trim().isNotEmpty ? itemCtrl.text.trim() : category,
                  note: itemCtrl.text.trim(),
                ));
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
