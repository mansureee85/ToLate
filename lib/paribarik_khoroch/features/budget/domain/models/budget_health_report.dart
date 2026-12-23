enum BudgetStatus {
  safe, // On track
  warning, // 80%-100% or high burn rate
  danger, // Over 100% or predicted to run out before month end
}

class BudgetHealthReport {
  final double totalBudget;
  final double regularSpent;
  final double megaBazarSpent;
  final double totalSpent;
  final double remainingBudget;
  final double safeDailySpendingLimit;
  final double currentDailyAverage;
  final int daysLeftInMonth;
  final int predictedExhaustionDay; // e.g. Day 22 if burn rate is high
  final BudgetStatus status;
  final String statusHeadline;
  final String adviceMessage;

  BudgetHealthReport({
    required this.totalBudget,
    required this.regularSpent,
    required this.megaBazarSpent,
    required this.totalSpent,
    required this.remainingBudget,
    required this.safeDailySpendingLimit,
    required this.currentDailyAverage,
    required this.daysLeftInMonth,
    required this.predictedExhaustionDay,
    required this.status,
    required this.statusHeadline,
    required this.adviceMessage,
  });
}

