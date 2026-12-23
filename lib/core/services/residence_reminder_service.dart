import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Schedules 3 daily local notifications (10 AM, 3 PM, 8 PM) reminding users
/// who haven't added their current residence address yet.
/// Automatically cancels once the user saves their residence or disables the toggle in Settings.
class ResidenceReminderService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static const List<int> _slotIds = [9101, 9102, 9103];
  static const List<int> _slotHours = [10, 15, 20]; // 10:00 AM, 3:00 PM, 8:00 PM

  static Future<void> _ensureInitialized() async {
    if (_initialized) return;
    try {
      tz.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Dhaka'));
      } catch (_) {}

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidInit);
      await _plugin.initialize(settings: initSettings);

      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();

      _initialized = true;
    } catch (_) {}
  }

  static Future<void> cancelAll() async {
    await _ensureInitialized();
    for (final id in _slotIds) {
      try {
        await _plugin.cancel(id: id);
      } catch (_) {}
    }
  }

  static Future<void> syncResidenceReminders({
    required bool isLoggedIn,
    required bool hasResidence,
    required bool isEnabled,
  }) async {
    await _ensureInitialized();

    if (!isLoggedIn || hasResidence || !isEnabled) {
      await cancelAll();
      return;
    }

    const androidDetails = AndroidNotificationDetails(
      'tolate_residence_reminder_channel',
      'বর্তমান বাসার ঠিকানা রিমাইন্ডার',
      channelDescription:
          'বর্তমান বাসার ঠিকানা যোগ না করা পর্যন্ত প্রতিদিন রিমাইন্ডার নোটিফিকেশন',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
    );
    const details = NotificationDetails(android: androidDetails);

    final now = tz.TZDateTime.now(tz.local);
    for (int i = 0; i < _slotIds.length; i++) {
      final hour = _slotHours[i];
      var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, 0);
      if (!scheduled.isAfter(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }

      try {
        await _plugin.zonedSchedule(
          id: _slotIds[i],
          title: 'আপনার বর্তমান বাসার ঠিকানা যোগ করুন',
          body: 'প্রোফাইলে বর্তমান বাসার ঠিকানা দিলে মালিকের সাথে অটো-ম্যাচ হয়ে ভেরিফায়েড ভাড়াটিয়া ব্যাজ পাবেন।',
          scheduledDate: scheduled,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (_) {}
    }
  }
}
