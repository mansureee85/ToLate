import '../../../app/constants/app_constants.dart';
import '../../../shared/enums/transport_mode.dart';
import '../../charity/domain/charity_calculator.dart';
import 'voice_loan_parser.dart';

class VoiceTransportParsed {
  final String fromLocation;
  final String toLocation;
  final TransportMode mode;
  final double fare;
  final String purpose;
  final String paidBy;

  const VoiceTransportParsed({
    required this.fromLocation,
    required this.toLocation,
    required this.mode,
    required this.fare,
    required this.purpose,
    required this.paidBy,
  });
}

class VoiceTransportParser {
  static const _transportWords = [
    'ভাড়া', 'ভাড়া', 'অটো', 'রিকশা', 'রিক্সা', 'ভ্যান', 'সিএনজি', 'বাইক', 'ট্রেন',
    'যাতায়াত', 'যাতায়াত', 'transport', 'fare', 'auto', 'rickshaw', 'van', 'bus',
    'cng', 'bike', 'train', 'uber', 'pathao', 'বাসে', 'বাস ভাড়া', 'বাস ভাড়া',
  ];

  static const _fuelWords = [
    'পেট্রোল', 'পেট্রল', 'অকটেন', 'অক্টেন', 'ডিজেল', 'পাম্প',
    'ফুয়েল', 'ফুয়েল', 'মবিল', 'ইঞ্জিন অয়েল', 'ইঞ্জিন অয়েল', 'সার্ভিসিং',
    'fuel', 'petrol', 'octane', 'diesel', 'mobil', 'servicing',
  ];

  static const _vehicleWords = [
    'মোটরসাইকেল', 'বাইক', 'গাড়ি', 'গাড়ি', 'bike', 'motorcycle', 'car', 'স্কুটি',
  ];

  static bool isBikeFuelOrMaintenance(String rawText) {
    final lower = rawText.toLowerCase();
    if (_fuelWords.any(lower.contains)) return true;
    final hasOilOrAccessory = lower.contains('তেল') ||
        lower.contains('oil') ||
        lower.contains('মেরামত') ||
        lower.contains('পার্টস') ||
        lower.contains('টায়ার') ||
        lower.contains('টায়ার') ||
        lower.contains('চেইন') ||
        lower.contains('ব্রেক') ||
        lower.contains('ব্যাটারি') ||
        lower.contains('ওয়াশ') ||
        lower.contains('ওয়াশ') ||
        lower.contains('হেলমেট') ||
        lower.contains('repair') ||
        lower.contains('parts') ||
        lower.contains('tire') ||
        lower.contains('wash');
    return hasOilOrAccessory && _vehicleWords.any(lower.contains);
  }

  static String detectFuelPurpose(String rawText) {
    final lower = rawText.toLowerCase();
    if (lower.contains('মিশ্র') || lower.contains('mixed') || lower.contains('দুইটাই')) {
      return 'Office + Personal';
    }
    if (lower.contains('অফিস') || lower.contains('office')) return 'Office';
    if (lower.contains('পরিবার') || lower.contains('family') || lower.contains('স্কুল')) {
      return 'Family';
    }
    return 'Personal';
  }

  static bool _hasRouteTravelPattern(String rawText) {
    final hasRouteVerb = RegExp(
      r'থেকে\s+.+?\s+(?:পর্যন্ত|অব্দি|গেলাম|গিয়েছি|গিয়েছি|এলাম|আসলাম|এসেছি|আসছি|ফিরলাম|ফিরেছি|যাচ্ছি|যাব|যেতে|আসতে|আসার|যাওয়ার|যাওয়ার|ফেরার)',
    ).hasMatch(rawText);
    if (!hasRouteVerb) return false;
    final route = extractRoute(rawText);
    return route.from.isNotEmpty && route.to.isNotEmpty;
  }

