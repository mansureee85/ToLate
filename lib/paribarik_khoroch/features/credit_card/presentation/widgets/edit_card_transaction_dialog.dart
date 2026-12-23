import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/models/transaction_model.dart';

class EditCardTransactionDialog {
  static void show(BuildContext context, TransactionModel tx) {
    final amountCtrl = TextEditingController(
      text: tx.amount == tx.amount.roundToDouble() ? tx.amount.toStringAsFixed(0) : tx.amount.toString(),
    );
    final itemCtrl = TextEditingController(text: tx.item ?? '');
    DateTime pickedDate = tx.date;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('কার্ড লেনদেন এডিট করুন', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: pickedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (d != null) setState(() => pickedDate = d);
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'তারিখ (Date)',
                      prefixIcon: Icon(Icons.calendar_today, size: 18),
                      border: OutlineInputBorder(),
                    ),
                    child: Text(DateFormatter.formatShortDate(pickedDate), style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'টাকার পরিমাণ (৳)', prefixText: '৳ ', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: itemCtrl,
                  decoration: const InputDecoration(labelText: 'বিবরণ (Item / Note)', border: OutlineInputBorder()),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
            FilledButton(
              onPressed: () async {
                final newAmt = double.tryParse(amountCtrl.text.trim()) ?? 0;
                if (newAmt <= 0) return;
                final updated = tx.copyWith(
                  date: pickedDate,
                  amount: newAmt,
                  item: itemCtrl.text.trim().isNotEmpty ? itemCtrl.text.trim() : tx.item,
                );
                await context.read<FinanceProvider>().updateTransaction(updated);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('আপডেট করুন'),
            ),
          ],
        ),
      ),
    );
  }

  static void confirmDelete(BuildContext context, TransactionModel tx) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('লেনদেন ডিলিট করবেন?'),
        content: Text('"${tx.item ?? tx.category}" (৳${tx.amount.toStringAsFixed(0)}) মুছে ফেলা হবে।'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('না')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<FinanceProvider>().deleteTransaction(tx.id);
            },
            child: const Text('হ্যাঁ, ডিলিট', style: TextStyle(color: AppColors.expenseRed)),
          ),
        ],
      ),
    );
  }
}
