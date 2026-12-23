import '../models/expense_draft_model.dart';
import '../models/expense_model.dart';
import 'expense_local_cache.dart';
import 'expense_remote_datasource.dart';

abstract class ExpenseRepository {
  static final ExpenseRepository instance = ExpenseRepositoryImpl();

  Future<List<ExpenseModel>> getExpenses({String? month});
  Future<ExpenseModel?> getExpenseById(String id);
  Future<ExpenseModel?> createExpense(ExpenseModel expense);
  Future<void> saveExpense(ExpenseModel expense);
  Future<void> updateExpense(ExpenseModel expense);
  Future<bool> deleteExpense(String id, {bool soft = true, bool softDelete = true});

  Future<void> saveDraft(ExpenseDraftModel draft);
  Future<ExpenseDraftModel?> getDraft();
  Future<void> clearDraft();

  Future<void> recordRecentItem(String item);
  Future<List<String>> getRecentItems();
  Future<void> recordRecentPerson(String person);
  Future<List<String>> getRecentPersons();
  Future<void> recordRecentCategory(String category);
  Future<List<String>> getRecentCategories();

  Future<void> saveCustomOtherValue(String fieldKey, String value);
  Future<List<String>> getCustomOtherValues(String fieldKey);

  Future<List<ExpenseModel>> fetchItemTransactions(String itemName);
}

class ExpenseRepositoryImpl implements ExpenseRepository {
  final ExpenseRemoteDataSource remoteDataSource;
  final ExpenseLocalCache localCache;
  final List<ExpenseModel> _inMemoryList = [];

  ExpenseRepositoryImpl({
    ExpenseRemoteDataSource? remoteDataSource,
    ExpenseLocalCache? localCache,
  })  : remoteDataSource = remoteDataSource ?? ExpenseRemoteDataSourceImpl(),
        localCache = localCache ?? ExpenseLocalCache();

  @override
  Future<List<ExpenseModel>> getExpenses({String? month}) async {
    final remoteExpenses = await remoteDataSource.getExpenses(month: month);
    // Remote data source is the single source of truth
    for (final exp in remoteExpenses) {
      final idx = _inMemoryList.indexWhere((e) => e.id == exp.id);
      if (idx == -1) {
        _inMemoryList.add(exp);
      } else {
        _inMemoryList[idx] = exp;
      }
    }
    // Remove items that are no longer in remote data source for that month
    if (month != null) {
      final remoteIds = remoteExpenses.map((e) => e.id).toSet();
      _inMemoryList.removeWhere((e) => e.month == month && !remoteIds.contains(e.id));
    }
    final list = _inMemoryList.where((e) => !e.isDeleted).toList();
    if (month == null) return List.unmodifiable(list);
    return list.where((e) => e.month == month).toList();
  }

  @override
  Future<ExpenseModel?> getExpenseById(String id) async {
    final match = _inMemoryList.where((e) => e.id == id && !e.isDeleted);
    return match.isNotEmpty ? match.first : null;
  }

  @override
  Future<void> saveExpense(ExpenseModel expense) async {
    final idx = _inMemoryList.indexWhere((e) => e.id == expense.id);
    if (idx != -1) {
      _inMemoryList[idx] = expense;
    } else {
      _inMemoryList.add(expense);
    }
    await remoteDataSource.saveExpense(expense);
    await localCache.recordRecentItem(expense.effectiveItem);
    if (expense.category == 'Other' && expense.categoryCustom != null) {
      await localCache.saveCustomOtherValue('category', expense.categoryCustom!);
    }
    if (expense.item == 'Other' && expense.itemCustom != null) {
      await localCache.saveCustomOtherValue('item', expense.itemCustom!);
    }
    if (expense.forWhom == 'Other' && expense.forWhomCustom != null) {
      await localCache.saveCustomOtherValue('forWhom', expense.forWhomCustom!);
    }
    if (expense.unit == 'Other' && expense.unitCustom != null) {
      await localCache.saveCustomOtherValue('unit', expense.unitCustom!);
    }
    if (expense.paidBy == 'Other' && expense.paidByCustom != null) {
      await localCache.saveCustomOtherValue('paidBy', expense.paidByCustom!);
    }
    if (expense.paymentMethod == 'Other' && expense.paymentMethodCustom != null) {
      await localCache.saveCustomOtherValue('paymentMethod', expense.paymentMethodCustom!);
    }
  }

  @override
  Future<void> updateExpense(ExpenseModel expense) async {
    final idx = _inMemoryList.indexWhere((e) => e.id == expense.id);
    if (idx != -1) {
      _inMemoryList[idx] = expense;
    } else {
      _inMemoryList.add(expense);
    }
    await remoteDataSource.updateExpense(expense);
    await localCache.recordRecentItem(expense.effectiveItem);
  }

  @override
  Future<ExpenseModel?> createExpense(ExpenseModel expense) async {
    await saveExpense(expense);
    return expense;
  }

  @override
  Future<bool> deleteExpense(String id, {bool soft = true, bool softDelete = true}) async {
    final useSoft = soft && softDelete;
    final idx = _inMemoryList.indexWhere((e) => e.id == id);
    if (idx != -1) {
      if (useSoft) {
        _inMemoryList[idx] = _inMemoryList[idx].copyWith(isDeleted: true);
      } else {
        _inMemoryList.removeAt(idx);
      }
      await remoteDataSource.deleteExpense(id);
      return true;
    }
    return false;
  }

  @override
  Future<void> saveDraft(ExpenseDraftModel draft) => localCache.saveDraft(draft);

  @override
  Future<ExpenseDraftModel?> getDraft() => localCache.getDraft();

  @override
  Future<void> clearDraft() => localCache.clearDraft();

  @override
  Future<void> recordRecentItem(String item) => localCache.recordRecentItem(item);

  @override
  Future<List<String>> getRecentItems() => localCache.getRecentItems();

  @override
  Future<void> recordRecentPerson(String person) => localCache.saveCustomOtherValue('recent_person', person);

  @override
  Future<List<String>> getRecentPersons() => localCache.getCustomOtherValues('recent_person');

  @override
  Future<void> recordRecentCategory(String category) => localCache.saveCustomOtherValue('recent_category', category);

  @override
  Future<List<String>> getRecentCategories() => localCache.getCustomOtherValues('recent_category');

  @override
  Future<void> saveCustomOtherValue(String fieldKey, String value) =>
      localCache.saveCustomOtherValue(fieldKey, value);

  @override
  Future<List<String>> getCustomOtherValues(String fieldKey) =>
      localCache.getCustomOtherValues(fieldKey);

  @override
  Future<List<ExpenseModel>> fetchItemTransactions(String itemName) async {
    final all = await getExpenses();
    final lowerItem = itemName.trim().toLowerCase();
    return all.where((e) => e.effectiveItem.trim().toLowerCase() == lowerItem).toList();
  }
}
