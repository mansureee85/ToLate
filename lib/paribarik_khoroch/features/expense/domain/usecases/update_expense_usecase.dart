import '../../data/models/expense_model.dart';
import '../../data/repositories/expense_repository.dart';

class UpdateExpenseUseCase {
  final ExpenseRepository repository;

  UpdateExpenseUseCase(this.repository);

  Future<void> execute(ExpenseModel expense) async {
    final updated = expense.copyWith(updatedAt: DateTime.now());
    await repository.updateExpense(updated);
  }
}

