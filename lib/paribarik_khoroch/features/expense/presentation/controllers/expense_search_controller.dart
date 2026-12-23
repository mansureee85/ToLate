import 'package:flutter/foundation.dart';
import '../../data/models/expense_model.dart';

class ExpenseSearchController extends ChangeNotifier {
  String _query = '';
  List<ExpenseModel> _allExpenses = [];

  String get query => _query;

  void setExpenses(List<ExpenseModel> expenses) {
    _allExpenses = expenses;
    notifyListeners();
  }

  void setQuery(String query) {
    _query = query;
    notifyListeners();
  }

  List<ExpenseModel> get searchResults {
    if (_query.trim().isEmpty) return _allExpenses;
    final q = _query.trim().toLowerCase();
    return _allExpenses.where((e) {
      return e.effectiveItem.toLowerCase().contains(q) ||
          e.effectiveCategory.toLowerCase().contains(q) ||
          e.effectiveForWhom.toLowerCase().contains(q) ||
          e.effectivePaidBy.toLowerCase().contains(q) ||
          e.effectivePaymentMethod.toLowerCase().contains(q) ||
          (e.note ?? '').toLowerCase().contains(q);
    }).toList();
  }

  void clear() {
    _query = '';
    notifyListeners();
  }
}

