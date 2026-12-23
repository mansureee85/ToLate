import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../widgets/meal_summary_card.dart';

class MealScreen extends StatelessWidget {
  const MealScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final currentRecord = finance.mealRecords.where((m) => m.monthKey == finance.currentMonthKey).firstOrNull;

    final prevMonth = DateTime(finance.selectedDate.year, finance.selectedDate.month - 1, 1);
    final prevKey = '${prevMonth.year}-${prevMonth.month.toString().padLeft(2, '0')}';
    final prevRecord = finance.mealRecords.where((m) => m.monthKey == prevKey).firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Office Meal Module')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.orange.shade800,
        child: const Icon(Icons.edit, color: Colors.white),
        onPressed: () => Navigator.pushNamed(context, AppRoutes.addMeal),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            MealSummaryCard(
              currentMeal: currentRecord,
              previousMeal: prevRecord,
            ),
            const SizedBox(height: 20),
            if (currentRecord == null)
              EmptyStateView(
                icon: Icons.restaurant,
                title: 'No Meal Record This Month',
                message: 'Tap the button below to input total meals, meal rate and payment.',
                buttonLabel: 'Setup Meals for ${finance.currentMonthKey}',
                onButtonPressed: () => Navigator.pushNamed(context, AppRoutes.addMeal),
              ),
          ],
        ),
      ),
    );
  }
}
