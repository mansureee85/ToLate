import '../models/location_zone_model.dart';

class ParsedVoiceReminder {
  final String title;
  final ZoneType zoneType;
  final TaskPriority priority;
  final TaskRepeatType repeatType;
  final int? repeatDayOfMonth;
  final String? scheduledDateIso;
  final String? scheduledTime;

  const ParsedVoiceReminder({
    required this.title,
    required this.zoneType,
    required this.priority,
    required this.repeatType,
    this.repeatDayOfMonth,
    this.scheduledDateIso,
    this.scheduledTime,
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
      'অ্যালার্ম দাও', 'এলার্ম দাও', 'চেকলিস্টে', 'কাজ যোগ', 'মসজিদ সাইলেন্ট',
      'মসজিদে গেলে', 'করতে হবে', 'চেক করতে হবে', 'দিতে হবে',
    ];
    // Do not hijack expense/loan sentences containing টাকার / টাকা / কিনেছি / দিয়েছি
    if (RegExp(r'\d+\s*টাকা|টাকার|কিনেছি|কিনলাম|খরচ করেছি|দিয়েছি|দিয়েছি|দিলাম|ভাড়া|ভাড়া').hasMatch(_bnToEn(l))) {
      if (!l.contains('রিমাইন্ডার') && !l.contains('মনে করি') && !l.contains('অ্যালার্ম')) {
        return false;
      }
    }
    return triggerWords.any(l.contains);
  }

  static ParsedVoiceReminder parse(String rawText) {
    final clean = rawText.trim();
    final en = _bnToEn(clean.toLowerCase());
    final now = DateTime.now();

    final isHome = en.contains('বাসা') || en.contains('বাড়ি') || en.contains('বাড়ি') || en.contains('home');
    final zoneType = isHome ? ZoneType.home : ZoneType.office;

    TaskPriority priority = TaskPriority.normal;
    if (en.contains('জরুরি') || en.contains('urgent') || en.contains('অবশ্যই')) {
      priority = TaskPriority.urgent;
    } else if (en.contains('গুরুত্বপূর্ণ') || en.contains('important')) {
      priority = TaskPriority.important;
    }

    TaskRepeatType repeatType = TaskRepeatType.once;
    int? dayOfMonth;
    if (en.contains('প্রতি মাসে') || en.contains('প্রতিমাসে') || en.contains('monthly')) {
      repeatType = TaskRepeatType.monthly;
      final m = RegExp(r'(\d{1,2})\s*(?:তারিখ|তারিখে|ই|শে|লা|রা|ঠা)?').firstMatch(en);
      dayOfMonth = m != null ? (int.tryParse(m.group(1)!)?.clamp(1, 31) ?? now.day) : now.day;
    } else if (en.contains('প্রতি সপ্তাহ') || en.contains('weekly')) {
      repeatType = TaskRepeatType.weekly;
    } else if (en.contains('প্রতিদিন') || en.contains('রোজ') || en.contains('daily')) {
      repeatType = TaskRepeatType.daily;
    }

    String? dateIso;
    if (repeatType == TaskRepeatType.once) {
      if (en.contains('আগামীকাল') || en.contains('কালকে') || en.contains('tomorrow')) {
        final d = now.add(const Duration(days: 1));
        dateIso = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      } else if (en.contains('পরশু')) {
        final d = now.add(const Duration(days: 2));
        dateIso = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      } else if (en.contains('আজকে') || en.contains('আজ')) {
        dateIso = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      }
    }

    String? timeStr;
    final tm = RegExp(r'(সকাল|দুপুর|বিকাল|বিকেল|সন্ধ্যা|রাত)?\s*(\d{1,2})(?::(\d{2}))?\s*(?:টা|টায়|টায়|am|pm)?').firstMatch(en);
    if (tm != null && (tm.group(1) != null || en.contains('টা') || en.contains('am') || en.contains('pm'))) {
      var h = int.tryParse(tm.group(2)!) ?? 9;
      final min = int.tryParse(tm.group(3) ?? '0') ?? 0;
      final period = tm.group(1) ?? '';
      if ((period == 'দুপুর' || period == 'বিকাল' || period == 'বিকেল' || period == 'সন্ধ্যা' || period == 'রাত' || en.contains('pm')) && h < 12) {
        h += 12;
      } else if (period == 'সকাল' && h == 12) {
        h = 0;
      }
      if (h >= 0 && h <= 23 && min >= 0 && min <= 59) {
        timeStr = '${h.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')}';
      }
    }

    var title = clean
        .replaceAll(RegExp(r'[।\.!?]+$'), '')
        .replaceAll(RegExp(r'(রিমাইন্ডার\s*(দাও|সেট কর|সেট করো|যোগ কর|যোগ করো|রাখো)?|মনে\s*করি[য়েয়ে]\s*(দিও|দাও|দেন)?|অ্যালার্ম\s*দাও|এলার্ম\s*দাও|reminder)', caseSensitive: false), '')
        .replaceAll(RegExp(r'^(আগামীকাল|কালকে|পরশু|আজকে|প্রতিদিন|জরুরি|গুরুত্বপূর্ণ)\s*', caseSensitive: false), '')
        .replaceAll(RegExp(r'^(অফিসে\s*গি[য়েয়ে]|অফিসের\s*জন্য|অফিসে|বাসায়\s*গি[য়েয়ে]|বাসায়\s*গি[য়েয়ে]|বাসার\s*জন্য|বাসায়|বাসায়)\s*', caseSensitive: false), '')
        .trim();
    if (title.isEmpty) title = clean;

    return ParsedVoiceReminder(
      title: title,
      zoneType: zoneType,
      priority: priority,
      repeatType: repeatType,
      repeatDayOfMonth: dayOfMonth,
      scheduledDateIso: dateIso,
      scheduledTime: timeStr,
    );
  }
}
