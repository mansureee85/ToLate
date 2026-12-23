import '../models/expense_model.dart';
import '../mappers/expense_firestore_mapper.dart';
import '../../../../data/repositories/finance_repository.dart';
import '../../../../data/repositories/finance_repository_impl.dart';
import '../../../../shared/enums/transaction_type.dart';

abstract class ExpenseRemoteDataSource {
  Future<List<ExpenseModel>> getExpenses({String? month});
  Future<void> saveExpense(ExpenseModel expense);
  Future<void> updateExpense(ExpenseModel expense);
  Future<void> deleteExpense(String id);
}

class ExpenseRemoteDataSourceImpl implements ExpenseRemoteDataSource {
  final FinanceRepository _financeRepository;

  ExpenseRemoteDataSourceImpl({FinanceRepository? financeRepository})
      : _financeRepository = financeRepository ?? FinanceRepositoryImpl.sharedInstance;

  @override
  Future<List<ExpenseModel>> getExpenses({String? month}) async {
    final transactions = _financeRepository.getTransactions(
      monthKey: month,
    ).where((t) => t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase).toList();

    return transactions.map(ExpenseFirestoreMapper.fromTransactionModel).toList();
  }

  @override
  Future<void> saveExpense(ExpenseModel expense) async {
    final transaction = ExpenseFirestoreMapper.toTransactionModel(expense);
    await _financeRepository.addTransaction(transaction);
  }

  @override
  Future<void> updateExpense(ExpenseModel expense) async {
    final transaction = ExpenseFirestoreMapper.toTransactionModel(expense);
    await _financeRepository.deleteTransaction(expense.id);
    await _financeRepository.addTransaction(transaction);
  }

  @override
  Future<void> deleteExpense(String id) async {
    await _financeRepository.deleteTransaction(id);
  }
}

