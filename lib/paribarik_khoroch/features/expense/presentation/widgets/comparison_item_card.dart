import 'package:flutter/material.dart';
import '../../../../core/constants/brand_colors.dart';
import '../utils/change_calculator.dart';
import '../utils/comparison_formatter.dart';
import '../utils/expense_formatter.dart';
import '../widgets/category_icon.dart';
import 'change_indicator.dart';

class ComparisonItemCard extends StatelessWidget {
  final String itemName;
  final String category;
  final double currentAmount;
  final double previousAmount;
  final DateTime currentDate;
  final DateTime previousDate;
  final VoidCallback onSeeTransactions;

  const ComparisonItemCard({
    super.key,
    required this.itemName,
    required this.category,
    required this.currentAmount,
    required this.previousAmount,
    required this.currentDate,
    required this.previousDate,
    required this.onSeeTransactions,
  });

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
              CategoryIcon(category: category, size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  itemName,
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
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: BrandColors.textSecondary,
                ),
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
          const SizedBox(height: 8),
          ChangeIndicatorBadge(change: change),
          const SizedBox(height: 10),
          const Divider(color: BrandColors.divider, height: 1),
          const SizedBox(height: 8),
          InkWell(
            onTap: onSeeTransactions,
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'See transactions →',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: BrandColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

