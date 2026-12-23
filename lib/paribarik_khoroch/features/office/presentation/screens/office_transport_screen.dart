import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../transport/presentation/screens/add_transport_screen.dart';
import '../widgets/office_daywise_history_list.dart';

class OfficeTransportScreen extends StatelessWidget {
  const OfficeTransportScreen({super.key});

  static bool isOfficeTransport(TransactionModel t) {
    final isOfficeCtx = t.isOffice || t.forWhom == 'Office' || t.isReimbursable || (t.category?.toLowerCase().contains('office') ?? false);
    if (!isOfficeCtx) return false;
    final text = '${t.category ?? ''} ${t.subcategory ?? ''} ${t.item ?? ''}'.toLowerCase();
    return text.contains('transport') ||
        text.contains('train') ||
        text.contains('bus') ||
        text.contains('auto') ||
        text.contains('rickshaw') ||
        text.contains('cng') ||
        text.contains('ট্রেন') ||
        text.contains('বাস') ||
        text.contains('অটো') ||
        text.contains('রিকশা') ||
        text.contains('ভাড়া') ||
        text.contains('ভাড়া') ||
        text.contains('যাতায়াত') ||
        text.contains('যাতায়াত');
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final currentMonthKey = DateFormatter.getMonthKey(finance.selectedDate);

    final transportTxs = finance
        .getTransactions(monthKey: currentMonthKey)
        .where((t) =>
            isOfficeTransport(t) &&
            (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final total = transportTxs.fold(0.0, (sum, t) => sum + t.amount);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: const Padding(
          padding: EdgeInsets.only(right: 44),
          child: Text('Office Transport (অফিস যাতায়াত)', overflow: TextOverflow.ellipsis),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
        tooltip: 'অফিস যাতায়াত লিখুন',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddTransportScreen()),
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
              decoration: BoxDecoration(
                color: Colors.teal.shade700,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormatter.formatMonthYear(finance.selectedDate),
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'মোট যাতায়াত (${transportTxs.length}টি)',
                        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  Text(
                    '৳${total.toStringAsFixed(0)}',
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            OfficeDaywiseHistoryList(
              transactions: transportTxs,
              emptyMessage: 'এই মাসে এখনো কোনো অফিস যাতায়াত খরচ নেই।',
            ),
          ],
        ),
      ),
    );
  }
}
