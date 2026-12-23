import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../widgets/expense_donut_chart.dart';
import '../widgets/category_bar_chart.dart';
import '../widgets/grouped_bar_chart.dart';

class ChartsScreen extends StatelessWidget {
  const ChartsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final currentExpenses = finance.getTransactions().where((t) => t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase).toList();

    final prevMonth = DateTime(finance.selectedDate.year, finance.selectedDate.month - 1, 1);
    final prevMonthKey = '${prevMonth.year}-${prevMonth.month.toString().padLeft(2, '0')}';
    final prevExpenses = finance.getTransactions(monthKey: prevMonthKey).where((t) => t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase).toList();

    final Map<String, double> categoryMap = {};
    for (final t in currentExpenses) {
      final cat = t.category ?? 'Other';
      categoryMap[cat] = (categoryMap[cat] ?? 0.0) + t.amount;
    }

    final Map<String, double> prevCatMap = {};
    for (final t in prevExpenses) {
      final cat = t.category ?? 'Other';
      prevCatMap[cat] = (prevCatMap[cat] ?? 0.0) + t.amount;
    }

    final Map<String, double> personMap = {};
    for (final t in currentExpenses) {
      final p = t.forWhom ?? 'Family';
      personMap[p] = (personMap[p] ?? 0.0) + t.amount;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Financial Charts & Trends')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Expense Distribution by Category (Donut)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 12),
                    ExpenseDonutChart(categoryData: categoryMap),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Category-wise Spending (Bar Chart)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 12),
                    CategoryBarChart(categoryData: categoryMap),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Current vs Previous Month Comparison (Grouped Bar)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 12),
                    GroupedBarChart(currentData: categoryMap, previousData: prevCatMap),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Spending by Person / Beneficiary (Donut)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 12),
                    ExpenseDonutChart(categoryData: personMap),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

