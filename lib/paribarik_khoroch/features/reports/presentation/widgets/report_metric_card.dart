import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';

class ReportMetricCard extends StatelessWidget {
  final String title;
  final double currentAmount;
  final double previousAmount;
  final Color color;

  const ReportMetricCard({
    super.key,
    required this.title,
    required this.currentAmount,
    required this.previousAmount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final diff = currentAmount - previousAmount;
    final pct = previousAmount > 0 ? (diff / previousAmount * 100).abs().toStringAsFixed(1) : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(
              CurrencyFormatter.format(currentAmount),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  diff > 0 ? Icons.arrow_upward : (diff < 0 ? Icons.arrow_downward : Icons.remove),
                  size: 14,
                  color: diff > 0 ? AppColors.expenseRed : (diff < 0 ? AppColors.incomeGreen : Colors.grey),
                ),
                const SizedBox(width: 4),
                Text(
                  diff == 0
                      ? 'No change'
                      : '${CurrencyFormatter.format(diff.abs())} ${diff > 0 ? "higher" : "lower"}${pct != null ? " ($pct%)" : ""}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: diff > 0 ? AppColors.expenseRed : (diff < 0 ? AppColors.incomeGreen : Colors.grey),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

