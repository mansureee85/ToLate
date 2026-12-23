import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/models/monthly_budget_model.dart';

class BudgetRepository {
  static final BudgetRepository instance = BudgetRepository._internal();
  BudgetRepository._internal();

  static const String _prefKeyBudgets = 'paribarik_monthly_budgets_v1';

  Future<MonthlyBudgetModel> getBudgetForMonth(String monthKey) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString('${_prefKeyBudgets}_$monthKey');
    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final map = jsonDecode(jsonStr) as Map<String, dynamic>;
        return MonthlyBudgetModel.fromMap(map);
      } catch (_) {}
    }
    // Return empty model for this month
    return MonthlyBudgetModel(monthKey: monthKey);
  }

  Future<void> saveBudget(MonthlyBudgetModel budget) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = jsonEncode(budget.toMap());
    await prefs.setString('${_prefKeyBudgets}_${budget.monthKey}', jsonStr);
  }
}

