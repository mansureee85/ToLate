import '../models/location_zone_model.dart';

class ParsedVoiceReminder {
  final String title;
  final ZoneType zoneType;
  final TaskPriority priority;
  final int? customIntervalMinutes;
  final TaskRepeatType repeatType;
  final int? repeatDayOfMonth;
  final String? scheduledDateIso;
  final String? scheduledTime;
  final List<String> scheduledTimes;
  final String? timeWindowStart;
  final String? timeWindowEnd;
  final int quantity;

  const ParsedVoiceReminder({
    required this.title,
    required this.zoneType,
    required this.priority,
    this.customIntervalMinutes,
    required this.repeatType,
    this.repeatDayOfMonth,
    this.scheduledDateIso,
    this.scheduledTime,
    this.scheduledTimes = const [],
    this.timeWindowStart,
    this.timeWindowEnd,
    this.quantity = 1,
  });
}

class VoiceReminderParser {
  static String _bnToEn(String s) {
    const bn = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    var out = s;
    for (int i = 0; i < bn.length; i++) {
      out = out.replaceAll(bn[i], '$i');
    }
    return out;
  }

  static bool isVoiceReminderPhrase(String rawText) {
    final l = rawText.toLowerCase();
    const triggerWords = [
      'রিমাইন্ডার', 'reminder', 'মনে করিয়ে', 'মনে করিয়ে', 'মনে করে দি',
      'অ্যালার্ম দাও', 'এলার্ম দাও', 'অ্যালার্ম সেট', 'এলার্ম সেট',
      'চেকলিস্টে', 'কাজ যোগ', 'মসজিদ সাইলেন্ট', 'মসজিদে গেলে',
      'করতে হবে', 'চেক করতে হবে', 'দিতে হবে',
      'কিনতে হবে', 'আনতে হবে', 'নিতে হবে', 'যেতে হবে', 'পাঠাতে হবে', 'বানাতে হবে',
    ];
    if (RegExp(r'\d+\s*টাকা|টাকার|কিনেছি|কিনলাম|খরচ করেছি|দিয়েছি|দিয়েছি|দিলাম|ভাড়া|ভাড়া').hasMatch(_bnToEn(l))) {
      if (!l.contains('রিমাইন্ডার') && !l.contains('মনে করি') && !l.contains('অ্যালার্ম') && !l.contains('এলার্ম')) {
        return false;
      }
    }
    return triggerWords.any(l.contains);
  }

