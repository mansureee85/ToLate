import '../models/transaction_model.dart';

class ItemNameNormalizer {
  static const electricityItem = 'বিদ্যুৎ বিল';
  static const admissionSessionItem = 'ভর্তি / সেশন ফি';
  static const groomingItem = 'চুল-দাড়ি কাটা (সেলুন)';
  static const mobileRechargeItem = 'মোবাইল রিচার্জ';
  static const homeRentItem = 'বাসা ভাড়া';
  static const gasItem = 'গ্যাস বিল / সিলিন্ডার';
  static const bikeFuelItem = 'বাইক তেল / Fuel';

  static String _norm(String s) => s
      .toLowerCase()
      .replaceAll('য়', 'য়')
      .replaceAll('ড়', 'ড়')
      .replaceAll('ঢ়', 'ঢ়')
      .trim();

  static bool isElectricityText(String text) {
    final l = _norm(text);
    return l.contains('বিদ্যুৎ') ||
        l.contains('বিদ্যুত') ||
        l.contains('কারেন্ট বিল') ||
        l.contains('প্রিপেইড মিটার') ||
        l.contains('মিটার রিচার্জ') ||
        l.contains('electricity') ||
        l.contains('nesco') ||
        l.contains('desco') ||
        l.contains('dpdc') ||
        l.contains('palli bidyut') ||
        l.contains('পল্লী বিদ্যুৎ');
  }

  static bool isElectricity(TransactionModel t) =>
      isElectricityText('${t.item ?? ''} ${t.category ?? ''} ${t.note ?? ''}');

  static bool isGroomingText(String text) {
    final l = _norm(text);
    return l.contains('চুল') ||
        l.contains('দাড়ি') ||
        l.contains('সেলুন') ||
        l.contains('শেভ') ||
        l.contains('haircut') ||
        l.contains('hair cut') ||
        l.contains('shave') ||
        l.contains('barber') ||
        l.contains('salon');
  }

  static bool isGrooming(TransactionModel t) =>
      isGroomingText('${t.item ?? ''} ${t.category ?? ''} ${t.note ?? ''}');

  static bool isAdmissionOrSession(String text) {
    final l = _norm(text);
    return l.contains('ভর্তি') ||
        l.contains('সেশন চার্জ') ||
        l.contains('সেশন ফি') ||
        l.contains('admission') ||
        l.contains('session charge') ||
        l.contains('session fee');
  }

  /// Unifies closely related item names so item-wise analytics & comparisons stay clean.
  static String normalize(String? rawItem, {String? category}) {
    final raw = (rawItem ?? '').trim();
    final combined = '$raw ${category ?? ''}';
    if (isElectricityText(combined)) return electricityItem;
    if (isAdmissionOrSession(raw)) return admissionSessionItem;
    if (isGroomingText(raw)) return groomingItem;

    final l = _norm(raw);
    if (l.contains('মোবাইল রিচার্জ') || l.contains('ফ্লেক্সি') || l.contains('mobile recharge') || l.contains('flexiload')) {
      return mobileRechargeItem;
    }
    if (l.contains('বাসা ভাড়া') || l.contains('বাড়ি ভাড়া') || l.contains('home rent')) {
      return homeRentItem;
    }
    if (l.contains('গ্যাস সিলিন্ডার') || l.contains('গ্যাস বিল') || l.contains('gas cylinder')) {
      return gasItem;
    }
    if (l.contains('অকটেন') || l.contains('পেট্রোল') || l.contains('বাইক') || l.contains('মোবিল') || l.contains('octane') || l.contains('petrol') || l.contains('fuel')) {
      return bikeFuelItem;
    }
    if (raw.isNotEmpty) return raw;
    return (category ?? 'Other').trim().isNotEmpty ? category!.trim() : 'Other';
  }
}