  static bool isTransportIntent(String rawText) {
    if (isBikeFuelOrMaintenance(rawText)) return false;
    final lower = rawText.toLowerCase();
    if (CharityCalculator.isCharityPhrase(rawText) &&
        !lower.contains('ভাড়া') &&
        !lower.contains('ভাড়া') &&
        !lower.contains('টিকিট') &&
        !lower.contains('টিকেট') &&
        !lower.contains('fare')) {
      return false;
    }
    return _transportWords.any(lower.contains) || _hasRouteTravelPattern(rawText);
  }

  static TransportMode detectMode(String rawText) {
    final lower = rawText.toLowerCase();
    if (lower.contains('অটো') || lower.contains('auto')) return TransportMode.auto;
    if (lower.contains('রিকশা') || lower.contains('রিক্সা') || lower.contains('rickshaw')) {
      return TransportMode.rickshaw;
    }
    if (lower.contains('ভ্যান') || lower.contains('van')) return TransportMode.van;
    if (lower.contains('সিএনজি') || lower.contains('cng')) return TransportMode.cng;
    if (lower.contains('বাস') || lower.contains('bus')) return TransportMode.bus;
    if (lower.contains('বাইক') || lower.contains('মোটরসাইকেল') || lower.contains('bike')) {
      return TransportMode.bike;
    }
    if (lower.contains('ট্রেন') || lower.contains('train')) return TransportMode.train;
    return TransportMode.other;
  }

  static ({String from, String to}) extractRoute(String rawText) {
    final sanitized = rawText.replaceAll(
      RegExp(
        r'(?:গত\s+)?[০-৯0-9]{1,2}\s*(?:ই|এ|য়ে|য়ে|শে|লা|রা|ঠা)?\s*(?:তারিখে|তারিখ|জানুয়ারি|জানুয়ারি|ফেব্রুয়ারি|ফেব্রুয়ারি|মার্চ|এপ্রিল|মে|জুন|জুলাই|আগস্ট|সেপ্টেম্বর|অক্টোবর|নভেম্বর|ডিসেম্বর)\s*',
      ),
      ' ',
    );
    final bnRegex = RegExp(
      r'([^\s।,.!?]+(?:\s+[^\s।,.!?]+){0,2}?)\s+থেকে\s+(.+?)(?:\s+(?:পর্যন্ত|অব্দি|গেলাম|গিয়েছি|গিয়েছি|এলাম|আসলাম|এসেছি|আসছি|ফিরলাম|ফিরেছি|যাচ্ছি|যাব|যেতে|আসতে|আসার|যাওয়ার|যাওয়ার|আসা|যাওয়া|যাওয়া|ফেরার|অটো|অটোতে|রিকশা|রিকশায়|রিক্সা|ভ্যান|ভ্যানে|বাসে|সিএনজি|বাইক|ট্রেন|টিকিট|টিকেট)|[।,.!?]|$)',
    );
    const leadingFillers = {
      'আমি', 'আজ', 'গতকাল', 'গত', 'রাতে', 'সকালে', 'বিকেলে', 'দুপুরে', 'সন্ধ্যায়', 'সন্ধ্যায়',
      'তখন', 'তারপর', 'পরে', 'এবার', 'টিকিট', 'টিকেট', 'কেটেছি', 'কাটলাম', 'কাটা', 'কিনেছি', 'কিনলাম', 'তারিখ',
    };
    const trailingFillers = {
      'পর্যন্ত', 'অব্দি', 'দিকে', 'আসার', 'যাওয়ার', 'যাওয়ার', 'আসা', 'যাওয়া', 'যাওয়া',
      'ফেরার', 'এসেছি', 'আসছি', 'ফিরলাম', 'ফিরেছি', 'টিকিট', 'টিকেট', 'জন্য',
    };
    const verbStarts = {
      'আসছিলাম', 'আসছি', 'আসলাম', 'যাচ্ছিলাম', 'যাচ্ছি', 'গেলাম', 'ফিরছিলাম', 'ফিরলাম', 'গিয়েছিলাম', 'গিয়েছিলাম', 'এসেছিলাম', 'এসেছি',
    };

    ({String from, String to})? best;
    for (final bnMatch in bnRegex.allMatches(sanitized)) {
      final fromWords = bnMatch.group(1)!.trim().split(RegExp(r'\s+')).toList();
      while (fromWords.length > 1 && leadingFillers.contains(fromWords.first)) {
        fromWords.removeAt(0);
      }
      final toRaw = bnMatch.group(2)!.trim();
      if (toRaw.contains(' থেকে ')) {
        final inner = extractRoute(toRaw);
        if (inner.from.isNotEmpty && inner.to.isNotEmpty) return inner;
      }
      final toWords = toRaw.split(RegExp(r'\s+')).toList();
      if (toWords.isNotEmpty && verbStarts.contains(toWords.first)) {
        // Skip narrative clauses like "অফিস থেকে আসছিলাম তখন ..." and try the rest of the text
        final afterIdx = bnMatch.start + bnMatch.group(1)!.length + 5;
        if (afterIdx < sanitized.length) {
          final inner = extractRoute(sanitized.substring(afterIdx));
          if (inner.from.isNotEmpty && inner.to.isNotEmpty) return inner;
        }
        continue;
      }
      while (toWords.length > 1 && trailingFillers.contains(toWords.last)) {
        toWords.removeLast();
      }
      final from = fromWords.join(' ').trim();
      final to = toWords.join(' ').trim();
      if (from.isNotEmpty && to.isNotEmpty) {
        best = (from: from, to: to);
      }
    }
    if (best != null) return best;

    final enRegex = RegExp(
      r'from\s+(.+?)\s+to\s+(.+?)(?:\s+(?:by|via|fare|cost|tk|taka)|[.,!?]|$)',
      caseSensitive: false,
    );
    final enMatch = enRegex.firstMatch(rawText);
    if (enMatch != null) {
      return (from: enMatch.group(1)!.trim(), to: enMatch.group(2)!.trim());
    }
    return (from: '', to: '');
  }

