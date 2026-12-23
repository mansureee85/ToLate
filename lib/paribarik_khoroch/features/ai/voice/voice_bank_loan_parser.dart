class VoiceBankLoanParsed {
  final DateTime? firstInstallmentDate;
  final double principalAmount;
  final double monthlyInstallment;
  final int totalInstallments;
  final int paidInstallments;
  final bool isCreditCardEmi;

  const VoiceBankLoanParsed({
    this.firstInstallmentDate,
    this.principalAmount = 0,
    this.monthlyInstallment = 0,
    this.totalInstallments = 0,
    this.paidInstallments = 0,
    this.isCreditCardEmi = false,
  });

  bool get hasEmiData => monthlyInstallment > 0 || totalInstallments > 0 || paidInstallments > 0;
}

class VoiceBankLoanParser {
  static const _months = {
    'জানুয়ারি': 1, 'জানুয়ারি': 1, 'january': 1, 'jan': 1,
    'ফেব্রুয়ারি': 2, 'ফেব্রুয়ারি': 2, 'february': 2, 'feb': 2,
    'মার্চ': 3, 'march': 3, 'mar': 3,
    'এপ্রিল': 4, 'april': 4, 'apr': 4,
    'মে': 5, 'may': 5,
    'জুন': 6, 'june': 6, 'jun': 6,
    'জুলাই': 7, 'july': 7, 'jul': 7,
    'আগস্ট': 8, 'august': 8, 'aug': 8,
    'সেপ্টেম্বর': 9, 'september': 9, 'sep': 9,
    'অক্টোবর': 10, 'october': 10, 'oct': 10,
    'নভেম্বর': 11, 'november': 11, 'nov': 11,
    'ডিসেম্বর': 12, 'december': 12, 'dec': 12,
  };

  static String _norm(String s) {
    const bn = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    var out = s.toLowerCase();
    for (int i = 0; i < bn.length; i++) {
      out = out.replaceAll(bn[i], '$i');
    }
    return out.replaceAll(RegExp(r'(?<=\d),(?=\d)'), '');
  }

  static DateTime? extractDateWithYear(String rawText, {DateTime? now}) {
    final norm = _norm(rawText);
    final mKeys = _months.keys.join('|');
    // 1. Year-first: "2023 সালের 8 মার্চ" or "2023 সালের মার্চ মাসের 8 তারিখ" or "2023 সালের মার্চ"
    final ym = RegExp('(\\d{4})\\s*(?:সালের|সালে)?\\s*(?:(\\d{1,2})(?:ই|শে|ঠা|লা|রা)?\\s*)?($mKeys)(?:\\s*(?:মাসের|মাসে)?\\s*(\\d{1,2})\\s*(?:তারিখে|তারিখ)?)?').firstMatch(norm);
    if (ym != null) {
      final year = int.tryParse(ym.group(1)!) ?? (now ?? DateTime.now()).year;
      final month = _months[ym.group(3)!] ?? 1;
      final day = int.tryParse(ym.group(2) ?? ym.group(4) ?? '') ?? 1;
      final maxDay = DateTime(year, month + 1, 0).day;
      return DateTime(year, month, day.clamp(1, maxDay));
    }
    // 2. Day-first: "8ই মার্চ 2023" or "8 march 2023"
    final dm = RegExp('(?<!\\d)(\\d{1,2})(?:ই|শে|ঠা|লা|রা|st|nd|rd|th)?\\s*($mKeys)(?:\\s*(\\d{4}))?').firstMatch(norm);
    if (dm != null) {
      final day = int.tryParse(dm.group(1)!) ?? 1;
      final month = _months[dm.group(2)!] ?? 1;
      final year = int.tryParse(dm.group(3) ?? '') ?? (now ?? DateTime.now()).year;
      final maxDay = DateTime(year, month + 1, 0).day;
      return DateTime(year, month, day.clamp(1, maxDay));
    }
    return null;
  }

