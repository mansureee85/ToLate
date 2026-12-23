import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../expense/presentation/screens/expense_entry_screen.dart';
import '../widgets/office_daywise_history_list.dart';

class OfficePersonalScreen extends StatelessWidget {
  const OfficePersonalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final currentMonthKey = DateFormatter.getMonthKey(finance.selectedDate);

    final personalTxs = finance
        .getTransactions(monthKey: currentMonthKey)
        .where((t) =>
            (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase) &&
            (t.category == 'Office Personal' || t.subcategory == 'Office Personal'))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final total = personalTxs.fold(0.0, (sum, t) => sum + t.amount);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: const Padding(
          padding: EdgeInsets.only(right: 44),
          child: Text('Office Personal (অফিস পার্সোনাল)', overflow: TextOverflow.ellipsis),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.brown,
        foregroundColor: Colors.white,
        tooltip: 'অফিস পার্সোনাল খরচ লিখুন',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const ExpenseEntryScreen(
              initialForWhom: 'Office',
              initialCategory: 'Office Personal',
            ),
          ),
        ),
        child: const Icon(Icons.add),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(color: Colors.brown.shade700, borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(DateFormatter.formatMonthYear(finance.selectedDate), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      const SizedBox(height: 2),
                      Text('মোট অফিস পার্সোনাল (${personalTxs.length}টি)', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  Text('৳${total.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            OfficeDaywiseHistoryList(
              transactions: personalTxs,
              emptyMessage: 'এই মাসে এখনো কোনো অফিস পার্সোনাল খরচ নেই।',
            ),
          ],
        ),
      ),
    );
  }
}
