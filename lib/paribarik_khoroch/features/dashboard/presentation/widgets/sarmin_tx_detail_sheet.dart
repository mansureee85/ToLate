import 'package:flutter/material.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/utils/item_visual_helper.dart';
import '../../../expense/data/models/expense_model.dart';
import '../../../expense/presentation/screens/expense_edit_screen.dart';

class SarminTxDetailSheet {
  static void show(
    BuildContext context, {
    required TransactionModel tx,
    required double balanceAfter,
    required bool isCredit,
    required FinanceProvider finance,
  }) {
    final visual = ItemVisualHelper.of(item: tx.item, category: tx.category, note: tx.note, isCredit: isCredit);
    final title = (tx.item != null && tx.item!.trim().isNotEmpty) ? tx.item!.trim() : (tx.category ?? (isCredit ? 'জমা' : 'খরচ'));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 14),
            Row(
              children: [
                CircleAvatar(radius: 24, backgroundColor: visual.bgColor, child: Text(visual.emoji, style: const TextStyle(fontSize: 22))),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold)),
                    Text(DateFormatter.formatShortDate(tx.date), style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                  ]),
                ),
                Text(
                  '${isCredit ? '+' : '-'}${CurrencyFormatter.format(tx.amount)}',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isCredit ? AppColors.incomeGreen : AppColors.expenseRed),
                ),
              ],
            ),
            const Divider(height: 22),
            _row('ক্যাটাগরি', tx.category ?? '-'),
            _row('কার জন্য', tx.forWhom ?? 'Family'),
            if (tx.quantity != null && tx.quantity! > 0)
              _row('পরিমাণ', '${tx.quantity! % 1 == 0 ? tx.quantity!.toInt() : tx.quantity} ${tx.unit ?? ''}'),
            if (tx.note != null && tx.note!.trim().isNotEmpty) _row('নোট', tx.note!.trim()),
            _row('এর পরের ব্যালেন্স', CurrencyFormatter.format(balanceAfter)),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.primary, padding: const EdgeInsets.symmetric(vertical: 12)),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('এডিট'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      if (isCredit) {
                        _showIncomeEditSheet(context, tx: tx, finance: finance);
                      } else {
                        _openFullExpenseEdit(context, tx: tx, finance: finance);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent, side: const BorderSide(color: Colors.redAccent), padding: const EdgeInsets.symmetric(vertical: 12)),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('ডিলিট'),
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: ctx,
                        builder: (dCtx) => AlertDialog(
                          title: const Text('ডিলিট করবেন?'),
                          content: Text('"$title" (${CurrencyFormatter.format(tx.amount)}) মুছে ফেলতে চান?'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(dCtx, false), child: const Text('না')),
                            FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(dCtx, true), child: const Text('হ্যাঁ, ডিলিট')),
                          ],
                        ),
                      );
                      if (ok == true) {
                        await finance.deleteTransaction(tx.id);
                        if (ctx.mounted) Navigator.pop(ctx);
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static void _openFullExpenseEdit(BuildContext context, {required TransactionModel tx, required FinanceProvider finance}) {
    final model = ExpenseModel(
      id: tx.id,
      date: tx.date,
      forWhom: tx.forWhom ?? 'Family',
      category: tx.category ?? 'Grocery',
      item: tx.item ?? tx.category ?? 'Expense',
      quantity: tx.quantity,
      unit: tx.unit,
      unitPrice: tx.unitPrice,
      amount: tx.amount,
      paidBy: AppConstants.isSarminLockedBuild ? AppConstants.accountSarminMoney : tx.paidBy,
      note: tx.note,
      enteredBy: tx.enteredBy,
      createdAt: tx.createdAt,
      updatedAt: tx.updatedAt,
    );
    Navigator.push(context, MaterialPageRoute(builder: (_) => ExpenseEditScreen(expense: model))).then((_) => finance.init());
  }

  static void _showIncomeEditSheet(BuildContext context, {required TransactionModel tx, required FinanceProvider finance}) {
    final amtCtrl = TextEditingController(text: tx.amount % 1 == 0 ? tx.amount.toInt().toString() : tx.amount.toString());
    final itemCtrl = TextEditingController(text: tx.item ?? '');
    final noteCtrl = TextEditingController(text: tx.note ?? '');
    DateTime pickedDate = tx.date;

    InputDecoration boxDeco({String? hint, String? prefix, Widget? icon}) => InputDecoration(
          hintText: hint,
          prefixText: prefix,
          prefixIcon: icon,
          filled: true,
          fillColor: Colors.white,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: BorderSide(color: Colors.grey.shade300)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: BorderSide(color: Colors.grey.shade300)),
        );

    Widget labeled(String label, Widget field) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 5),
              child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.blueGrey.shade800)),
            ),
            field,
          ],
        );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF4F6FA),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sCtx) => StatefulBuilder(
        builder: (sCtx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(sCtx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF1B5E20), Color(0xFF2E7D32)]),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('জমা এডিট করুন (Edit Income)', style: TextStyle(color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: amtCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                      decoration: const InputDecoration(
                        prefixText: '৳ ',
                        prefixStyle: TextStyle(color: Colors.white70, fontSize: 24, fontWeight: FontWeight.bold),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 14),
                labeled(
                  'তারিখ (Date)',
                  InkWell(
                    onTap: () async {
                      final d = await showDatePicker(context: sCtx, initialDate: pickedDate, firstDate: DateTime(2020), lastDate: DateTime.now().add(const Duration(days: 365)));
                      if (d != null) setS(() => pickedDate = d);
                    },
                    child: InputDecorator(
                      decoration: boxDeco(icon: const Icon(Icons.calendar_today, size: 17, color: AppColors.incomeGreen)),
                      child: Text(DateFormatter.formatShortDate(pickedDate), style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                labeled('উৎস / বিবরণ', TextField(controller: itemCtrl, decoration: boxDeco(hint: 'যেমন: মনসুর দিয়েছে'))),
                const SizedBox(height: 12),
                labeled('নোট (ঐচ্ছিক)', TextField(controller: noteCtrl, decoration: boxDeco(hint: 'অতিরিক্ত তথ্য'))),
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.incomeGreen, padding: const EdgeInsets.symmetric(vertical: 14)),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('আপডেট সেভ করুন', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  onPressed: () async {
                    final newAmt = double.tryParse(amtCtrl.text.trim()) ?? 0;
                    if (newAmt <= 0) return;
                    await finance.updateTransaction(tx.copyWith(
                      amount: newAmt,
                      date: pickedDate,
                      item: itemCtrl.text.trim().isNotEmpty ? itemCtrl.text.trim() : tx.item,
                      note: noteCtrl.text.trim().isNotEmpty ? noteCtrl.text.trim() : null,
                    ));
                    if (sCtx.mounted) Navigator.pop(sCtx);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            const SizedBox(width: 12),
            Flexible(child: Text(v, textAlign: TextAlign.end, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600))),
          ],
        ),
      );
}
