import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';

class SourceAnalysisScreen extends StatelessWidget {
  const SourceAnalysisScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final expenses = finance.getTransactions().where((t) => t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase).toList();

    final Map<String, double> sourceMap = {};
    for (final t in expenses) {
      sourceMap[t.paidBy] = (sourceMap[t.paidBy] ?? 0.0) + t.amount;
    }

    final total = expenses.fold(0.0, (sum, t) => sum + t.amount);

    return Scaffold(
      appBar: AppBar(title: const Text('Payment Source Analysis (Section 38)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Colors.blueGrey.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total Monthly Spending Analyzed', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 4),
                  Text(CurrencyFormatter.format(total), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Spending by Payment Source / Wallet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 8),
          ...sourceMap.entries.map((entry) {
            final pct = total > 0 ? (entry.value / total * 100).toStringAsFixed(1) : '0';
            return Card(
              margin: const EdgeInsets.symmetric(vertical: 4),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.primary.withOpacity(0.1),
                  child: const Icon(Icons.payment, color: AppColors.primary, size: 18),
                ),
                title: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(CurrencyFormatter.format(entry.value), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    Text('$pct% of total', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