  static VoiceBankLoanParsed parse(String rawText, {DateTime? now}) {
    final norm = _norm(rawText);
    final isCard = norm.contains('ক্রেডিট') || norm.contains('কার্ড') || norm.contains('credit') || norm.contains('card');
    final isEmi = norm.contains('emi') || norm.contains('ইএমআই') || norm.contains('ইনস্টলমেন্ট') || norm.contains('কিস্তি') || norm.contains('installment');

    double principal = 0;
    final lakhM = RegExp(r'(\d+(?:\.\d+)?)\s*(?:লাখ|লক্ষ|lakh|lac)').firstMatch(norm);
    if (lakhM != null) principal = (double.tryParse(lakhM.group(1)!) ?? 0) * 100000;

    double emi = 0;
    final emiPatterns = [
      RegExp(r'(?:প্রতি\s*মাসে|প্রতিমাসে|মাসিক\s*কিস্তি|কিস্তি\s*হলো|কিস্তি\s*হল|ইনস্টলমেন্ট\s*রেট|ইনস্টলমেন্ট|emi|installment)\s*(?:হলো|হল|রেট|আছে|করে|দিতে\s*হয়|দিতে\s*হয়|কাটে)?\s*(\d+(?:\.\d+)?)'),
      RegExp(r'(\d+(?:\.\d+)?)\s*(?:টাকা|tk|taka)?\s*(?:পার\s*মান্থ|প্রতি\s*মাসে|মাসিক|করে|ইনস্টলমেন্ট|emi|per\s*month)'),
    ];
    for (final rx in emiPatterns) {
      final v = double.tryParse(rx.firstMatch(norm)?.group(1) ?? '') ?? 0;
      if (v >= 500 && v != principal) {
        emi = v;
        break;
      }
    }

    int total = 0;
    final totM = RegExp(r'(?:মোট|টোটাল|সর্বমোট|total)\s*(\d{1,3})\s*(?:টি|টা|কিস্তি|ইনস্টলমেন্ট|মাস|installment)').firstMatch(norm) ??
        RegExp(r'(\d{1,3})\s*(?:টি|টা)?\s*(?:মাস\s*(?:মেয়াদি|মেয়াদি|মেয়াদ|মেয়াদ)|কিস্তি(?:র)?|ইনস্টলমেন্ট)').firstMatch(norm);
    if (totM != null) total = int.tryParse(totM.group(1)!) ?? 0;
    if (total == 0) {
      final yrM = RegExp(r'(\d{1,2})\s*(?:বছর|বছরের|year|years)').firstMatch(norm);
      if (yrM != null) total = (int.tryParse(yrM.group(1)!) ?? 0) * 12;
    }

    int paid = 0;
    final paidM = RegExp(r'(\d{1,3})\s*(?:টি|টা)?\s*(?:কিস্তি|ইনস্টলমেন্ট)?\s*(?:পেমেন্ট|পরিশোধ|দেওয়া|দেওয়া|দিয়েছি|দিয়েছি|দিয়ে|দিয়ে|শেষ|paid)').firstMatch(norm) ??
        RegExp(r'(?:পরিশোধ|পেমেন্ট|দেওয়া\s*হয়েছে|দেওয়া\s*হয়েছে)\s*(?:করেছি|হয়েছে|হয়েছে|আছে)?\s*(\d{1,3})').firstMatch(norm);
    if (paidM != null) paid = int.tryParse(paidM.group(1)!) ?? 0;

    int remaining = 0;
    final remM = RegExp(r'(?:রিমেইনিং\s*ইনস্টলমেন্ট|বাকি\s*কিস্তি|বাকি\s*ইনস্টলমেন্ট|বাকি\s*আছে|বাকি\s*রয়েছে|বাকি\s*রয়েছে|remaining\s*installments?)\s*(?:আছে|হলো|হল|আর)?\s*(\d{1,3})').firstMatch(norm) ??
        RegExp(r'(\d{1,3})\s*(?:টি|টা)?\s*(?:কিস্তি|ইনস্টলমেন্ট)?\s*(?:বাকি|রিমেইনিং|remaining)').firstMatch(norm);
    if (remM != null) remaining = int.tryParse(remM.group(1)!) ?? 0;

    if (total == 0 && paid > 0 && remaining > 0) total = paid + remaining;
    if (paid == 0 && total > 0 && remaining > 0) paid = (total - remaining).clamp(0, total);

    return VoiceBankLoanParsed(
      firstInstallmentDate: extractDateWithYear(rawText, now: now),
      principalAmount: principal,
      monthlyInstallment: emi,
      totalInstallments: total,
      paidInstallments: paid,
      isCreditCardEmi: isCard && isEmi,
    );
  }
}
