import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import '../../data/models/expense_model.dart';
import '../../data/repositories/expense_repository.dart';
import '../../domain/usecases/fetch_monthly_expenses_usecase.dart';
import '../../domain/usecases/fetch_expense_summary_usecase.dart';
import '../../domain/usecases/delete_expense_usecase.dart';
import '../../../ai/voice/voice_split_parser.dart';

class ExpenseOverviewController extends ChangeNotifier {
  final FetchMonthlyExpensesUseCase fetchMonthlyExpenses;
  final FetchExpenseSummaryUseCase fetchExpenseSummary;
  final DeleteExpenseUseCase deleteExpense;
  final ExpenseRepository repository;

  DateTime _selectedDate = DateTime.now();
  String _selectedFilter = 'All';
  String _searchQuery = '';
  bool _isLoading = false;
  String? _errorMessage;

  List<ExpenseModel> _allMonthlyExpenses = [];
  Map<String, dynamic> _summaryData = {};
  ExpenseModel? _recentlyDeletedExpense;

  ExpenseOverviewController({
    required this.fetchMonthlyExpenses,
    required this.fetchExpenseSummary,
    required this.deleteExpense,
    required this.repository,
  });

  DateTime get selectedDate => _selectedDate;
  String get selectedFilter => _selectedFilter;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  double get totalAmount => (_summaryData['totalAmount'] as num?)?.toDouble() ?? 0.0;
  int get transactionCount => (_summaryData['transactionCount'] as int?) ?? 0;
  int get distinctDaysCount => (_summaryData['distinctDaysCount'] as int?) ?? 0;
  double? get momPercentage => (_summaryData['percentageChange'] as num?)?.toDouble();
  String? get previousMonthName => _summaryData['previousMonthName'] as String?;

  List<ExpenseModel> get filteredExpenses {
    var list = _allMonthlyExpenses.where((e) => e.forWhom != 'Office').toList();

    if (_selectedFilter != 'All') {
      list = list.where((e) {
        if (_selectedFilter == 'Family') {
          return e.forWhom == 'Family';
        } else if (_selectedFilter == 'Office') {
          return e.forWhom == 'Office';
        } else {
          return VoiceSplitParser.matchesMember(e.forWhom, _selectedFilter);
        }
      }).toList();
    }

    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.trim().toLowerCase();
      list = list.where((e) {
        return e.effectiveItem.toLowerCase().contains(q) ||
            e.effectiveCategory.toLowerCase().contains(q) ||
            e.effectiveForWhom.toLowerCase().contains(q) ||
            e.effectivePaidBy.toLowerCase().contains(q) ||
            e.effectivePaymentMethod.toLowerCase().contains(q) ||
            (e.note ?? '').toLowerCase().contains(q);
      }).toList();
    }

    return list;
  }

  Future<void> loadExpenses() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final monthKey = DateFormat('yyyy-MM').format(_selectedDate);
      final prevMonthKey = DateFormat('yyyy-MM').format(
        DateTime(_selectedDate.year, _selectedDate.month - 1, 1),
      );
      _allMonthlyExpenses = await fetchMonthlyExpenses.execute(monthKey);
      final summary = await fetchExpenseSummary.execute(
        currentMonthKey: monthKey,
        previousMonthKey: prevMonthKey,
      );
      _summaryData = {
        'totalAmount': summary.totalAmount,
        'transactionCount': summary.transactionCount,
        'distinctDaysCount': summary.distinctDaysCount,
        'percentageChange': summary.percentageChange,
        'previousMonthName': DateFormat('MMM').format(
          DateTime(_selectedDate.year, _selectedDate.month - 1, 1),
        ),
      };
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSelectedDate(DateTime date) {
    _selectedDate = date;
    loadExpenses();
  }

  void setSelectedFilter(String filter) {
    _selectedFilter = filter;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<bool> deleteItem(ExpenseModel item, {bool soft = true}) async {
    _recentlyDeletedExpense = item;
    await deleteExpense.execute(item.id, softDelete: soft);
    _allMonthlyExpenses.removeWhere((e) => e.id == item.id);
    await loadExpenses();
    return true;
  }

  Future<bool> undoDelete() async {
    if (_recentlyDeletedExpense == null) return false;
    final item = _recentlyDeletedExpense!;
    _recentlyDeletedExpense = null;
    final restored = await repository.createExpense(item);
    if (restored != null) {
      await loadExpenses();
      return true;
    }
    return false;
  }
}
