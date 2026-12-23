import '../../shared/models/loan_model.dart';

class LoanAlarmSlot {
  final int id;
  final String loanName;
  final double amount;
  final String deductionFrom;
  final int deductionDay;
  final DateTime scheduledTime;

  const LoanAlarmSlot({
    required this.id,
    required this.loanName,
    required this.amount,
    required this.deductionFrom,
    required this.deductionDay,
    required this.scheduledTime,
  });
}

class LoanInstallmentAlarmScheduler {
  static const int baseNotificationId = 8100;
  static const List<int> afternoonHours = [16, 17]; // 4:00 PM & 5:00 PM

  static int notificationIdFor(int loanIndex, int hourIndex) =>
      baseNotificationId + (loanIndex * 10) + hourIndex;

  static List<LoanAlarmSlot> computeUpcomingSlots({
    required List<LoanModel> loans,
    required DateTime now,
    required bool Function(LoanModel loan, DateTime date) isPaidForDate,
  }) {
    final slots = <LoanAlarmSlot>[];
    final recurring = loans
        .where((l) => l.isActive && l.isRecurring && l.remainingAmount > 0 && l.monthlyInstallment > 0)
        .toList();

    for (int i = 0; i < recurring.length && i < 10; i++) {
      final loan = recurring[i];
      final day = loan.deductionDayOfMonth.clamp(1, 28);
      DateTime targetDate = loan.nextInstallmentDate ?? DateTime(now.year, now.month, day);

      if (isPaidForDate(loan, targetDate) ||
          DateTime(targetDate.year, targetDate.month, targetDate.day, afternoonHours.last).isBefore(now)) {
        targetDate = DateTime(targetDate.year, targetDate.month + 1, day);
      }

      for (int hIdx = 0; hIdx < afternoonHours.length; hIdx++) {
        final time = DateTime(targetDate.year, targetDate.month, targetDate.day, afternoonHours[hIdx], 0);
        if (time.isAfter(now)) {
          slots.add(LoanAlarmSlot(
            id: notificationIdFor(i, hIdx),
            loanName: loan.lender,
            amount: loan.monthlyInstallment,
            deductionFrom: loan.deductionFrom,
            deductionDay: day,
            scheduledTime: time,
          ));
        }
      }
    }
    return slots;
  }
}