  static String _to24h(int h, int m, String period) {
    var hour = h;
    if ((period == 'দুপুর' || period == 'বিকাল' || period == 'বিকেল' || period == 'সন্ধ্যা' || period == 'রাত' || period == 'pm') && hour < 12) {
      hour += 12;
    } else if ((period == 'সকাল' || period == 'ভোর' || period == 'am') && hour == 12) {
      hour = 0;
    }
    hour = hour.clamp(0, 23);
    final min = m.clamp(0, 59);
    return '${hour.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')}';
  }

  static ParsedVoiceReminder parse(String rawText) {
    final clean = rawText.trim();
    final en = _bnToEn(clean.toLowerCase());
    final now = DateTime.now();

    final isOffice = en.contains('অফিস') || en.contains('office');
    final isHome = en.contains('বাসা') || en.contains('বাড়ি') || en.contains('বাড়ি') || en.contains('home');
    final isQuickExplicit = en.contains('কুইক') ||
        en.contains('quick') ||
        en.contains('বাজারে') ||
        en.contains('বাইরে') ||
        en.contains('কিনতে হবে') ||
        en.contains('আনতে হবে');
    final ZoneType zoneType;
    if (isQuickExplicit && !isOffice && !isHome) {
      zoneType = ZoneType.quick;
    } else if (isOffice) {
      zoneType = ZoneType.office;
    } else if (isHome) {
      zoneType = ZoneType.home;
    } else {
      zoneType = ZoneType.quick;
    }

    TaskPriority priority = TaskPriority.normal;
    if (en.contains('জরুরি') || en.contains('urgent') || en.contains('অবশ্যই')) {
      priority = TaskPriority.urgent;
    } else if (en.contains('গুরুত্বপূর্ণ') || en.contains('important')) {
      priority = TaskPriority.important;
    }

    // Custom interval detection (e.g. "২ ঘণ্টা পর পর", "৩০ মিনিট পর পর", "৩ ঘন্টা পরপর")
    int? customIntervalMinutes;
    final hrMatch = RegExp(r'(\d{1,2})\s*(?:ঘণ্টা|ঘন্টা|hour|hr)\s*(?:পর\s*পর|পরপর|অন্তর|every)?').firstMatch(en);
    if (hrMatch != null && (en.contains('পর পর') || en.contains('পরপর') || en.contains('অন্তর'))) {
      final hrs = int.tryParse(hrMatch.group(1)!) ?? 0;
      if (hrs >= 1 && hrs <= 24) customIntervalMinutes = hrs * 60;
    }
    if (customIntervalMinutes == null) {
      final minMatch = RegExp(r'(\d{1,3})\s*(?:মিনিট|মি\.|min)\s*(?:পর\s*পর|পরপর|অন্তর)').firstMatch(en);
      if (minMatch != null) {
        final mins = int.tryParse(minMatch.group(1)!) ?? 0;
        if (mins >= 5 && mins <= 720) customIntervalMinutes = mins;
      }
    }

    TaskRepeatType repeatType = TaskRepeatType.once;
    int? dayOfMonth;
    if (en.contains('প্রতি বছর') || en.contains('বাৎসরিক') || en.contains('বছরে একবার') || en.contains('yearly')) {
      repeatType = TaskRepeatType.yearly;
    } else if (en.contains('প্রতি মাসে') || en.contains('প্রতিমাসে') || en.contains('মাসিক') || en.contains('monthly')) {
      repeatType = TaskRepeatType.monthly;
      final m = RegExp(r'(\d{1,2})\s*(?:তারিখ|তারিখে|ই|শে|লা|রা|ঠা)?').firstMatch(en);
      dayOfMonth = m != null ? (int.tryParse(m.group(1)!)?.clamp(1, 31) ?? now.day) : now.day;
    } else if (en.contains('প্রতি সপ্তাহ') || en.contains('সাপ্তাহিক') || en.contains('weekly')) {
      repeatType = TaskRepeatType.weekly;
    } else if (en.contains('প্রতিদিন') || en.contains('রোজ') || en.contains('daily')) {
      repeatType = TaskRepeatType.daily;
    }

    String? dateIso;
    if (en.contains('আগামীকাল') || en.contains('কালকে') || en.contains('tomorrow')) {
      final d = now.add(const Duration(days: 1));
      dateIso = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    } else if (en.contains('পরশু')) {
      final d = now.add(const Duration(days: 2));
      dateIso = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    } else if (en.contains('আজকে') || en.contains('আজ')) {
      dateIso = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    }

    // Time Window / Phase detection (e.g. "রাত ৯টা থেকে ১১টা", "সকাল ৬টা থেকে দুপুর ১২টা")
    String? windowStart;
    String? windowEnd;
    final windowMatch = RegExp(
      r'(সকাল|ভোর|দুপুর|বিকাল|বিকেল|সন্ধ্যা|রাত)?\s*(\d{1,2})(?::(\d{2}))?\s*(?:টা|টায়|টায়|am|pm)?\s*(?:থেকে|হতে|-|to)\s*(সকাল|ভোর|দুপুর|বিকাল|বিকেল|সন্ধ্যা|রাত)?\s*(\d{1,2})(?::(\d{2}))?\s*(?:টা|টায়|টায়|পর্যন্ত|am|pm)?',
    ).firstMatch(en);
    if (windowMatch != null && (en.contains('থেকে') || en.contains('হতে') || en.contains('পর্যন্ত'))) {
      final p1 = windowMatch.group(1) ?? '';
      final h1 = int.tryParse(windowMatch.group(2)!) ?? 9;
      final m1 = int.tryParse(windowMatch.group(3) ?? '0') ?? 0;
      final p2 = windowMatch.group(4) ?? p1;
      final h2 = int.tryParse(windowMatch.group(5)!) ?? 12;
      final m2 = int.tryParse(windowMatch.group(6) ?? '0') ?? 0;
      windowStart = _to24h(h1, m1, p1);
      windowEnd = _to24h(h2, m2, p2);
    }

    // Specific clock time(s) if no time window
    final times = <String>[];
    if (windowStart == null) {
      final matches = RegExp(r'(সকাল|ভোর|দুপুর|বিকাল|বিকেল|সন্ধ্যা|রাত)?\s*(\d{1,2})(?::(\d{2}))?\s*(টা|টায়|টায়|am|pm)').allMatches(en);
      for (final tm in matches) {
        final period = tm.group(1) ?? (tm.group(4) == 'pm' ? 'pm' : (tm.group(4) == 'am' ? 'am' : ''));
        final h = int.tryParse(tm.group(2)!) ?? 9;
        final m = int.tryParse(tm.group(3) ?? '0') ?? 0;
        final formatted = _to24h(h, m, period);
        if (!times.contains(formatted)) times.add(formatted);
      }
    }

    // Quantity detection (e.g. "৫টি ফাইল", "৪টা ব্যাটারি")
    int qty = 1;
    final qtyMatch = RegExp(r'(\d{1,2})\s*(?:টি|টা|পিস|টা কাজ)').firstMatch(en);
    if (qtyMatch != null) {
      qty = (int.tryParse(qtyMatch.group(1)!) ?? 1).clamp(1, 99);
    }

    var title = clean
        .replaceAll(RegExp(r'[।\.!?]+$'), '')
        .replaceAll(RegExp(r'(রিমাইন্ডার\s*(দাও|সেট কর|সেট করো|যোগ কর|যোগ করো|রাখো)?|মনে\s*করি[য়েয়ে]\s*(দিও|দাও|দেন)?|অ্যালার্ম\s*(দাও|সেট কর)?|এলার্ম\s*(দাও|সেট কর)?|reminder)', caseSensitive: false), '')
        .replaceAll(RegExp(r'^(আগামীকাল|কালকে|পরশু|আজকে|প্রতিদিন|জরুরি|গুরুত্বপূর্ণ)\s*', caseSensitive: false), '')
        .replaceAll(RegExp(r'^(অফিসে\s*গি[য়েয়ে]|অফিসের\s*জন্য|অফিসে|বাসায়\s*গি[য়েয়ে]|বাসায়\s*গি[য়েয়ে]|বাসার\s*জন্য|বাসায়|বাসায়)\s*', caseSensitive: false), '')
        .trim();
    if (title.isEmpty) title = clean;

    return ParsedVoiceReminder(
      title: title,
      zoneType: zoneType,
      priority: priority,
      customIntervalMinutes: customIntervalMinutes,
      repeatType: repeatType,
      repeatDayOfMonth: dayOfMonth,
      scheduledDateIso: dateIso,
      scheduledTime: times.isNotEmpty ? times.first : null,
      scheduledTimes: times,
      timeWindowStart: windowStart,
      timeWindowEnd: windowEnd,
      quantity: qty,
    );
  }
}
