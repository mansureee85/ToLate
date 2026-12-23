import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';

class FinancialSummaryCard extends StatelessWidget {
  final double moneyIHave;
  final double moneyIOwe;
  final double othersOweMe;
  final double netPosition;

  const FinancialSummaryCard({
    super.key,
    required this.moneyIHave,
    required this.moneyIOwe,
    required this.othersOweMe,
    required this.netPosition,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.pie_chart_outline, size: 20, color: AppColors.primary),
                SizedBox(width: 8),
                Text(
                  'আর্থিক অবস্থান (Financial Position)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _buildRow('(+) আমার মোট ব্যালেন্স (হাতে + ব্যাংকে)', moneyIHave, AppColors.incomeGreen),
            const Divider(height: 14),
            _buildRow('(+) অন্যদের কাছে পাওনা (Receivables)', othersOweMe, AppColors.secondary),
            const Divider(height: 14),
            _buildRow('(−) মোট দেনা (লোন ও কার্ড)', moneyIOwe, AppColors.expenseRed),
            const Divider(height: 20, thickness: 1.2),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '(=) নিট আর্থিক অবস্থান',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                Text(
                  CurrencyFormatter.format(netPosition),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: netPosition >= 0 ? AppColors.incomeGreen : AppColors.expenseRed,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(String label, double amount, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          CurrencyFormatter.format(amount),
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: color),
        ),
      ],
    );
  }
}
