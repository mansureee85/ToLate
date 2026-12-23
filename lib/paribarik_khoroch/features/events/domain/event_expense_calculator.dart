import '../../../shared/enums/transaction_type.dart';
import '../../../shared/models/transaction_model.dart';

enum EventPeriod { thisMonth, thisYear, allTime }

class EventSummary {
  final String eventName;
  final double totalExpense;
  final double totalRefund;
  final DateTime latestDate;
  final List<TransactionModel> transactions;

  const EventSummary({
    required this.eventName,
    required this.totalExpense,
    required this.totalRefund,
    required this.latestDate,
    required this.transactions,
  });

  double get netCost => (totalExpense - totalRefund).clamp(0.0, double.infinity);
}

class EventExpenseCalculator {
  static List<String> distinctEventNames(List<TransactionModel> allTransactions) {
    final names = <String>{};
    for (final t in allTransactions) {
      final e = t.eventName?.trim() ?? '';
      if (e.isNotEmpty) names.add(e);
    }
    return names.toList();
  }

  static String? detectEventFromVoice(String rawText) {
    final lower = rawText.toLowerCase();
    if (lower.contains('ডিপপ্রকৌশল') || lower.contains('ডিপ্লোমা প্রকৌশল') || lower.contains('সমিতি')) {
      return lower.contains('ঢাকা') ? 'ডিপপ্রকৌশল ঢাকা সফর' : 'ডিপপ্রকৌশল সফর';
    }
    if (lower.contains('মারা') || lower.contains('মৃত্যু') || lower.contains('জানাজা')) {
      if (lower.contains('মামি') || lower.contains('মামী')) return 'মেজো মামির মৃত্যু';
      return 'পারিবারিক শোক / জানাজা';
    }
    if (lower.contains('ঈদ')) return 'ঈদ সফর / উপলক্ষ';
    if (lower.contains('বিয়ে') || lower.contains('বিয়ে') || lower.contains('অনুষ্ঠান')) {
      return 'পারিবারিক অনুষ্ঠান';
    }
    if (lower.contains('সফর') || lower.contains('ট্যুর') || lower.contains('tour')) {
      return lower.contains('ঢাকা') ? 'ঢাকা সফর' : 'সফর / ট্যুর';
    }
    return null;
  }

  static List<EventSummary> calculate(
    List<TransactionModel> allTransactions, {
    EventPeriod period = EventPeriod.thisYear,
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final grouped = <String, List<TransactionModel>>{};

    for (final t in allTransactions) {
      if (t.isPending) continue;
      final name = t.eventName?.trim() ?? '';
      if (name.isEmpty) continue;
      if (period == EventPeriod.thisMonth && (t.date.year != now.year || t.date.month != now.month)) continue;
      if (period == EventPeriod.thisYear && t.date.year != now.year) continue;
      grouped.putIfAbsent(name, () => []).add(t);
    }

    final list = grouped.entries.map((e) {
      final txs = e.value..sort((a, b) => b.date.compareTo(a.date));
      double exp = 0, ref = 0;
      for (final t in txs) {
        if (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase) {
          exp += t.amount;
        } else if (t.type == TransactionType.reimbursement || t.type == TransactionType.income) {
          ref += t.amount;
        }
      }
      return EventSummary(
        eventName: e.key,
        totalExpense: exp,
        totalRefund: ref,
        latestDate: txs.first.date,
        transactions: txs,
      );
    }).toList();

    list.sort((a, b) => b.latestDate.compareTo(a.latestDate));
    return list;
  }
}
