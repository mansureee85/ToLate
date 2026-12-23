import '../../data/models/expense_model.dart';
import '../../data/repositories/expense_repository.dart';

class CreateExpenseUseCase {
  final ExpenseRepository repository;

  CreateExpenseUseCase(this.repository);

  Future<void> execute(ExpenseModel expense) async {
    await repository.saveExpense(expense);
  }
}