  static DateTime? extractDate(String rawText, [DateTime? reference]) {
    final now = reference ?? DateTime.now();
    final lower = rawText.toLowerCase();
    if (lower.contains('পরশু') || lower.contains('day before yesterday')) {
      return DateTime(now.year, now.month, now.day).subtract(const Duration(days: 2));
    }
    if (lower.contains('গতকাল') || lower.contains('yesterday')) {
      return DateTime(now.year, now.month, now.day).subtract(const Duration(days: 1));
    }
    const bnDigits = {'০': '0', '১': '1', '২': '2', '৩': '3', '৪': '4', '৫': '5', '৬': '6', '৭': '7', '৮': '8', '৯': '9'};
    final normalized = lower.split('').map((c) => bnDigits[c] ?? c).join();
    const months = {
      'জানুয়ারি': 1, 'জানুয়ারি': 1, 'january': 1,
      'ফেব্রুয়ারি': 2, 'ফেব্রুয়ারি': 2, 'february': 2,
      'মার্চ': 3, 'march': 3,
      'এপ্রিল': 4, 'april': 4,
      'মে': 5, 'may': 5,
      'জুন': 6, 'june': 6,
      'জুলাই': 7, 'july': 7,
      'আগস্ট': 8, 'august': 8,
      'সেপ্টেম্বর': 9, 'september': 9,
      'অক্টোবর': 10, 'october': 10,
      'নভেম্বর': 11, 'november': 11,
      'ডিসেম্বর': 12, 'december': 12,
    };
    int month = now.month;
    for (final entry in months.entries) {
      if (normalized.contains(entry.key)) {
        month = entry.value;
        break;
      }
    }
    const ord = r'(?:\s*(?:ই|এ|য়ে|য়ে|শে|লা|রা|ঠা|st|nd|rd|th))?';
    final dayMatch = RegExp('(\\d{1,2})$ord\\s*(?:তারিখ|তারিখে|tarikh)').firstMatch(normalized) ??
        RegExp('(\\d{1,2})$ord\\s*(?:${months.keys.join('|')})').firstMatch(normalized);
    if (dayMatch != null) {
      final day = int.tryParse(dayMatch.group(1)!);
      if (day != null && day >= 1 && day <= 31) {
        final maxDay = DateTime(now.year, month + 1, 0).day;
        return DateTime(now.year, month, day > maxDay ? maxDay : day);
      }
    }
    return null;
  }

