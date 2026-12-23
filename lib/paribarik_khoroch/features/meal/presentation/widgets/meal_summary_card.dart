import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/models/office_meal_model.dart';

class MealSummaryCard extends StatelessWidget {
  final OfficeMealModel? currentMeal;
  final OfficeMealModel? previousMeal;

  const MealSummaryCard({
    super.key,
    required this.currentMeal,
    this.previousMeal,
  });

  @override
  Widget build(BuildContext context) {
    if (currentMeal == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Text('No meal record configured for this month.'),
        ),
      );
    }

    final m = currentMeal!;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Office Meal Summary',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                Text(
                  m.monthKey,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildMetric('Total Meals', '${m.totalMeals} meals', AppColors.textPrimary),
                ),
                Expanded(
                  child: _buildMetric('Meal Rate', CurrencyFormatter.format(m.mealRate), AppColors.textPrimary),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _buildMetric('Total Cost', CurrencyFormatter.format(m.totalMealCost), Colors.orange.shade800),
                ),
                Expanded(
                  child: _buildMetric('Amount Paid', CurrencyFormatter.format(m.amountPaid), AppColors.incomeGreen),
                ),
              ],
            ),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  m.outstanding > 0 ? 'Outstanding Due:' : (m.advance > 0 ? 'Advance Balance:' : 'Status:'),
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                Text(
                  m.outstanding > 0
                      ? CurrencyFormatter.format(m.outstanding)
                      : (m.advance > 0 ? CurrencyFormatter.format(m.advance) : 'Fully Settled'),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: m.outstanding > 0 ? AppColors.expenseRed : AppColors.incomeGreen,
                  ),
                ),
              ],
            ),
            if (previousMeal != null) ...[
              const SizedBox(height: 8),
              Text(
                'Previous Month (${previousMeal!.monthKey}): ${previousMeal!.totalMeals} meals • ${CurrencyFormatter.format(previousMeal!.totalMealCost)}',
                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMetric(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color),
        ),
      ],
    );
  }
}

