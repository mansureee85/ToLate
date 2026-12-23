import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../../shared/models/credit_card_model.dart';
import '../../shared/models/loan_model.dart';
import 'credit_card_alarm_scheduler.dart';
import 'internet_bill_alarm_scheduler.dart';
import 'loan_installment_alarm_scheduler.dart';
import 'school_fee_alarm_scheduler.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  final List<Map<String, dynamic>> _scheduledNotifications = [];
  bool _initialized = false;

  List<Map<String, dynamic>> get scheduledNotifications =>
      List.unmodifiable(_scheduledNotifications);

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      tz_data.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Dhaka'));
      const androidSettings = AndroidInitializationSettings('@mipmap/launcher_icon');
      const initSettings = InitializationSettings(android: androidSettings);
      await _plugin.initialize(settings: initSettings);
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
      await android?.requestExactAlarmsPermission();
      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService init skipped (test/non-mobile): $e');
    }
  }

  NotificationDetails _alarmDetails() {
    const android = AndroidNotificationDetails(
      'school_fee_alarm_channel',
      'School Fee Alarm',
      channelDescription: 'Hourly alarm for Samia & Saria school fee (1st-7th, 8 AM - 12 PM)',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      enableVibration: true,
      fullScreenIntent: true,
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
    );
    return const NotificationDetails(android: android);
  }

  Future<void> syncSchoolFeeAlarms({
    required bool enabled,
    required bool isPaidThisMonth,
    Set<String> paidMonthKeys = const {},
    DateTime? now,
  }) async {
    _scheduledNotifications.removeWhere((n) => n['type'] == 'school_fee');
    for (final id in SchoolFeeAlarmScheduler.allSlotIds) {
      if (_initialized) {
        try {
          await _plugin.cancel(id: id);
        } catch (_) {}
      }
    }
    if (!enabled) return;

    final slots = SchoolFeeAlarmScheduler.computeUpcomingAlarmSlots(
      now: now ?? DateTime.now(),
      isPaidThisMonth: isPaidThisMonth,
      paidMonthKeys: paidMonthKeys,
    );
    const title = 'স্কুল ফি অ্যালার্ম: সামিয়া ও সারিয়া';
    const body = 'সামিয়া ও সারিয়ার স্কুল ফি দিয়েছেন কি না? ১ থেকে ১০ তারিখের মধ্যে পরিশোধ করুন।';

    for (final slot in slots) {
      _scheduledNotifications.add({
        'id': 'school_fee_${slot.id}',
        'title': title,
        'body': body,
        'scheduledDate': slot.scheduledTime.toIso8601String(),
        'type': 'school_fee',
      });
      if (_initialized) {
        try {
          await _plugin.zonedSchedule(
            id: slot.id,
            title: title,
            body: body,
            scheduledDate: tz.TZDateTime.from(slot.scheduledTime, tz.local),
            notificationDetails: _alarmDetails(),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          );
        } catch (e) {
          debugPrint('School fee alarm schedule error: $e');
        }
      }
    }
  }

  Future<void> syncInternetBillAlarms({
    required bool enabled,
    required bool isPaidThisMonth,
    DateTime? now,
  }) async {
    _scheduledNotifications.removeWhere((n) => n['type'] == 'internet_bill');
    for (final id in InternetBillAlarmScheduler.allSlotIds) {
      if (_initialized) {
        try {
          await _plugin.cancel(id: id);
        } catch (_) {}
      }
    }
    if (!enabled) return;

    final slots = InternetBillAlarmScheduler.computeUpcomingAlarmSlots(
      now: now ?? DateTime.now(),
      isPaidThisMonth: isPaidThisMonth,
    );
    const title = 'ইন্টারনেট / ওয়াইফাই বিল অ্যালার্ম (৳৫০০)';
    const body = 'ইন্টারনেট বিল পেমেন্ট করেছেন কি না? ১ থেকে ৫ তারিখের মধ্যে ৳৫০০ পরিশোধ করুন।';

    for (final slot in slots) {
      _scheduledNotifications.add({
        'id': 'internet_bill_${slot.id}',
        'title': title,
        'body': body,
        'scheduledDate': slot.scheduledTime.toIso8601String(),
        'type': 'internet_bill',
      });
      if (_initialized) {
        try {
          await _plugin.zonedSchedule(
            id: slot.id,
            title: title,
            body: body,
            scheduledDate: tz.TZDateTime.from(slot.scheduledTime, tz.local),
            notificationDetails: _alarmDetails(),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          );
        } catch (e) {
          debugPrint('Internet bill alarm schedule error: $e');
        }
      }
    }
  }

  Future<void> syncLoanInstallmentAlarms({
    required bool enabled,
    required List<LoanModel> loans,
    required bool Function(LoanModel loan, DateTime date) isPaidForDate,
    DateTime? now,
  }) async {
    _scheduledNotifications.removeWhere((n) => n['type'] == 'loan_alarm');
    for (int i = 0; i < 10; i++) {
      for (int h = 0; h < LoanInstallmentAlarmScheduler.afternoonHours.length; h++) {
        if (_initialized) {
          try {
            await _plugin.cancel(id: LoanInstallmentAlarmScheduler.notificationIdFor(i, h));
          } catch (_) {}
        }
      }
    }
    if (!enabled) return;

    final slots = LoanInstallmentAlarmScheduler.computeUpcomingSlots(
      loans: loans,
      now: now ?? DateTime.now(),
      isPaidForDate: isPaidForDate,
    );
    for (final slot in slots) {
      final title = 'লোন কিস্তি অ্যালার্ম: ${slot.loanName}';
      final body =
          'আজ ${slot.deductionDay} তারিখ — ${slot.loanName}-এর কিস্তি ৳${slot.amount.toStringAsFixed(0)} (${slot.deductionFrom}) কেটেছে কি না? অ্যাপে ঢুকে হ্যাঁ বা না জানান।';
      _scheduledNotifications.add({
        'id': 'loan_alarm_${slot.id}',
        'title': title,
        'body': body,
        'scheduledDate': slot.scheduledTime.toIso8601String(),
        'type': 'loan_alarm',
      });
      if (_initialized) {
        try {
          await _plugin.zonedSchedule(
            id: slot.id,
            title: title,
            body: body,
            scheduledDate: tz.TZDateTime.from(slot.scheduledTime, tz.local),
            notificationDetails: _alarmDetails(),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          );
        } catch (e) {
          debugPrint('Loan alarm schedule error: $e');
        }
      }
    }
  }

  Future<void> syncCreditCardDueAlarms({
    required bool enabled,
    required List<CreditCardModel> cards,
    DateTime? now,
  }) async {
    _scheduledNotifications.removeWhere((n) => n['type'] == 'card');
    for (int cIdx = 0; cIdx < 10; cIdx++) {
      for (int hIdx = 0; hIdx < CreditCardAlarmScheduler.alarmHours.length; hIdx++) {
        if (_initialized) {
          try {
            await _plugin.cancel(id: CreditCardAlarmScheduler.notificationIdFor(cIdx, hIdx));
          } catch (_) {}
        }
      }
    }
    if (!enabled) return;

    final current = now ?? DateTime.now();
    for (int i = 0; i < cards.length; i++) {
      final card = cards[i];
      final slots = CreditCardAlarmScheduler.computeUpcomingAlarmSlots(
        card: card,
        cardIndex: i,
        now: current,
      );
      final title = 'ক্রেডিট কার্ড বিল অ্যালার্ম: ${card.name}';
      final body =
          'আজ বিল পরিশোধের শেষ দিন! বকেয়া ৳${card.totalOutstanding.toStringAsFixed(0)} পরিশোধ করুন।';
      for (final slot in slots) {
        _scheduledNotifications.add({
          'id': 'card_${slot.id}',
          'title': title,
          'body': body,
          'scheduledDate': slot.scheduledTime.toIso8601String(),
          'type': 'card',
        });
        if (_initialized) {
          try {
            await _plugin.zonedSchedule(
              id: slot.id,
              title: title,
              body: body,
              scheduledDate: tz.TZDateTime.from(slot.scheduledTime, tz.local),
              notificationDetails: _alarmDetails(),
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            );
          } catch (e) {
            debugPrint('Credit card alarm schedule error: $e');
          }
        }
      }
    }
  }

  Future<void> scheduleLoanDueReminder({
    required String loanName,
    required double installmentAmount,
    required DateTime dueDate,
    String deductionFrom = 'Pubali Bank',
  }) async {
    _scheduledNotifications.add({
      'id': 'loan_${loanName.hashCode}',
      'title': 'লোনের কিস্তি রিমাইন্ডার: $loanName',
      'body': '$deductionFrom থেকে ৳$installmentAmount কিস্তি কাটার দিন আজ। কিস্তি কেটেছে কি না কনফার্ম করুন।',
      'scheduledDate': dueDate.toIso8601String(),
      'type': 'loan',
    });
  }

  Future<void> scheduleCardDueReminder({
    required String cardName,
    required double dueAmount,
    required DateTime dueDate,
  }) async {
    _scheduledNotifications.add({
      'id': 'card_${cardName.hashCode}',
      'title': 'ক্রেডিট কার্ড বিল অ্যালার্ট: $cardName',
      'body': 'বকেয়া ৳${dueAmount.toStringAsFixed(0)}। বিলম্ব ফি এড়াতে দ্রুত বিল পরিশোধ করুন।',
      'scheduledDate': dueDate.toIso8601String(),
      'type': 'card',
    });
  }

  Future<void> scheduleMealReminder({required String monthKey}) async {
    _scheduledNotifications.add({
      'id': 'meal_$monthKey',
      'title': 'Office Meal Settlement Reminder',
      'body': 'Please review and settle office meals for $monthKey.',
      'scheduledDate': DateTime.now().add(const Duration(days: 25)).toIso8601String(),
      'type': 'meal',
    });
  }

  Future<void> scheduleReimbursementReminder({
    required String expenseId,
    required double amount,
  }) async {
    _scheduledNotifications.add({
      'id': 'reimb_$expenseId',
      'title': 'Office Reimbursement Follow-up',
      'body': 'You have ৳$amount pending reimbursement.',
      'scheduledDate': DateTime.now().add(const Duration(days: 7)).toIso8601String(),
      'type': 'reimbursement',
    });
  }
}
