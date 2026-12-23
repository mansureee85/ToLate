import '../../data/repositories/expense_repository.dart';

class ComparisonItem {
  final String key;
  final double currentAmount;
  final double previousAmount;
  final double difference;
  final double? percentageChange;

  ComparisonItem({
    required this.key,
    required this.currentAmount,
    required this.previousAmount,
  })  : difference = currentAmount - previousAmount,
        percentageChange = previousAmount > 0
            ? ((currentAmount - previousAmount) / previousAmount) * 100
            : null;
}

class FetchExpenseComparisonUseCase {
  final ExpenseRepository repository;

  FetchExpenseComparisonUseCase(this.repository);

  Future<List<ComparisonItem>> compareByCategory({
    required String currentMonthKey,
    required String previousMonthKey,
  }) async {
    final cur = await repository.getExpenses(month: currentMonthKey);
    final prev = await repository.getExpenses(month: previousMonthKey);

    final Map<String, double> curMap = {};
    for (final e in cur) {
      curMap[e.effectiveCategory] = (curMap[e.effectiveCategory] ?? 0) + e.amount;
    }

    final Map<String, double> prevMap = {};
    for (final e in prev) {
      prevMap[e.effectiveCategory] = (prevMap[e.effectiveCategory] ?? 0) + e.amount;
    }

    final allKeys = {...curMap.keys, ...prevMap.keys}.toList()..sort();
    return allKeys.map((k) {
      return ComparisonItem(
        key: k,
        currentAmount: curMap[k] ?? 0.0,
        previousAmount: prevMap[k] ?? 0.0,
      );
    }).toList();
  }
}
