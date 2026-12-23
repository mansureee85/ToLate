import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';

class OfficeExpenseSummaryCard extends StatelessWidget {
  final double totalExpense;
  final double reimbursable;
  final double reimbursed;
  final double pending;

  const OfficeExpenseSummaryCard({
    super.key,
    required this.totalExpense,
    required this.reimbursable,
    required this.reimbursed,
    required this.pending,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Office Expense & Reimbursement Status',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildMetric('Total Expense', totalExpense, AppColors.textPrimary),
                ),
                Expanded(
                  child: _buildMetric('Reimbursable', reimbursable, Colors.indigo),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _buildMetric('Reimbursed', reimbursed, AppColors.incomeGreen),
                ),
                Expanded(
                  child: _buildMetric('Pending', pending, AppColors.expenseRed),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetric(String label, double amount, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        const SizedBox(height: 2),
        Text(
          CurrencyFormatter.format(amount),
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color),
        ),
      ],
    );
  }
}

