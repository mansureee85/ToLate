import 'package:flutter/material.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../expense/data/models/expense_model.dart';
import '../../../expense/presentation/screens/expense_edit_screen.dart';

class Office3dBoxCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final double amount;
  final IconData icon;
  final String? emoji;
  final List<Color> gradient;
  final VoidCallback onTap;

  const Office3dBoxCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.icon,
    this.emoji,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withOpacity(0.35), width: 1.2),
            boxShadow: [
              BoxShadow(color: gradient.last.withOpacity(0.42), blurRadius: 12, offset: const Offset(0, 6)),
              BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 4, offset: const Offset(0, 2)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.22), borderRadius: BorderRadius.circular(10)),
                    child: emoji != null
                        ? Text(emoji!, style: const TextStyle(fontSize: 20, height: 1.0))
                        : Icon(icon, color: Colors.white, size: 19),
                  ),
                  const Icon(Icons.arrow_forward_ios, color: Colors.white70, size: 13),
                ],
              ),
              const SizedBox(height: 10),
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5)),
              const SizedBox(height: 2),
              Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 11)),
              const SizedBox(height: 6),
              Text(CurrencyFormatter.format(amount), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
            ],
          ),
        ),
      ),
    );
  }

  static void showDetailSheet(BuildContext context, TransactionModel tx, FinanceProvider finance) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(tx.item ?? tx.category ?? 'Office Expense', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
              Text(CurrencyFormatter.format(tx.amount), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF00796B))),
            ]),
            const Divider(height: 22),
            _row('তারিখ', DateFormatter.formatShortDate(tx.date)),
            _row('ক্যাটাগরি', tx.category ?? 'Office'),
            _row('পেমেন্ট মাধ্যম', tx.paidBy),
            _row('ধরন', tx.isReimbursable ? 'অফিস থেকে ফেরতযোগ্য (Reimbursable)' : 'অফিসের কাজে নিজের খরচ'),
            if (tx.note != null && tx.note!.trim().isNotEmpty) _row('নোট', tx.note!.trim()),
            const SizedBox(height: 14),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Colors.indigo),
                onPressed: () {
                  Navigator.pop(ctx);
                  final model = ExpenseModel(
                    id: tx.id,
                    date: tx.date,
                    forWhom: tx.forWhom ?? 'Office',
                    category: tx.category ?? 'Office',
                    subCategory: tx.subcategory,
                    item: tx.item ?? tx.category ?? 'Office Expense',
                    quantity: tx.quantity,
                    unit: tx.unit,
                    unitPrice: tx.unitPrice,
                    amount: tx.amount,
                    paidBy: tx.paidBy,
                    note: tx.note,
                    enteredBy: tx.enteredBy,
                    isReimbursable: tx.isReimbursable,
                    createdAt: tx.createdAt,
                    updatedAt: tx.updatedAt,
                  );
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ExpenseEditScreen(expense: model)),
                  ).then((_) => finance.init());
                },
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('এডিট'),
              ),
              const SizedBox(width: 4),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                onPressed: () async {
                  await finance.deleteTransaction(tx.id);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('ডিলিট'),
              ),
              const SizedBox(width: 6),
              FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('বন্ধ করুন')),
            ]),
          ],
        ),
      ),
    );
  }

  static Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 115, child: Text('$k:', style: const TextStyle(color: Colors.grey, fontSize: 13))),
          Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
        ]),
      );
}
