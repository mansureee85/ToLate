import '../../data/repositories/expense_repository.dart';

class ExpenseMonthlySummary {
  final double totalAmount;
  final int transactionCount;
  final int distinctDaysCount;
  final double? previousMonthTotal;

  const ExpenseMonthlySummary({
    required this.totalAmount,
    required this.transactionCount,
    required this.distinctDaysCount,
    this.previousMonthTotal,
  });

  double? get percentageChange {
    if (previousMonthTotal == null || previousMonthTotal == 0) return null;
    return ((totalAmount - previousMonthTotal!) / previousMonthTotal!) * 100;
  }
}

class FetchExpenseSummaryUseCase {
  final ExpenseRepository repository;

  FetchExpenseSummaryUseCase(this.repository);

  Future<ExpenseMonthlySummary> execute({
    required String currentMonthKey,
    String? previousMonthKey,
  }) async {
    final currentList = await repository.getExpenses(month: currentMonthKey);
    final total = currentList.fold(0.0, (sum, e) => sum + e.amount);
    final days = currentList.map((e) => e.date.day).toSet().length;

    double? prevTotal;
    if (previousMonthKey != null) {
      final prevList = await repository.getExpenses(month: previousMonthKey);
      if (prevList.isNotEmpty) {
        prevTotal = prevList.fold<double>(0.0, (sum, e) => sum + e.amount);
      }
    }

    return ExpenseMonthlySummary(
      totalAmount: total,
      transactionCount: currentList.length,
      distinctDaysCount: days,
      previousMonthTotal: prevTotal,
    );
  }
}
