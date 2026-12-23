import 'dart:math';
import 'models/monthly_budget_model.dart';
import 'models/budget_health_report.dart';

class BudgetCalculator {
  static BudgetHealthReport calculate({
    required MonthlyBudgetModel budget,
    required double regularSpent,
    required double megaBazarSpent,
    required DateTime currentDate,
  }) {
    final year = currentDate.year;
    final month = currentDate.month;
    final totalDaysInMonth = DateTime(year, month + 1, 0).day;
    final currentDay = currentDate.day;
    final daysLeft = max(1, totalDaysInMonth - currentDay + 1);

    // If budget is not explicitly configured, derive from expected income or regular spent benchmark
    final totalRegularBudget = budget.regularDailyExpenseBudget > 0
        ? budget.regularDailyExpenseBudget
        : max(0.0, budget.expectedIncome - budget.fixedCommitments - budget.monthlyMegaBazarBudget);

    final remainingBudget = max(0.0, totalRegularBudget - regularSpent);

    // Safe daily spending limit for remaining days
    final safeDailyLimit = remainingBudget > 0 ? (remainingBudget / daysLeft) : 0.0;

    // Daily average spent so far (based strictly on regular expenses, excluding mega bazar)
    final daysPassed = max(1, currentDay);
    final dailyAvgSpent = regularSpent / daysPassed;

    // Predicted exhaustion day: if dailyAvgSpent continues, when will remaining money become 0?
    int predictedDay = totalDaysInMonth;
    if (dailyAvgSpent > 0 && totalRegularBudget > 0) {
      final daysCanSurvive = (totalRegularBudget / dailyAvgSpent).floor();
      predictedDay = min(totalDaysInMonth, max(1, daysCanSurvive));
    }

    BudgetStatus status = BudgetStatus.safe;
    String headline = '🟢 বাজেট নিয়ন্ত্রণে রয়েছে';
    String advice = 'দৈনিক সর্বোচ্চ ৳${safeDailyLimit.toStringAsFixed(0)} খরচ করলে শেষ ১০ দিন কোনো ধার করা লাগবে না।';

    if (totalRegularBudget > 0) {
      final percentSpent = (regularSpent / totalRegularBudget) * 100;

      if (regularSpent >= totalRegularBudget) {
        status = BudgetStatus.danger;
        headline = '🔴 বাজেট সীমা সম্পূর্ণ শেষ!';
        advice = 'রেগুলার বাজেট শেষ হয়ে গেছে। এখন থেকে অতিরিক্ত খরচ করলে ধার করতে হতে পারে!';
      } else if (predictedDay < totalDaysInMonth && (totalDaysInMonth - predictedDay) >= 3) {
        status = BudgetStatus.danger;
        headline = '⚠️ বিপদ সতর্কতা: $predictedDay তারিখের মধ্যে টাকা শেষ হতে পারে!';
        advice = 'বর্তমান খরচের গতি বজায় থাকলে মাসের শেষ ১০ দিন ধার করে চলতে হতে পারে। দৈনিক খরচ কমিয়ে ৳${safeDailyLimit.toStringAsFixed(0)}-এ নামিয়ে আনুন।';
      } else if (percentSpent >= budget.warningThresholdPercent || dailyAvgSpent > (safeDailyLimit * 1.25)) {
        status = BudgetStatus.warning;
        headline = '🟡 খরচের গতি বেশি (সতর্কতা)';
        advice = 'বাজেটের ${percentSpent.toStringAsFixed(0)}% খরচ হয়ে গেছে। বাকি $daysLeft দিনের জন্য দৈনিক ৳${safeDailyLimit.toStringAsFixed(0)}-এর বেশি খরচ করবেন না।';
      }
    }

    return BudgetHealthReport(
      totalBudget: totalRegularBudget,
      regularSpent: regularSpent,
      megaBazarSpent: megaBazarSpent,
      totalSpent: regularSpent + megaBazarSpent,
      remainingBudget: remainingBudget,
      safeDailySpendingLimit: safeDailyLimit,
      currentDailyAverage: dailyAvgSpent,
      daysLeftInMonth: daysLeft,
      predictedExhaustionDay: predictedDay,
      status: status,
      statusHeadline: headline,
      adviceMessage: advice,
    );
  }
}
