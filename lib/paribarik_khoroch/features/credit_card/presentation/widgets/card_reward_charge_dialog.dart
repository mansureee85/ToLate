import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/credit_card_model.dart';
import '../../../../shared/models/transaction_model.dart';

class CardRewardChargeDialog {
  static Future<void> show(BuildContext context, CreditCardModel card, {required bool isReward}) {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController(text: isReward ? 'Reward Points Bill Payment' : 'Annual / Service Charge');
    DateTime date = DateTime.now();
    final chips = isReward
        ? const ['Reward Points Bill Payment', 'Cashback Reward']
        : const ['Annual Fee', 'SMS Charge', 'Excise Duty / VAT', 'Late Fee'];

    return showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(isReward ? 'রিওয়ার্ড পয়েন্ট যোগ করুন' : 'ব্যাংক সার্ভিস চার্জ যোগ করুন', style: const TextStyle(fontSize: 16)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(card.name, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: isReward ? 'রিওয়ার্ডের পরিমাণ (৳)' : 'সার্ভিস চার্জ (৳)',
                    prefixText: '৳ ',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) setState(() => date = picked);
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'তারিখ (Date)',
                      prefixIcon: Icon(Icons.calendar_today, size: 18),
                      border: OutlineInputBorder(),
                    ),
                    child: Text(DateFormatter.formatShortDate(date), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: chips.map((c) => ActionChip(
                    label: Text(c, style: const TextStyle(fontSize: 11)),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => noteCtrl.text = c),
                  )).toList(),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  minLines: 1,
                  style: const TextStyle(fontSize: 13.5),
                  decoration: const InputDecoration(labelText: 'বিবরণ (Description)', border: OutlineInputBorder()),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: isReward ? AppColors.incomeGreen : Colors.deepOrange),
              onPressed: () async {
                final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
                if (amount <= 0) return;
                final finance = context.read<FinanceProvider>();
                await finance.addTransaction(TransactionModel(
                  id: const Uuid().v4(),
                  type: isReward ? TransactionType.creditCardPayment : TransactionType.creditCardPurchase,
                  date: date,
                  amount: amount,
                  paidBy: isReward ? 'Reward Points' : card.name,
                  receivedTo: isReward ? card.name : null,
                  enteredBy: finance.settings.activeUser,
                  forWhom: 'Family',
                  category: isReward ? 'Credit Card Reward' : 'Credit Card Charge',
                  item: noteCtrl.text.trim().isNotEmpty ? noteCtrl.text.trim() : (isReward ? 'Reward Points' : 'Bank Service Charge'),
                  note: noteCtrl.text.trim(),
                  referenceId: card.id,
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
