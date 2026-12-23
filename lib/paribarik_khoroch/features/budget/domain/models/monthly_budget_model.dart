class MonthlyBudgetModel {
  final String monthKey; // e.g. "2026-10"
  final double expectedIncome;
  final double fixedCommitments; // House rent, loan emi, savings
  final double monthlyMegaBazarBudget; // Big bazar at month start (exempt from daily alarms)
  final double regularDailyExpenseBudget; // Regular variable expense for remaining days
  final bool alertEnabled;
  final double warningThresholdPercent; // default 80%

  MonthlyBudgetModel({
    required this.monthKey,
    this.expectedIncome = 0.0,
    this.fixedCommitments = 0.0,
    this.monthlyMegaBazarBudget = 0.0,
    this.regularDailyExpenseBudget = 0.0,
    this.alertEnabled = true,
    this.warningThresholdPercent = 80.0,
  });

  Map<String, dynamic> toMap() => {
        'monthKey': monthKey,
        'expectedIncome': expectedIncome,
        'fixedCommitments': fixedCommitments,
        'monthlyMegaBazarBudget': monthlyMegaBazarBudget,
        'regularDailyExpenseBudget': regularDailyExpenseBudget,
        'alertEnabled': alertEnabled,
        'warningThresholdPercent': warningThresholdPercent,
      };

  factory MonthlyBudgetModel.fromMap(Map<String, dynamic> map) {
    return MonthlyBudgetModel(
      monthKey: map['monthKey'] ?? '',
      expectedIncome: (map['expectedIncome'] is num) ? (map['expectedIncome'] as num).toDouble() : 0.0,
      fixedCommitments: (map['fixedCommitments'] is num) ? (map['fixedCommitments'] as num).toDouble() : 0.0,
      monthlyMegaBazarBudget:
          (map['monthlyMegaBazarBudget'] is num) ? (map['monthlyMegaBazarBudget'] as num).toDouble() : 0.0,
      regularDailyExpenseBudget:
          (map['regularDailyExpenseBudget'] is num) ? (map['regularDailyExpenseBudget'] as num).toDouble() : 0.0,
      alertEnabled: map['alertEnabled'] ?? true,
      warningThresholdPercent:
          (map['warningThresholdPercent'] is num) ? (map['warningThresholdPercent'] as num).toDouble() : 80.0,
    );
  }

  MonthlyBudgetModel copyWith({
    String? monthKey,
    double? expectedIncome,
    double? fixedCommitments,
    double? monthlyMegaBazarBudget,
    double? regularDailyExpenseBudget,
    bool? alertEnabled,
    double? warningThresholdPercent,
  }) {
    return MonthlyBudgetModel(
      monthKey: monthKey ?? this.monthKey,
      expectedIncome: expectedIncome ?? this.expectedIncome,
      fixedCommitments: fixedCommitments ?? this.fixedCommitments,
      monthlyMegaBazarBudget: monthlyMegaBazarBudget ?? this.monthlyMegaBazarBudget,
      regularDailyExpenseBudget: regularDailyExpenseBudget ?? this.regularDailyExpenseBudget,
      alertEnabled: alertEnabled ?? this.alertEnabled,
      warningThresholdPercent: warningThresholdPercent ?? this.warningThresholdPercent,
    );
  }
}

