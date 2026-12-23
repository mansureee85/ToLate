import 'dart:math';
import 'package:flutter/material.dart';
import '../../../../core/constants/brand_colors.dart';
import '../utils/expense_formatter.dart';

class TrendPoint {
  final String monthLabel;
  final double amount;
  final bool isCurrent;

  const TrendPoint({
    required this.monthLabel,
    required this.amount,
    this.isCurrent = false,
  });
}

class ComparisonTrendChart extends StatelessWidget {
  final List<TrendPoint> trendPoints;

  const ComparisonTrendChart({
    super.key,
    required this.trendPoints,
  });

  @override
  Widget build(BuildContext context) {
    if (trendPoints.isEmpty) return const SizedBox.shrink();

    final maxVal = max(1.0, trendPoints.map((p) => p.amount).reduce(max));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BrandColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Text('📈 ', style: TextStyle(fontSize: 16)),
              Text(
                'Monthly Trend',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: BrandColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: trendPoints.map((pt) {
                final ratio = (pt.amount / maxVal).clamp(0.05, 1.0);
                final barHeight = 80 * ratio;

                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (pt.amount > 0)
                      Text(
                        ExpenseFormatter.formatCurrency(pt.amount),
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: pt.isCurrent ? FontWeight.bold : FontWeight.normal,
                          color: pt.isCurrent ? BrandColors.primary : BrandColors.textSecondary,
                        ),
                      )
                    else
                      const Text(
                        '৳0',
                        style: TextStyle(fontSize: 9, color: BrandColors.textTertiary),
                      ),
                    const SizedBox(height: 4),
                    Container(
                      width: 22,
                      height: barHeight,
                      decoration: BoxDecoration(
                        color: pt.isCurrent ? BrandColors.primary : const Color(0xFFCBD5E1),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      pt.monthLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: pt.isCurrent ? FontWeight.bold : FontWeight.normal,
                        color: pt.isCurrent ? BrandColors.primary : BrandColors.textSecondary,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

