import '../../data/repositories/expense_repository.dart';

class DeleteExpenseUseCase {
  final ExpenseRepository repository;

  DeleteExpenseUseCase(this.repository);

  Future<void> execute(String id, {bool softDelete = true}) async {
    await repository.deleteExpense(id, softDelete: softDelete);
  }
}

