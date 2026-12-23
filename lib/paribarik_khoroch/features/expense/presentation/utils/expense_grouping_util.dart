import 'package:intl/intl.dart';
import '../../data/models/expense_model.dart';

class DayExpenseGroup {
  final String dateKey; // YYYY-MM-DD
  final DateTime date;
  final List<ExpenseModel> items;
  final double totalAmount;

  DayExpenseGroup({
    required this.dateKey,
    required this.date,
    required this.items,
    required this.totalAmount,
  });
}

class ExpenseGroupingUtil {
  static List<DayExpenseGroup> groupByDay(List<ExpenseModel> expenses) {
    final Map<String, List<ExpenseModel>> map = {};
    for (final exp in expenses) {
      final key = DateFormat('yyyy-MM-dd').format(exp.date);
      map.putIfAbsent(key, () => []).add(exp);
    }

    final sortedKeys = map.keys.toList()..sort((a, b) => b.compareTo(a));

    return sortedKeys.map((k) {
      final list = map[k]!;
      final total = list.fold(0.0, (sum, e) => sum + e.amount);
      return DayExpenseGroup(
        dateKey: k,
        date: list.first.date,
        items: list,
        totalAmount: total,
      );
    }).toList();
  }
}

