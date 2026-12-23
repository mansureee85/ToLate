import '../../shared/enums/transaction_type.dart';
import '../../shared/models/transaction_model.dart';

class SchoolFeeAlarmSlot {
  final int id;
  final DateTime scheduledTime;

  const SchoolFeeAlarmSlot({required this.id, required this.scheduledTime});
}

class SchoolFeeAlarmScheduler {
  static const int startDay = 1;
  static const int dueDay = 10;
  static const List<int> alarmHours = [8, 9, 10, 11, 12];
  static const int baseNotificationId = 7100;

  static int notificationIdFor(int day, int hour) {
    return baseNotificationId + (day * 10) + (hour - 8);
  }

  static List<int> get allSlotIds {
    final ids = <int>[];
    for (int day = startDay; day <= dueDay; day++) {
      for (final hour in alarmHours) {
        ids.add(notificationIdFor(day, hour));
      }
    }
    return ids;
  }

  static bool isWithinAlertWindow(DateTime date) {
    return date.day >= startDay && date.day <= dueDay;
  }

  static String _monthKey(int year, int month) =>
      '$year-${month.toString().padLeft(2, '0')}';

  /// Computes upcoming hourly alarm slots (8:00 AM - 12:00 PM) for days 1..10.
  /// Skips any month present in [paidMonthKeys] (or current month if [isPaidThisMonth])
  /// so multi-month advance payments automatically skip all paid months.
  static List<SchoolFeeAlarmSlot> computeUpcomingAlarmSlots({
    required DateTime now,
    required bool isPaidThisMonth,
    Set<String> paidMonthKeys = const {},
  }) {
    final paid = {
      ...paidMonthKeys,
      if (isPaidThisMonth) _monthKey(now.year, now.month),
    };
    int targetYear = now.day <= dueDay ? now.year : (now.month == 12 ? now.year + 1 : now.year);
    int targetMonth = now.day <= dueDay ? now.month : (now.month == 12 ? 1 : now.month + 1);
    for (int i = 0; i < 12; i++) {
      if (!paid.contains(_monthKey(targetYear, targetMonth))) break;
      if (targetMonth == 12) {
        targetYear += 1;
        targetMonth = 1;
      } else {
        targetMonth += 1;
      }
    }

    final slots = <SchoolFeeAlarmSlot>[];
    for (int day = startDay; day <= dueDay; day++) {
      for (final hour in alarmHours) {
        final time = DateTime(targetYear, targetMonth, day, hour, 0);
        if (time.isAfter(now)) {
          slots.add(SchoolFeeAlarmSlot(
            id: notificationIdFor(day, hour),
            scheduledTime: time,
          ));
        }
      }
    }
    return slots;
  }

  static bool isSchoolFeeTransaction(TransactionModel tx) {
    if (tx.type != TransactionType.expense) return false;
    if ((tx.subcategory ?? '').toLowerCase() == 'exam fee') return false;
    final forWhom = (tx.forWhom ?? '').toLowerCase();
    final isForDaughters = forWhom.contains('samia') ||
        forWhom.contains('saria') ||
        forWhom.contains('family') ||
        forWhom.isEmpty;
    if (!isForDaughters) return false;

    final combined = '${tx.category} ${tx.item} ${tx.note}'.toLowerCase();
    return combined.contains('school') ||
        combined.contains('tuition') ||
        combined.contains('education') ||
        combined.contains('স্কুল') ||
        combined.contains('টিউশন') ||
        combined.contains('ফি');
  }
}
