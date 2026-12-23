import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/taka_prefix.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/receivable_model.dart';
import '../../../../shared/models/transaction_model.dart';

class ReceiveRepaymentDialog {
  static void show(BuildContext context, ReceivableModel rec) {
    final amountCtrl = TextEditingController(text: rec.remainingAmount.toStringAsFixed(0));
    final finance = context.read<FinanceProvider>();
    final walletOptions = finance.accounts.map((a) => a.name).toList();
    String receivedTo = walletOptions.isNotEmpty ? walletOptions.first : 'My Pocket (আমার পকেট)';
    DateTime receivedDate = DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('টাকা বুঝে নিন: ${rec.personName}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('বাকি পাওনা: ৳${rec.remainingAmount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              TextField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'কত টাকা পেলেন (৳)', prefixIcon: TakaPrefix()),
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: receivedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) setState(() => receivedDate = picked);
                },
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'তারিখ', prefixIcon: Icon(Icons.calendar_today, size: 18), border: OutlineInputBorder()),
                  child: Text(DateFormatter.formatShortDate(receivedDate), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: receivedTo,
                decoration: const InputDecoration(labelText: 'কোন অ্যাকাউন্টে পেলেন'),
                items: walletOptions
                    .map((w) => DropdownMenuItem(value: w, child: Text(w)))
                    .toList(),
                onChanged: (v) => setState(() => receivedTo = v ?? receivedTo),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
            FilledButton(
              onPressed: () async {
                final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
                if (amount <= 0) return;
                final finance = context.read<FinanceProvider>();
                await finance.addTransaction(TransactionModel(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  type: TransactionType.loanReceived,
                  date: receivedDate,
                  amount: amount,
                  paidBy: rec.personName,
                  receivedTo: receivedTo,
                  enteredBy: finance.settings.activeUser,
                  referenceId: rec.id,
                  category: 'Loan Received',
                  item: 'Loan Repayment from ${rec.personName}',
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

  static void confirmDelete(BuildContext context, ReceivableModel rec) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('পাওনা ডিলিট করবেন?'),
        content: Text('"${rec.personName}"-এর কাছে পাওনা হিসাবটি স্থায়ীভাবে মুছে ফেলা হবে।'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('না')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<FinanceProvider>().deleteReceivable(rec.id);
            },
            child: const Text('হ্যাঁ, ডিলিট', style: TextStyle(color: AppColors.expenseRed)),
          ),
        ],
      ),
    );
  }
}
