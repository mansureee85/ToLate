import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/models/transaction_model.dart';
import 'office_3d_box_card.dart';
import 'office_expense_list_item.dart';

class OfficeDaywiseHistoryList extends StatelessWidget {
  final List<TransactionModel> transactions;
  final String emptyMessage;

  const OfficeDaywiseHistoryList({
    super.key,
    required this.transactions,
    this.emptyMessage = 'এই মাসে এখনো কোনো অফিস খরচ নেই।',
  });

  @override
  Widget build(BuildContext context) {
    final finance = context.read<FinanceProvider>();
    if (transactions.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: Text(emptyMessage, style: const TextStyle(color: BrandColors.textTertiary)),
        ),
      );
    }

    final Map<String, List<TransactionModel>> grouped = {};
    for (final tx in transactions) {
      final dayKey = DateFormatter.formatShortDate(tx.date);
      grouped.putIfAbsent(dayKey, () => []).add(tx);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: grouped.entries.map((entry) {
        final dayTotal = entry.value.fold(0.0, (sum, t) => sum + t.amount);
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      entry.key,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: BrandColors.textSecondary,
                      ),
                    ),
                    Text(
                      '৳${dayTotal.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: BrandColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              ...entry.value.map(
                (tx) => OfficeExpenseListItem(
                  transaction: tx,
                  onTap: () => Office3dBoxCard.showDetailSheet(context, tx, finance),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
