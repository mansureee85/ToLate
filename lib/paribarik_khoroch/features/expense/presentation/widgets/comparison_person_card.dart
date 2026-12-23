import 'package:flutter/material.dart';
import '../../../../core/constants/brand_colors.dart';
import '../utils/change_calculator.dart';
import '../utils/comparison_formatter.dart';
import '../utils/expense_formatter.dart';
import '../widgets/person_tag.dart';
import 'change_indicator.dart';

class ComparisonPersonCard extends StatelessWidget {
  final String personName;
  final double currentAmount;
  final double previousAmount;
  final DateTime currentDate;
  final DateTime previousDate;

  const ComparisonPersonCard({
    super.key,
    required this.personName,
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
          PersonTag(personName: personName),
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

