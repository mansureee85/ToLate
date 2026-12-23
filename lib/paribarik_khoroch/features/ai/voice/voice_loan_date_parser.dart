import 'voice_loan_parser.dart';

class VoiceLoanPartialParsed {
  final DateTime? loanDate;
  final double loanAmount;
  final double partialAmount;
  final DateTime? partialDate;

  const VoiceLoanPartialParsed({
    this.loanDate,
    this.loanAmount = 0,
    this.partialAmount = 0,
    this.partialDate,
  });
}

class VoiceLoanDateParser {
  static const Map<String, int> _months = {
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

  static final _monthKeys = _months.keys.join('|');

  static String _norm(String s) {
    const bn = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    var out = s.toLowerCase();
    for (int i = 0; i < bn.length; i++) {
      out = out.replaceAll(bn[i], '$i');
    }
    return out;
  }

  static const _ord = '(?:\\s*(?:ই|এ|য়ে|য়ে|শে|লা|রা|ঠা|st|nd|rd|th))?';

  static String stripDateTokens(String rawText) {
    final norm = _norm(rawText);
    final monthWord = '(?:$_monthKeys)(?=\\s|\$|,|।|মাস|তারিখ)';
    return norm
        .replaceAll(RegExp('(?<!\\d)\\d{1,2}$_ord\\s*(?:তারিখে|তারিখ|tarikh|$monthWord)'), ' ')
        .replaceAll(RegExp('$monthWord\\s*(?:মাসের|মাসে)\\s*\\d{1,2}$_ord\\s*(?:তারিখে|তারিখ|tarikh)?'), ' ')
        .replaceAll(RegExp('$monthWord\\s*\\d{1,2}$_ord\\s*(?:তারিখে|তারিখ|tarikh)'), ' ');
  }

  static const Map<String, int> _bnNums = {
    'এক': 1, 'দুই': 2, 'তিন': 3, 'চার': 4, 'পাঁচ': 5,
    'ছয়': 6, 'ছয়': 6, 'সাত': 7, 'আট': 8, 'নয়': 9, 'নয়': 9, 'দশ': 10,
  };

  static DateTime? extractDateInClause(String clause, {DateTime? now}) {
    final base = now ?? DateTime.now();
    final norm = _norm(clause);
    if (norm.contains('গতকাল') || norm.contains('yesterday')) return base.subtract(const Duration(days: 1));
    if (norm.contains('পরশু')) return base.subtract(const Duration(days: 2));
    if (norm.contains('আজ') || norm.contains('today')) return base;

    final numPat = '(\\d+|${_bnNums.keys.join('|')})';
    final yrMatch = RegExp('$numPat\\s*(?:বছর|বৎসর|years?)\\s*(?:আগে|আগের|পূর্বে|ago)').firstMatch(norm);
    if (yrMatch != null) {
      final n = int.tryParse(yrMatch.group(1)!) ?? _bnNums[yrMatch.group(1)!] ?? 0;
      if (n > 0) return DateTime(base.year - n, base.month, base.day);
    }
    if (norm.contains('গত বছর') || norm.contains('last year')) {
      return DateTime(base.year - 1, base.month, base.day);
    }
    final moMatch = RegExp('$numPat\\s*(?:মাস|months?)\\s*(?:আগে|আগের|পূর্বে|ago)').firstMatch(norm);
    if (moMatch != null) {
      final n = int.tryParse(moMatch.group(1)!) ?? _bnNums[moMatch.group(1)!] ?? 0;
      if (n > 0) return DateTime(base.year, base.month - n, base.day);
    }
    if (norm.contains('গত মাস') || norm.contains('last month')) {
      return DateTime(base.year, base.month - 1, base.day);
    }

    int month = base.month;
    for (final e in _months.entries) {
      if (RegExp('${e.key}(?=\\s|\$|,|।|মাস|তারিখ)').hasMatch(norm)) {
        month = e.value;
        break;
      }
    }
    final monthWord = '(?:$_monthKeys)(?=\\s|\$|,|।|মাস|তারিখ)';
    final m1 = RegExp('(?<!\\d)(\\d{1,2})$_ord\\s*(?:তারিখে|তারিখ|tarikh|$monthWord)').firstMatch(norm);
    final m2 = RegExp('$monthWord\\s*(?:মাসের|মাসে)?\\s*(\\d{1,2})$_ord\\s*(?:তারিখে|তারিখ|tarikh)?').firstMatch(norm);
    final day = int.tryParse((m1 ?? m2)?.group(1) ?? '');
    if (day != null && day >= 1 && day <= 31) {
      final maxDay = DateTime(base.year, month + 1, 0).day;
      return DateTime(base.year, month, day > maxDay ? maxDay : day);
    }
    return null;
  }

  static VoiceLoanPartialParsed parseLoanAndPartial(String rawText, {DateTime? now}) {
    final splitRegex = RegExp(
      r'(?:(?<![০-৯0-9]),(?![০-৯0-9])|।|\bএর মধ্যে\b|\bতার মধ্যে\b|\bকিন্তু\b|\bতবে\b|\bপরে\b|\bআর\b|\bএবং\b)',
    );
    final parts = rawText.split(splitRegex).map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
    if (parts.length < 2) {
      return VoiceLoanPartialParsed(
        loanDate: extractDateInClause(rawText, now: now),
        loanAmount: VoiceLoanParser.extractAmountWithUnits(rawText),
      );
    }
    final first = parts.first;
    final rest = parts.sublist(1).join(' ');
    const partialHints = [
      'ফেরত', 'শোধ', 'পরিশোধ', 'পেমেন্ট', 'দিয়েছি', 'দিয়েছি', 'দিয়েছে', 'দিয়েছে',
      'দিলাম', 'পেয়েছি', 'পেয়েছি', 'পাইছি', 'paid', 'repaid', 'returned', 'received',
    ];
    final restLower = rest.toLowerCase();
    final hasPartial = partialHints.any(restLower.contains);
    final firstAmt = VoiceLoanParser.extractAmountWithUnits(first);
    final loanAmt = firstAmt > 0 ? firstAmt : VoiceLoanParser.extractAmountWithUnits(rawText);
    final partialAmt = hasPartial ? VoiceLoanParser.extractAmountWithUnits(rest) : 0.0;
    return VoiceLoanPartialParsed(
      loanDate: extractDateInClause(first, now: now) ?? extractDateInClause(rawText, now: now),
      loanAmount: loanAmt,
      partialAmount: (partialAmt > 0 && (loanAmt == 0 || partialAmt < loanAmt)) ? partialAmt : 0.0,
      partialDate: hasPartial ? extractDateInClause(rest, now: now) : null,
    );
  }
}
