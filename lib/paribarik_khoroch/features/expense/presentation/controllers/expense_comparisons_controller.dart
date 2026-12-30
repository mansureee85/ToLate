import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/utils/item_name_normalizer.dart';
import '../widgets/comparison_trend_chart.dart';

class ComparisonItemEntry {
  final String itemName;
  final String category;
  final double currentAmount;
  final double previousAmount;

  const ComparisonItemEntry({
    required this.itemName,
    required this.category,
    required this.currentAmount,
    required this.previousAmount,
  });
}

class ComparisonGroupEntry {
  final String title;
  final double currentAmount;
  final double previousAmount;

  const ComparisonGroupEntry({
    required this.title,
    required this.currentAmount,
    required this.previousAmount,
  });
}

class ExpenseComparisonsController extends ChangeNotifier {
  final FinanceProvider financeProvider;

  late DateTime _selectedDate;
  int _selectedTabIndex = 0;
  final bool _isLoading = false;
  String? _errorMessage;

  ExpenseComparisonsController({required this.financeProvider}) {
    _selectedDate = financeProvider.selectedDate;
  }

  DateTime get selectedDate => _selectedDate;
  DateTime get previousDate => DateTime(_selectedDate.year, _selectedDate.month - 1, 1);
  int get selectedTabIndex => _selectedTabIndex;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void setTabIndex(int index) {
    if (_selectedTabIndex != index) {
      _selectedTabIndex = index;
      notifyListeners();
    }
  }

  void setMonth(DateTime date) {
    _selectedDate = DateTime(date.year, date.month, 1);
    notifyListeners();
  }

  void retry() {
    _errorMessage = null;
    notifyListeners();
  }

  List<TransactionModel> get currentExpenses {
    final key = DateFormatter.getMonthKey(_selectedDate);
    return financeProvider
        .getTransactions(monthKey: key)
        .where((t) => t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase)
        .toList();
  }

  List<TransactionModel> get previousExpenses {
    final key = DateFormatter.getMonthKey(previousDate);
    return financeProvider
        .getTransactions(monthKey: key)
        .where((t) => t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase)
        .toList();
  }

  double get currentTotal => currentExpenses.fold(0.0, (sum, t) => sum + t.amount);
  double get previousTotal => previousExpenses.fold(0.0, (sum, t) => sum + t.amount);

  List<ComparisonItemEntry> getItemComparisons() {
    final Map<String, double> curMap = {};
    final Map<String, String> catMap = {};
    for (final t in currentExpenses) {
      final item = ItemNameNormalizer.normalize(t.item, category: t.category);
      curMap[item] = (curMap[item] ?? 0.0) + t.amount;
      catMap[item] = t.category ?? 'Other';
    }

    final Map<String, double> prevMap = {};
    for (final t in previousExpenses) {
      final item = ItemNameNormalizer.normalize(t.item, category: t.category);
      prevMap[item] = (prevMap[item] ?? 0.0) + t.amount;
      catMap.putIfAbsent(item, () => t.category ?? 'Other');
    }

    final allItems = {...curMap.keys, ...prevMap.keys}.toList();
    allItems.sort((a, b) => (curMap[b] ?? 0.0).compareTo(curMap[a] ?? 0.0));

    return allItems.map((name) {
      return ComparisonItemEntry(
        itemName: name,
        category: catMap[name] ?? 'Other',
        currentAmount: curMap[name] ?? 0.0,
        previousAmount: prevMap[name] ?? 0.0,
      );
    }).toList();
  }

  List<ComparisonGroupEntry> getCategoryComparisons() {
    final Map<String, double> curMap = {};
    for (final t in currentExpenses) {
      final cat = t.category ?? 'Other';
      curMap[cat] = (curMap[cat] ?? 0.0) + t.amount;
    }

    final Map<String, double> prevMap = {};
    for (final t in previousExpenses) {
      final cat = t.category ?? 'Other';
      prevMap[cat] = (prevMap[cat] ?? 0.0) + t.amount;
    }

    final allCats = {...curMap.keys, ...prevMap.keys}.toList();
    allCats.sort((a, b) => (curMap[b] ?? 0.0).compareTo(curMap[a] ?? 0.0));

    return allCats.map((cat) {
      return ComparisonGroupEntry(
        title: cat,
        currentAmount: curMap[cat] ?? 0.0,
        previousAmount: prevMap[cat] ?? 0.0,
      );
    }).toList();
  }

  List<ComparisonGroupEntry> getPersonComparisons() {
    final Map<String, double> curMap = {};
    for (final t in currentExpenses) {
      final p = t.forWhom ?? 'Family';
      curMap[p] = (curMap[p] ?? 0.0) + t.amount;
    }

    final Map<String, double> prevMap = {};
    for (final t in previousExpenses) {
      final p = t.forWhom ?? 'Family';
      prevMap[p] = (prevMap[p] ?? 0.0) + t.amount;
    }

    final allPersons = {...curMap.keys, ...prevMap.keys}.toList();
    allPersons.sort((a, b) => (curMap[b] ?? 0.0).compareTo(curMap[a] ?? 0.0));

    return allPersons.map((p) {
      return ComparisonGroupEntry(
        title: p,
        currentAmount: curMap[p] ?? 0.0,
        previousAmount: prevMap[p] ?? 0.0,
      );
    }).toList();
  }

  List<ComparisonGroupEntry> getSourceComparisons() {
    final Map<String, double> curMap = {};
    for (final t in currentExpenses) {
      final s = t.paidBy;
      curMap[s] = (curMap[s] ?? 0.0) + t.amount;
    }

    final Map<String, double> prevMap = {};
    for (final t in previousExpenses) {
      final s = t.paidBy;
      prevMap[s] = (prevMap[s] ?? 0.0) + t.amount;
    }

    final allSources = {...curMap.keys, ...prevMap.keys}.toList();
    allSources.sort((a, b) => (curMap[b] ?? 0.0).compareTo(curMap[a] ?? 0.0));

    return allSources.map((s) {
      return ComparisonGroupEntry(
        title: s,
        currentAmount: curMap[s] ?? 0.0,
        previousAmount: prevMap[s] ?? 0.0,
      );
    }).toList();
  }

  List<TrendPoint> getTrendPoints() {
    final points = <TrendPoint>[];
    for (int i = 5; i >= 0; i--) {
      final d = DateTime(_selectedDate.year, _selectedDate.month - i, 1);
      final key = DateFormatter.getMonthKey(d);
      final total = financeProvider
          .getTransactions(monthKey: key)
          .where((t) => t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase)
          .fold(0.0, (sum, t) => sum + t.amount);

      points.add(TrendPoint(
        monthLabel: DateFormat('MMM').format(d),
        amount: total,
        isCurrent: i == 0,
      ));
    }
    return points;
  }

  List<TransactionModel> getTransactionsForItem(String itemName) {
    return currentExpenses
        .where((t) => ItemNameNormalizer.normalize(t.item, category: t.category) == itemName)
        .toList();
  }
}

