import 'package:flutter/material.dart';
import '../../../../core/constants/brand_colors.dart';
import '../utils/change_calculator.dart';
import '../utils/comparison_formatter.dart';
import '../utils/expense_formatter.dart';
import 'change_indicator.dart';
import 'comparison_trend_chart.dart';

class ComparisonTotalCard extends StatelessWidget {
  final DateTime currentDate;
  final DateTime previousDate;
  final double currentAmount;
  final double previousAmount;
  final List<TrendPoint> trendPoints;

  const ComparisonTotalCard({
    super.key,
    required this.currentDate,
    required this.previousDate,
    required this.currentAmount,
    required this.previousAmount,
    required this.trendPoints,
  });

  @override
  Widget build(BuildContext context) {
    final change = ChangeCalculator.calculate(
      current: currentAmount,
      previous: previousAmount,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Total Expense Comparison',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: BrandColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: BrandColors.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ComparisonFormatter.formatMonthYear(currentDate),
                          style: const TextStyle(
                            fontSize: 13,
                            color: BrandColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ExpenseFormatter.formatCurrency(currentAmount),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: BrandColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          ComparisonFormatter.formatMonthYear(previousDate),
                          style: const TextStyle(
                            fontSize: 13,
                            color: BrandColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ExpenseFormatter.formatCurrency(previousAmount),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: BrandColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(color: BrandColors.divider, height: 1),
                const SizedBox(height: 12),
                ChangeIndicatorBadge(change: change),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ComparisonTrendChart(trendPoints: trendPoints),
        ],
      ),
    );
  }
}

