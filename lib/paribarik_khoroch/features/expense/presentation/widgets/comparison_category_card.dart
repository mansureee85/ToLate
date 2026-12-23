import 'dart:math';
import 'package:flutter/material.dart';
import '../../../../core/constants/brand_colors.dart';
import '../utils/change_calculator.dart';
import '../utils/comparison_formatter.dart';
import '../utils/expense_formatter.dart';
import '../widgets/category_icon.dart';
import 'change_indicator.dart';

class ComparisonCategoryCard extends StatelessWidget {
  final String category;
  final double currentAmount;
  final double previousAmount;
  final DateTime currentDate;
  final DateTime previousDate;

  const ComparisonCategoryCard({
    super.key,
    required this.category,
    required this.currentAmount,
    required this.previousAmount,
    required this.currentDate,
    required this.previousDate,
  });

  @override
  Widget build(BuildContext context) {
    final change = ChangeCalculator.calculate(
      current: currentAmount,
      previous: previousAmount,
    );
    final curMonthShort = ComparisonFormatter.formatShortMonth(currentDate);
    final prevMonthShort = ComparisonFormatter.formatShortMonth(previousDate);

    final maxVal = max(1.0, max(currentAmount, previousAmount));
    final prevRatio = (previousAmount / maxVal).clamp(0.05, 1.0);
    final currRatio = (currentAmount / maxVal).clamp(0.05, 1.0);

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
                  category,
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                      const SizedBox(width: 12),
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
              // Mini comparison bar chart
              SizedBox(
                height: 48,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      width: 14,
                      height: 40 * prevRatio,
                      decoration: const BoxDecoration(
                        color: Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.vertical(top: Radius.circular(3)),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 14,
                      height: 40 * currRatio,
                      decoration: const BoxDecoration(
                        color: BrandColors.primary,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(3)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

