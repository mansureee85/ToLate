import '../../shared/enums/transaction_type.dart';
import '../../shared/models/transaction_model.dart';

class InternetBillAlarmSlot {
  final int id;
  final DateTime scheduledTime;

  const InternetBillAlarmSlot({required this.id, required this.scheduledTime});
}

class InternetBillAlarmScheduler {
  static const int startDay = 1;
  static const int dueDay = 5;
  static const double defaultBillAmount = 500.0;
  static const List<int> alarmHours = [9, 13, 19]; // 9 AM, 1 PM, 7 PM
  static const int baseNotificationId = 7300;

  static int notificationIdFor(int day, int hourIndex) {
    return baseNotificationId + (day * 10) + hourIndex;
  }

  static List<int> get allSlotIds {
    final ids = <int>[];
    for (int day = startDay; day <= dueDay; day++) {
      for (int i = 0; i < alarmHours.length; i++) {
        ids.add(notificationIdFor(day, i));
      }
    }
    return ids;
  }

  static bool isWithinAlertWindow(DateTime date) {
    return date.day >= startDay && date.day <= dueDay;
  }

  static List<InternetBillAlarmSlot> computeUpcomingAlarmSlots({
    required DateTime now,
    required bool isPaidThisMonth,
  }) {
    final useCurrentMonth = !isPaidThisMonth && now.day <= dueDay;
    final targetYear = useCurrentMonth
        ? now.year
        : (now.month == 12 ? now.year + 1 : now.year);
    final targetMonth = useCurrentMonth
        ? now.month
        : (now.month == 12 ? 1 : now.month + 1);

    final slots = <InternetBillAlarmSlot>[];
    for (int day = startDay; day <= dueDay; day++) {
      for (int i = 0; i < alarmHours.length; i++) {
        final time = DateTime(targetYear, targetMonth, day, alarmHours[i], 0);
        if (time.isAfter(now)) {
          slots.add(InternetBillAlarmSlot(
            id: notificationIdFor(day, i),
            scheduledTime: time,
          ));
        }
      }
    }
    return slots;
  }

  static bool isInternetBillTransaction(TransactionModel tx) {
    if (tx.type != TransactionType.expense &&
        tx.type != TransactionType.creditCardPurchase) {
      return false;
    }
    final combined = '${tx.category} ${tx.subcategory} ${tx.item} ${tx.note}'.toLowerCase();
    return combined.contains('internet') ||
        combined.contains('wifi') ||
        combined.contains('wi-fi') ||
        combined.contains('broadband') ||
        combined.contains('ইন্টারনেট') ||
        combined.contains('ওয়াইফাই') ||
        combined.contains('ওয়াইফাই') ||
        combined.contains('নেট বিল');
  }
}
