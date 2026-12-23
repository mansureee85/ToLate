import 'package:flutter/material.dart';
import '../utils/expense_formatter.dart';
import 'expense_comparison_badge.dart';

class TotalExpenseCard extends StatelessWidget {
  final double totalAmount;
  final int transactionCount;
  final int distinctDaysCount;
  final double? percentageChange;
  final String? previousMonthName;

  const TotalExpenseCard({
    super.key,
    required this.totalAmount,
    required this.transactionCount,
    required this.distinctDaysCount,
    this.percentageChange,
    this.previousMonthName,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Total Expense',
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF6B7280),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            ExpenseFormatter.formatCurrency(totalAmount),
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A1A),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$transactionCount transactions • $distinctDaysCount days',
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF6B7280),
            ),
          ),
          if (percentageChange != null) ...[
            const SizedBox(height: 6),
            ExpenseComparisonBadge(
              percentageChange: percentageChange,
              previousMonthName: previousMonthName,
            ),
          ],
        ],
      ),
    );
  }
}

