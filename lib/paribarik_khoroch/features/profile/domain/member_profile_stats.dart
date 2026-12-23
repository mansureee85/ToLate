import '../../../shared/models/transaction_model.dart';

class MemberProfileStats {
  final double totalSpent;
  final int transactionCount;
  final double dailyAverage;

  const MemberProfileStats({
    required this.totalSpent,
    required this.transactionCount,
    required this.dailyAverage,
  });

  factory MemberProfileStats.fromTransactions(List<TransactionModel> transactions, int daysCount) {
    final total = transactions.fold(0.0, (sum, t) => sum + t.amount);
    final count = transactions.length;
    final avg = daysCount > 0 ? total / daysCount : total;
    return MemberProfileStats(
      totalSpent: total,
      transactionCount: count,
      dailyAverage: avg,
    );
  }
}

