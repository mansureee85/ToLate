import 'package:flutter/material.dart';
import '../../../../core/constants/brand_colors.dart';
import '../utils/change_calculator.dart';
import '../utils/comparison_formatter.dart';
import '../utils/expense_formatter.dart';
import 'change_indicator.dart';

class ComparisonSourceCard extends StatelessWidget {
  final String sourceName;
  final double currentAmount;
  final double previousAmount;
  final DateTime currentDate;
  final DateTime previousDate;

  const ComparisonSourceCard({
    super.key,
    required this.sourceName,
    required this.currentAmount,
    required this.previousAmount,
    required this.currentDate,
    required this.previousDate,
  });

  IconData _getSourceIcon(String source) {
    final lower = source.toLowerCase();
    if (lower.contains('card') || lower.contains('credit')) {
      return Icons.credit_card;
    }
    if (lower.contains('pocket') || lower.contains('cash')) {
      return Icons.wallet;
    }
    if (lower.contains('bank') || lower.contains('brac') || lower.contains('dbbl')) {
      return Icons.account_balance;
    }
    if (lower.contains('bkash') || lower.contains('nagad') || lower.contains('rocket')) {
      return Icons.phone_android;
    }
    return Icons.payments_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final change = ChangeCalculator.calculate(
      current: currentAmount,
      previous: previousAmount,
    );
    final curMonthShort = ComparisonFormatter.formatShortMonth(currentDate);
    final prevMonthShort = ComparisonFormatter.formatShortMonth(previousDate);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BrandColors.divider),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_getSourceIcon(sourceName), size: 20, color: BrandColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  sourceName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: BrandColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                '$prevMonthShort: ',
                style: const TextStyle(fontSize: 13, color: BrandColors.textSecondary),
              ),
              Text(
                ExpenseFormatter.formatCurrency(previousAmount),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 16),
              Text(
                '$curMonthShort: ',
                style: const TextStyle(fontSize: 13, color: BrandColors.textSecondary),
              ),
              Text(
                ExpenseFormatter.formatCurrency(currentAmount),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: BrandColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ChangeIndicatorBadge(change: change),
        ],
      ),
    );
  }
}