  static String detectPurpose(String rawText) {
    final lower = rawText.toLowerCase();
    if (lower.contains('অফিস') || lower.contains('office')) return 'Office';
    if (lower.contains('পরিবার') || lower.contains('family') || lower.contains('সামিয়া') || lower.contains('সারিয়া')) {
      return 'Family';
    }
    return 'Personal';
  }

  static bool isGenericCreditCardPhrase(String rawText) {
    final lower = rawText.toLowerCase();
    return lower.contains('ক্রেডিট কার্ড') ||
        lower.contains('ক্রেডিট') ||
        lower.contains('credit card') ||
        lower.contains('কার্ড দিয়ে') ||
        lower.contains('কার্ড দিয়ে') ||
        lower.contains('কার্ডে');
  }

  static String? detectCreditCardAccount(String rawText) {
    final lower = rawText.toLowerCase();
    if (lower.contains('ব্র্যাক') || lower.contains('ব্রাক') || lower.contains('brac')) {
      return AppConstants.cardBrac;
    }
    if (lower.contains('মেঘনা') || lower.contains('meghna')) {
      return AppConstants.cardMeghna;
    }
    if (isGenericCreditCardPhrase(rawText)) {
      return AppConstants.cardBrac;
    }
    return null;
  }

  static VoiceTransportParsed? tryParse(String rawText) {
    if (!isTransportIntent(rawText)) return null;
    final route = extractRoute(rawText);
    final lower = rawText.toLowerCase();
    String paidBy = detectCreditCardAccount(rawText) ?? AppConstants.accountMansurPocket;
    if (paidBy == AppConstants.accountMansurPocket) {
      if (lower.contains('পূবালী') || lower.contains('পুবালি') || lower.contains('pubali')) {
        paidBy = AppConstants.accountPubaliBank;
      } else if (RegExp(
              r"(?:শারমিনের|সারমিনের|সারমীনের|শারমীনের)\s*(?:পকেট|টাকা|কাছ|একাউন্ট|অ্যাকাউন্ট)|(?:শারমিন|সারমিন)\s*(?:দিয়েছে|দিয়েছে|দিল|দিয়েছিল|দিয়েছিল|পে করেছে)|sarmin(?:'s)?\s*(?:money|pocket|account)")
          .hasMatch(lower)) {
        paidBy = AppConstants.accountSarminMoney;
      } else if (lower.contains('বিকাশ') || lower.contains('bkash')) {
        paidBy = 'bKash';
      } else if (lower.contains('নগদ') || lower.contains('nagad')) {
        paidBy = 'Nagad';
      } else if (lower.contains('রকেট') || lower.contains('rocket')) {
        paidBy = 'Rocket';
      }
    }

    final textWithoutDate = rawText.replaceAll(RegExp(r'[০-৯0-9]{1,2}\s*(?:তারিখ|তারিখে|tarikh)'), '');
    return VoiceTransportParsed(
      fromLocation: route.from,
      toLocation: route.to,
      mode: detectMode(rawText),
      fare: VoiceLoanParser.extractAmountWithUnits(textWithoutDate),
      purpose: detectPurpose(rawText),
      paidBy: paidBy,
    );
  }
}
