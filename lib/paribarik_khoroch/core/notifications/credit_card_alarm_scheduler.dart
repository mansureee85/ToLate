import '../../shared/models/credit_card_model.dart';

class CreditCardAlarmSlot {
  final int id;
  final DateTime scheduledTime;

  const CreditCardAlarmSlot({required this.id, required this.scheduledTime});
}

class CreditCardAlarmScheduler {
  static const int graceDays = 15;
  static const List<int> alarmHours = [9, 13, 18]; // 9 AM, 1 PM, 6 PM
  static const int baseNotificationId = 7400;

  static int notificationIdFor(int cardIndex, int hourIndex) {
    return baseNotificationId + (cardIndex * 10) + hourIndex;
  }

  /// Exact due date = Statement Date + 15 days (automatically handles 28/29/30/31-day months).
  static DateTime dueDateForStatementMonth({
    required int year,
    required int month,
    required int statementDay,
  }) {
    return DateTime(year, month, statementDay).add(const Duration(days: graceDays));
  }

  /// Due date falling in (year, month), calculated from the previous month's statement date.
  static DateTime dueDateInMonth({
    required int year,
    required int month,
    required int statementDay,
  }) {
    final prevYear = month == 1 ? year - 1 : year;
    final prevMonth = month == 1 ? 12 : month - 1;
    return dueDateForStatementMonth(
      year: prevYear,
      month: prevMonth,
      statementDay: statementDay,
    );
  }

  /// True ONLY on the exact calculated due date (not 1st-6th or any other day).
  static bool isExactDueDate({
    required DateTime date,
    required int statementDay,
  }) {
    final due = dueDateInMonth(
      year: date.year,
      month: date.month,
      statementDay: statementDay,
    );
    return date.year == due.year && date.month == due.month && date.day == due.day;
  }

  /// Returns the upcoming exact due date (either this month's if not yet past 6 PM, or next month's).
  static DateTime nextDueDate({
    required DateTime now,
    required int statementDay,
  }) {
    final thisMonthDue = dueDateInMonth(
      year: now.year,
      month: now.month,
      statementDay: statementDay,
    );
    final lastAlarmToday = DateTime(
      thisMonthDue.year,
      thisMonthDue.month,
      thisMonthDue.day,
      alarmHours.last,
      0,
    );
    if (!now.isAfter(lastAlarmToday)) return thisMonthDue;
    return dueDateForStatementMonth(
      year: now.year,
      month: now.month,
      statementDay: statementDay,
    );
  }

  static List<CreditCardAlarmSlot> computeUpcomingAlarmSlots({
    required CreditCardModel card,
    required int cardIndex,
    required DateTime now,
  }) {
    if (card.totalOutstanding <= 0) return [];
    final due = nextDueDate(now: now, statementDay: card.statementDay);
    final slots = <CreditCardAlarmSlot>[];
    for (int i = 0; i < alarmHours.length; i++) {
      final time = DateTime(due.year, due.month, due.day, alarmHours[i], 0);
      if (time.isAfter(now)) {
        slots.add(CreditCardAlarmSlot(
          id: notificationIdFor(cardIndex, i),
          scheduledTime: time,
        ));
      }
    }
    return slots;
  }
}
