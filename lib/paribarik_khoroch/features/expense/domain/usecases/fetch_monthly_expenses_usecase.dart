import '../../data/models/expense_model.dart';
import '../../data/repositories/expense_repository.dart';

class FetchMonthlyExpensesUseCase {
  final ExpenseRepository repository;

  FetchMonthlyExpensesUseCase(this.repository);

  Future<List<ExpenseModel>> execute(String monthKey) async {
    return repository.getExpenses(month: monthKey);
  }
}

