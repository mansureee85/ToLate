import '../../../data/repositories/family_finance_repository.dart';

/// All voice intent types ported faithfully from Paribarik Khoroch.
enum FamilyVoiceIntent {
  expense,
  income,
  transport,
  transfer,
  loan,
  cardBenefit,
}

enum FamilyTransportMode {
  train,
  bus,
  auto,
  rickshaw,
  van,
  cng,
  bike,
  air,
  other;

  String get labelBn {
    switch (this) {
      case FamilyTransportMode.train:
        return 'ট্রেন (Train)';
      case FamilyTransportMode.bus:
        return 'বাস (Bus)';
      case FamilyTransportMode.auto:
        return 'অটো (Auto)';
      case FamilyTransportMode.rickshaw:
        return 'রিকশা (Rickshaw)';
      case FamilyTransportMode.van:
        return 'ভ্যান (Van)';
      case FamilyTransportMode.cng:
        return 'সিএনজি (CNG)';
      case FamilyTransportMode.bike:
        return 'বাইক (Bike)';
      case FamilyTransportMode.air:
        return 'বিমান (Air)';
      case FamilyTransportMode.other:
        return 'অন্যান্য';
    }
  }
}

/// Complete structured result from Bengali/English voice input.
class FamilyVoiceParsedResult {
  final FamilyVoiceIntent intent;
  final bool isIncome;
  final double amount;
  final String category;
  final String forWhom;
  final String paidBy;
  final bool isCreditCardPayment;
  final String item;
  final double? quantity;
  final String unit;
  final DateTime date;
  final String rawText;

  // Transport route fields (from VoiceTransportParser)
  final String fromLocation;
  final String toLocation;
  final FamilyTransportMode transportMode;

  // Transfer / ATM withdrawal fields (from VoiceTransferParser)
  final String transferFrom;
  final String transferTo;
  final bool isAtmWithdrawal;

  // Loan / ধার-দেনা fields (from VoiceLoanParser)
  final String loanPersonName;
  final bool isLoanPayable; // true = দেনা (I owe), false = পাওনা (Owed to me)

  // Credit card reward / charge fields (from VoiceCardBenefitParser)
  final bool isCardReward;
  final String cardName;

  const FamilyVoiceParsedResult({
    required this.intent,
    required this.isIncome,
    required this.amount,
    required this.category,
    required this.forWhom,
    required this.paidBy,
    this.isCreditCardPayment = false,
    required this.item,
    this.quantity,
    this.unit = '',
    required this.date,
    required this.rawText,
    this.fromLocation = '',
    this.toLocation = '',
    this.transportMode = FamilyTransportMode.other,
    this.transferFrom = '',
    this.transferTo = '',
    this.isAtmWithdrawal = false,
    this.loanPersonName = '',
    this.isLoanPayable = true,
    this.isCardReward = false,
    this.cardName = '',
  });
}

class FamilyVoiceParser {
  static const String genericCreditCardLabel = 'ক্রেডিট কার্ড (Credit Card)';

  static const _transportWords = [
    'ভাড়া', 'ভাড়া', 'অটো', 'রিকশা', 'রিক্সা', 'ভ্যান', 'সিএনজি', 'ট্রেন', 'ট্রেনে',
    'যাতায়াত', 'যাতায়াত', 'transport', 'fare', 'auto', 'rickshaw', 'van', 'bus',
    'cng', 'train', 'uber', 'pathao', 'বাসে', 'বাস ভাড়া', 'বাস ভাড়া', 'টিকেট', 'টিকিট',
  ];

  static const _fuelWords = [
    'পেট্রোল', 'পেট্রল', 'অকটেন', 'অক্টেন', 'ডিজেল', 'পাম্প',
    'ফুয়েল', 'ফুয়েল', 'মবিল', 'ইঞ্জিন অয়েল', 'ইঞ্জিন অয়েল', 'সার্ভিসিং',
    'fuel', 'petrol', 'octane', 'diesel', 'mobil', 'servicing',
  ];

  static const _withdrawalWords = [
    'বুথ', 'এটিএম', 'atm', 'withdraw', 'উত্তোলন',
    'উঠালাম', 'উঠাইছি', 'উঠিয়েছি', 'উঠিয়েছি', 'তুললাম', 'তুলেছি',
  ];

  static const _transferWords = ['ট্রান্সফার', 'transfer', 'জমা দিলাম', 'জমা করলাম', 'deposit'];

  static const _loanWords = ['লোন', 'ঋণ', 'ধার', 'loan', 'debt', 'কিস্তি', 'ইনস্টলমেন্ট', 'emi', 'installment', 'দেনা'];

  static const _rewardWords = [
    'রিওয়ার্ড', 'রিওয়ার্ড', 'পয়েন্ট', 'পয়েন্ট', 'reward', 'points', 'point', 'cashback', 'ক্যাশব্যাক',
  ];

  static const _chargeWords = [
    'সার্ভিস চার্জ', 'অ্যানুয়াল ফি', 'অ্যানুয়াল ফি', 'বাৎসরিক চার্জ', 'বার্ষিক চার্জ',
    'এসএমএস চার্জ', 'আবগারি শুল্ক', 'কার্ড চার্জ', 'কার্ডের চার্জ',
    'service charge', 'annual fee', 'sms charge', 'excise duty', 'late fee',
  ];

  static String _normalizeUnicode(String input) =>
      input.replaceAll('য়', 'য়').replaceAll('ড়', 'ড়').replaceAll('ঢ়', 'ঢ়');

  static String normalizeNumerals(String input) {
    const bnDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    const enDigits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    var result = _normalizeUnicode(input);
    for (int i = 0; i < bnDigits.length; i++) {
      result = result.replaceAll(bnDigits[i], enDigits[i]);
    }
    result = result.replaceAll(RegExp(r'একশো|একশ'), '100');
    result = result.replaceAll(RegExp(r'দুশো|দুইশো|দুইশ'), '200');
    result = result.replaceAll(RegExp(r'তিনশো|তিনশ'), '300');
    result = result.replaceAll(RegExp(r'চারশো|চারশ'), '400');
    result = result.replaceAll(RegExp(r'পাঁচশো|পাঁচশ'), '500');
    result = result.replaceAll(RegExp(r'ছয়শো|ছয়শ'), '600');
    result = result.replaceAll(RegExp(r'সাতশো|সাতশ'), '700');
    result = result.replaceAll(RegExp(r'আটশো|আটশ'), '800');
    result = result.replaceAll(RegExp(r'নয়শো|নয়শ'), '900');
    return result;
  }

  /// Faithful date extractor (আজ, গতকাল, পরশু, ১৫ ডিসেম্বর, ১০ তারিখ).
  static DateTime extractDate(String rawText, [DateTime? reference]) {
    final now = reference ?? DateTime.now();
    final lower = normalizeNumerals(rawText).toLowerCase();
    if (lower.contains('গত পরশু') || lower.contains('পরশু') || lower.contains('day before yesterday')) {
      return DateTime(now.year, now.month, now.day).subtract(const Duration(days: 2));
    }
    if (lower.contains('গতকাল') || lower.contains('yesterday')) {
      return DateTime(now.year, now.month, now.day).subtract(const Duration(days: 1));
    }
    const months = {
      'জানুয়ারি': 1, 'january': 1,
      'ফেব্রুয়ারি': 2, 'february': 2,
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
      if (lower.contains(entry.key)) {
        month = entry.value;
        break;
      }
    }
    final dayMatch = RegExp(r'(\d{1,2})\s*(?:তারিখ|তারিখে|tarikh)').firstMatch(lower) ??
        RegExp('(\\d{1,2})\\s*(?:${months.keys.join('|')})').firstMatch(lower);
    if (dayMatch != null) {
      final day = int.tryParse(dayMatch.group(1)!);
      if (day != null && day >= 1 && day <= 31) {
        final maxDay = DateTime(now.year, month + 1, 0).day;
        return DateTime(now.year, month, day > maxDay ? maxDay : day);
      }
    }
    return now;
  }

  /// Extracts quantity & unit (e.g., "2 কেজি", "৫ লিটার", "1 ডজন").
  static ({double? qty, String unit}) extractQuantityAndUnit(String text) {
    final norm = normalizeNumerals(text);
    final match = RegExp(
      r'(\d+(?:\.\d+)?)\s*(কেজি|kg|গ্রাম|gm|লিটার|liter|litre|পিস|pcs|ডজন|dozen|প্যাকেট|packet|হালি)',
      caseSensitive: false,
    ).firstMatch(norm);
    if (match == null) return (qty: null, unit: '');
    final qty = double.tryParse(match.group(1) ?? '');
    final rawUnit = (match.group(2) ?? '').toLowerCase();
    String unit = 'পিস';
    if (rawUnit.contains('কেজি') || rawUnit == 'kg') {
      unit = 'কেজি';
    } else if (rawUnit.contains('গ্রাম') || rawUnit == 'gm') {
      unit = 'গ্রাম';
    } else if (rawUnit.contains('লিটার') || rawUnit.contains('lit')) {
      unit = 'লিটার';
    } else if (rawUnit.contains('ডজন') || rawUnit.contains('doz')) {
      unit = 'ডজন';
    } else if (rawUnit.contains('প্যাকেট') || rawUnit.contains('pack')) {
      unit = 'প্যাকেট';
    } else if (rawUnit.contains('হালি')) {
      unit = 'হালি';
    }
    return (qty: qty, unit: unit);
  }

  /// Faithful amount extractor supporting লাখ, হাজার, k, and টাকা/tk/taka while ignoring dates & quantities.
  static double extractAmount(String rawText) {
    var norm = normalizeNumerals(rawText).replaceAll(RegExp(r'(?<=\d),(?=\d)'), '');
    norm = norm.replaceAll(RegExp(r'\d{1,2}\s*(?:তারিখ|তারিখে|tarikh)'), '');
    final lakhMatch = RegExp(r'(\d+(?:\.\d+)?)\s*(?:লাখ|লক্ষ|lakh|lac)', caseSensitive: false).firstMatch(norm);
    if (lakhMatch != null) return (double.tryParse(lakhMatch.group(1)!) ?? 0) * 100000;
    final thousandMatch = RegExp(r'(\d+(?:\.\d+)?)\s*(?:হাজার|thousand|k\b)', caseSensitive: false).firstMatch(norm);
    if (thousandMatch != null) return (double.tryParse(thousandMatch.group(1)!) ?? 0) * 1000;

    final takaMatch = RegExp(r'(\d+(?:\.\d{1,2})?)\s*(?:টাকা|taka|tk|bdt)', caseSensitive: false).firstMatch(norm);
    if (takaMatch != null) {
      return double.tryParse(takaMatch.group(1) ?? '') ?? 0.0;
    }
    final withoutQty = norm.replaceAll(
      RegExp(r'\d+(?:\.\d+)?\s*(কেজি|kg|গ্রাম|gm|লিটার|liter|litre|পিস|pcs|ডজন|dozen|প্যাকেট|packet|হালি)',
          caseSensitive: false),
      '',
    );
    final nums = RegExp(r'\b\d+(?:\.\d{1,2})?\b')
        .allMatches(withoutQty)
        .map((m) => double.tryParse(m.group(0) ?? '') ?? 0.0)
        .where((v) => v > 0)
        .toList();
    if (nums.isEmpty) return 0.0;
    nums.sort((a, b) => b.compareTo(a));
    return nums.first;
  }

  /// Faithful port of VoiceTransportParser.extractRoute (Paribarik Khoroch).
  static ({String from, String to}) extractTransportRoute(String rawText) {
    final text = _normalizeUnicode(rawText);
    final bnRegex = RegExp(
      r'([^\s।,.!?]+(?:\s+[^\s।,.!?]+){0,3}?)\s+থেকে\s+(.+?)(?:\s+(?:পর্যন্ত|অব্দি|গেলাম|গিয়েছি|এলাম|আসলাম|এসেছি|আসছি|ফিরলাম|ফিরেছি|যাচ্ছি|যাব|যেতে|আসতে|আসার|যাওয়ার|আসা|যাওয়া|ফেরার|অটো|অটোতে|রিকশা|রিকশায়|রিক্সা|ভ্যান|ভ্যানে|বাসে|সিএনজি|বাইক|ট্রেন|ট্রেনে|টিকিট|টিকেট|ভাড়া)|[।,.!?]|$)',
    );
    const leadingFillers = {
      'আমি', 'আজ', 'আজকে', 'গতকাল', 'রাতে', 'সকালে', 'বিকেলে', 'দুপুরে', 'সন্ধ্যায়',
      'তখন', 'তারপর', 'পরে', 'এবার', 'টিকিট', 'টিকেট', 'কেটেছি', 'কাটলাম', 'কাটা', 'কিনেছি', 'কিনলাম', 'তারিখ',
    };
    const trailingFillers = {
      'পর্যন্ত', 'অব্দি', 'দিকে', 'আসার', 'যাওয়ার', 'আসা', 'যাওয়া',
      'ফেরার', 'এসেছি', 'আসছি', 'ফিরলাম', 'ফিরেছি', 'টিকিট', 'টিকেট', 'জন্য',
    };
    const verbStarts = {
      'আসছিলাম', 'আসছি', 'আসলাম', 'যাচ্ছিলাম', 'যাচ্ছি', 'গেলাম', 'ফিরছিলাম', 'ফিরলাম', 'গিয়েছিলাম', 'এসেছিলাম', 'এসেছি',
    };

    ({String from, String to})? best;
    for (final bnMatch in bnRegex.allMatches(text)) {
      final fromWords = bnMatch.group(1)!.trim().split(RegExp(r'\s+')).toList();
      while (fromWords.length > 1 && leadingFillers.contains(fromWords.first)) {
        fromWords.removeAt(0);
      }
      final toRaw = bnMatch.group(2)!.trim();
      final toWords = toRaw.split(RegExp(r'\s+')).toList();
      if (toWords.isNotEmpty && verbStarts.contains(toWords.first)) {
        final afterIdx = bnMatch.start + bnMatch.group(1)!.length + 5;
        if (afterIdx < text.length) {
          final inner = extractTransportRoute(text.substring(afterIdx));
          if (inner.from.isNotEmpty && inner.to.isNotEmpty) return inner;
        }
        continue;
      }
      // Skip payment-source phrases like "ক্রেডিট কার্ড থেকে" or "বিকাশ থেকে"
      final fromJoinedLower = fromWords.join(' ').toLowerCase();
      if (fromJoinedLower.contains('কার্ড') ||
          fromJoinedLower.contains('ক্রেডিট') ||
          fromJoinedLower.contains('পকেট') ||
          fromJoinedLower.contains('বিকাশ') ||
          fromJoinedLower.contains('নগদ') ||
          fromJoinedLower.contains('ব্যাংক')) {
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
    final enMatch = enRegex.firstMatch(text);
    if (enMatch != null) {
      return (from: enMatch.group(1)!.trim(), to: enMatch.group(2)!.trim());
    }
    return (from: '', to: '');
  }

  static FamilyTransportMode detectTransportMode(String rawText) {
    final lower = _normalizeUnicode(rawText).toLowerCase();
    if (lower.contains('ট্রেন') || lower.contains('train')) return FamilyTransportMode.train;
    if (lower.contains('বাস') || lower.contains('bus')) return FamilyTransportMode.bus;
    if (lower.contains('অটো') || lower.contains('auto')) return FamilyTransportMode.auto;
    if (lower.contains('রিকশা') || lower.contains('রিক্সা') || lower.contains('rickshaw')) {
      return FamilyTransportMode.rickshaw;
    }
    if (lower.contains('ভ্যান') || lower.contains('van')) return FamilyTransportMode.van;
    if (lower.contains('সিএনজি') || lower.contains('cng')) return FamilyTransportMode.cng;
    if (lower.contains('বাইক') || lower.contains('মোটরসাইকেল') || lower.contains('bike')) {
      return FamilyTransportMode.bike;
    }
    if (lower.contains('বিমান') || lower.contains('ফ্লাইট') || lower.contains('air')) {
      return FamilyTransportMode.air;
    }
    return FamilyTransportMode.other;
  }

  /// Faithful Credit Card + Wallet detection (NEVER silently falls back to Pocket when Credit Card is spoken!).
  static ({String paidBy, bool isCreditCard}) detectPaymentSource({
    required String rawText,
    required List<String> paymentSourceOptions,
  }) {
    final lower = _normalizeUnicode(rawText).toLowerCase();
    final userCards = paymentSourceOptions
        .where((p) => !FamilyFinanceRepository.defaultWallets.contains(p))
        .toList();

    final mentionsCreditCard = lower.contains('ক্রেডিট কার্ড') ||
        lower.contains('ক্রেডিট') ||
        lower.contains('credit card') ||
        lower.contains('কার্ড থেকে') ||
        lower.contains('কার্ড দিয়ে') ||
        lower.contains('কার্ডে') ||
        lower.contains('ব্র্যাক কার্ড') ||
        lower.contains('মেঘনা কার্ড') ||
        lower.contains('সিটি কার্ড') ||
        lower.contains('brac card') ||
        lower.contains('meghna card') ||
        lower.contains('city card') ||
        lower.contains('card');

    if (mentionsCreditCard) {
      // Match specific bank card first if user has one
      for (final card in userCards) {
        final cl = card.toLowerCase();
        if ((lower.contains('ব্র্যাক') || lower.contains('ব্রাক') || lower.contains('brac')) && cl.contains('brac')) {
          return (paidBy: card, isCreditCard: true);
        }
        if ((lower.contains('মেঘনা') || lower.contains('meghna')) && cl.contains('meghna')) {
          return (paidBy: card, isCreditCard: true);
        }
        if ((lower.contains('সিটি') || lower.contains('city') || lower.contains('amex')) && (cl.contains('city') || cl.contains('amex'))) {
          return (paidBy: card, isCreditCard: true);
        }
      }
      if (userCards.isNotEmpty) {
        return (paidBy: userCards.first, isCreditCard: true);
      }
      // Even if user hasn't added a card yet, preserve Credit Card intent!
      if (lower.contains('ব্র্যাক') || lower.contains('ব্রাক') || lower.contains('brac')) {
        return (paidBy: 'BRAC Bank Credit Card', isCreditCard: true);
      }
      if (lower.contains('মেঘনা') || lower.contains('meghna')) {
        return (paidBy: 'Meghna Bank Credit Card', isCreditCard: true);
      }
      if (lower.contains('সিটি') || lower.contains('city')) {
        return (paidBy: 'City Bank Credit Card', isCreditCard: true);
      }
      return (paidBy: genericCreditCardLabel, isCreditCard: true);
    }

    if (lower.contains('বিকাশ') || lower.contains('bkash')) {
      return (paidBy: 'বিকাশ (bKash)', isCreditCard: false);
    }
    if (lower.contains('নগদ অ্যাপ') || lower.contains('নগদে') || lower.contains('নগদ থেকে') || lower.contains('nagad')) {
      return (paidBy: 'নগদ (Nagad)', isCreditCard: false);
    }
    if (lower.contains('রকেট') || lower.contains('rocket')) {
      return (paidBy: 'রকেট (Rocket)', isCreditCard: false);
    }
    if (lower.contains('ব্যাংক') || lower.contains('bank') || lower.contains('পূবালী')) {
      return (paidBy: 'ব্যাংক অ্যাকাউন্ট (Bank)', isCreditCard: false);
    }
    if (lower.contains('বাসার টাকা') || lower.contains('পরিবারের নগদ') || lower.contains('স্ত্রীর') || lower.contains('family cash')) {
      return (paidBy: 'পরিবারের নগদ (Family Cash)', isCreditCard: false);
    }
    return (paidBy: FamilyFinanceRepository.defaultWallets.first, isCreditCard: false);
  }

  static String _extractLoanPerson(String rawText) {
    const fillers = {'আমার', 'বন্ধু', 'ভাই', 'বোন', 'মামা', 'চাচা', 'খালা', 'ফুফু', 'দোস্ত', 'আঙ্কেল', 'আমি'};
    final text = _normalizeUnicode(rawText).trim();
    final beforeMyNear = RegExp(r'^(.+?)\s+আমার কাছে').firstMatch(text);
    if (beforeMyNear != null) {
      final words = beforeMyNear.group(1)!.trim().split(RegExp(r'\s+')).where((w) => !fillers.contains(w)).toList();
      if (words.isNotEmpty) return words.join(' ');
    }
    final beforeNear = RegExp(r'(?:আমি\s+)?([^\s]+)\s+কাছে').firstMatch(text);
    if (beforeNear != null) {
      var name = beforeNear.group(1)!.trim();
      if (name.endsWith('ের')) name = name.substring(0, name.length - 2);
      if (name.isNotEmpty && name != 'আমার') return name;
    }
    final beforeKe = RegExp(r'([^\s]+)কে\s+.*(?:ধার|দিতে হবে|লোন)').firstMatch(text);
    if (beforeKe != null) return beforeKe.group(1)!.trim();
    return '';
  }

  static FamilyVoiceParsedResult parse({
    required String rawText,
    required List<String> forWhomOptions,
    required List<String> paymentSourceOptions,
  }) {
    final normalizedText = _normalizeUnicode(rawText);
    final lower = normalizedText.toLowerCase();
    final amount = extractAmount(normalizedText);
    final date = extractDate(normalizedText);
    final qtyUnit = extractQuantityAndUnit(normalizedText);
    final payInfo = detectPaymentSource(
      rawText: normalizedText,
      paymentSourceOptions: paymentSourceOptions,
    );

    // 1. Credit Card Reward / Bank Service Charge (VoiceCardBenefitParser)
    final isReward = _rewardWords.any(lower.contains);
    final isCharge = _chargeWords.any(lower.contains);
    if ((isReward || isCharge) && (payInfo.isCreditCard || isReward)) {
      return FamilyVoiceParsedResult(
        intent: FamilyVoiceIntent.cardBenefit,
        isIncome: false,
        amount: amount,
        category: 'ক্রেডিট কার্ড ও ব্যাংক চার্জ',
        forWhom: 'পরিবার (Family)',
        paidBy: payInfo.paidBy,
        isCreditCardPayment: true,
        item: isReward ? 'রিওয়ার্ড পয়েন্ট' : 'ব্যাংক সার্ভিস চার্জ',
        date: date,
        rawText: rawText,
        isCardReward: isReward,
        cardName: payInfo.isCreditCard ? payInfo.paidBy : genericCreditCardLabel,
      );
    }

    // 2. Loan / ধার-দেনা (VoiceLoanParser)
    final isDebt = (lower.contains('আমার কাছে') && (lower.contains('পাবে') || lower.contains('পায়'))) ||
        lower.contains('দিতে হবে') ||
        lower.contains('দেনা আছি') ||
        lower.contains('দেনা আছে') ||
        lower.contains('ধার নিয়েছি') ||
        lower.contains('ধার নিলাম');
    final isReceivable = !isDebt &&
        ((lower.contains('কাছে') && (lower.contains('পাবো') || lower.contains('পাব') || lower.contains('পাওনা'))) ||
            lower.contains('ধার দিয়েছি') ||
            lower.contains('ধার দিলাম') ||
            lower.contains('লোন দিয়েছি'));
    if (isDebt || isReceivable || (_loanWords.any(lower.contains) && !payInfo.isCreditCard)) {
      return FamilyVoiceParsedResult(
        intent: FamilyVoiceIntent.loan,
        isIncome: false,
        amount: amount,
        category: 'ঋণ / ধার-দেনা',
        forWhom: 'পরিবার (Family)',
        paidBy: payInfo.paidBy,
        item: isReceivable ? 'পাওনা' : 'দেনা / ঋণ',
        date: date,
        rawText: rawText,
        loanPersonName: _extractLoanPerson(normalizedText),
        isLoanPayable: !isReceivable,
      );
    }

    // 3. ATM Withdrawal / Wallet Transfer (VoiceTransferParser)
    final isAtm = _withdrawalWords.any(lower.contains);
    final isTransfer = _transferWords.any(lower.contains);
    if (isAtm || isTransfer) {
      final fromBank = isAtm || lower.contains('ব্যাংক') || lower.contains('bank') || lower.contains('পূবালী');
      String toWallet = FamilyFinanceRepository.defaultWallets[0]; // My Pocket
      if (lower.contains('বিকাশ') || lower.contains('bkash')) {
        toWallet = 'বিকাশ (bKash)';
      } else if (lower.contains('নগদ') || lower.contains('nagad')) {
        toWallet = 'নগদ (Nagad)';
      } else if (lower.contains('রকেট') || lower.contains('rocket')) {
        toWallet = 'রকেট (Rocket)';
      } else if (lower.contains('পরিবারের নগদ') || lower.contains('স্ত্রীর') || lower.contains('বাসার')) {
        toWallet = FamilyFinanceRepository.defaultWallets[1];
      } else if (lower.contains('জমা') || lower.contains('deposit')) {
        toWallet = FamilyFinanceRepository.defaultWallets[2]; // Bank
      }
      final fromWallet = fromBank && !lower.contains('জমা')
          ? FamilyFinanceRepository.defaultWallets[2] // Bank
          : FamilyFinanceRepository.defaultWallets[0]; // My Pocket
      return FamilyVoiceParsedResult(
        intent: FamilyVoiceIntent.transfer,
        isIncome: false,
        amount: amount,
        category: isAtm ? 'ATM উত্তোলন' : 'ওয়ালেট ট্রান্সফার',
        forWhom: 'নিজের জন্য',
        paidBy: fromWallet,
        item: '$fromWallet ➔ $toWallet',
        date: date,
        rawText: rawText,
        transferFrom: fromWallet,
        transferTo: toWallet,
        isAtmWithdrawal: isAtm,
      );
    }

    // 4. For Whom (কার উদ্দেশ্যে)
    String forWhom = 'পরিবার (Family)';
    if (lower.contains('অফিস') || lower.contains('office')) {
      forWhom = 'অফিস (Office)';
    } else if (lower.contains('স্ত্রী') || lower.contains('বউ') || lower.contains('স্বামী') || lower.contains('wife')) {
      forWhom = 'স্ত্রী / স্বামী';
    } else if (lower.contains('বাচ্চা') || lower.contains('বাবু') || lower.contains('সন্তান') || lower.contains('ছেলে') || lower.contains('মেয়ে') || lower.contains('kids')) {
      forWhom = 'সন্তান';
    } else if (lower.contains('বাবা') || lower.contains('আব্বা') || lower.contains('মা') || lower.contains('আম্মা') || lower.contains('parents')) {
      forWhom = 'বাবা-মা';
    } else if (lower.contains('নিজের') || lower.contains('আমার জন্য') || lower.contains('self')) {
      forWhom = 'নিজের জন্য';
    } else if (lower.contains('অতিথি') || lower.contains('মেহমান') || lower.contains('আত্মীয়') || lower.contains('guest')) {
      forWhom = 'অতিথি / আত্মীয়';
    } else if (lower.contains('দান') || lower.contains('সাদাকাহ') || lower.contains('যাকাত') || lower.contains('মসজিদ') || lower.contains('charity')) {
      forWhom = 'দান / সাদাকাহ';
    } else {
      for (final m in forWhomOptions) {
        if (lower.contains(_normalizeUnicode(m).toLowerCase())) {
          forWhom = m;
          break;
        }
      }
    }

    // 5. Transport & Route Detection (VoiceTransportParser — BEFORE generic expense!)
    final isFuel = _fuelWords.any(lower.contains);
    if (!isFuel && _transportWords.any(lower.contains) && !lower.contains('বাসা ভাড়া')) {
      final route = extractTransportRoute(normalizedText);
      final mode = detectTransportMode(normalizedText);
      final routeLabel = (route.from.isNotEmpty && route.to.isNotEmpty)
          ? '${mode.labelBn.split(' ').first} (${route.from} ➔ ${route.to})'
          : mode.labelBn;
      return FamilyVoiceParsedResult(
        intent: FamilyVoiceIntent.transport,
        isIncome: false,
        amount: amount,
        category: 'যাতায়াত ও টিকেট (Transport)',
        forWhom: forWhom == 'পরিবার (Family)' ? 'নিজের জন্য' : forWhom,
        paidBy: payInfo.paidBy,
        isCreditCardPayment: payInfo.isCreditCard,
        item: routeLabel,
        date: date,
        rawText: rawText,
        fromLocation: route.from,
        toLocation: route.to,
        transportMode: mode,
      );
    }

    // 6. Income Detection
    String incomeCat = FamilyFinanceRepository.incomeCategories.first;
    if (lower.contains('বেতন পে') ||
        lower.contains('বেতন ঢুক') ||
        lower.contains('স্যালারি') ||
        lower.contains('salary') ||
        lower.contains('বোনাস') ||
        lower.contains('bonus') ||
        lower.contains('ভাতা') ||
        lower.contains('টিফিন বিল') ||
        lower.contains('ইনকাম') ||
        lower.contains('আয় ') ||
        lower.contains('পেলাম') ||
        lower.contains('জমা হলো')) {
      if (lower.contains('বোনাস') || lower.contains('bonus')) {
        incomeCat = 'বোনাস (Bonus)';
      } else if (lower.contains('ব্যবসা') || lower.contains('business')) {
        incomeCat = 'ব্যবসা (Business)';
      } else if (lower.contains('ভাড়া')) {
        incomeCat = 'বাসা ভাড়া আয়';
      } else if (lower.contains('ভাতা') || lower.contains('টিফিন') || lower.contains('tda')) {
        incomeCat = 'ভাতা / টিফিন / TDA';
      } else if (lower.contains('ফ্রিল্যান্স') || lower.contains('freelance')) {
        incomeCat = 'ফ্রিল্যান্সিং';
      }
      return FamilyVoiceParsedResult(
        intent: FamilyVoiceIntent.income,
        isIncome: true,
        amount: amount,
        category: incomeCat,
        forWhom: 'পরিবার (Family)',
        paidBy: payInfo.paidBy,
        item: incomeCat,
        date: date,
        rawText: rawText,
      );
    }

    // 7. Standard Expense Category & Item Detection
    String category = FamilyFinanceRepository.expenseCategories.first;
    String item = '';
    if (lower.contains('রিচার্জ') || lower.contains('recharge') || lower.contains('এমবি') || lower.contains('ফ্লেক্সি') || lower.contains('gp') || lower.contains('রবি') || lower.contains('বাংলালিংক')) {
      category = 'মোবাইল রিচার্জ (Recharge)';
      item = lower.contains('রবি') ? 'Robi Recharge' : lower.contains('বাংলালিংক') ? 'Banglalink Recharge' : 'GP Recharge';
    } else if (isFuel || lower.contains('বাইক') || lower.contains('bike')) {
      category = 'বাইক / জ্বালানি (Bike & Fuel)';
      item = lower.contains('মবিল') ? 'Engine Oil (Mobil)' : 'Octane / Petrol';
    } else if (lower.contains('ওষুধ') || lower.contains('ঔষধ') || lower.contains('ডাক্তার') || lower.contains('ফার্মেসি') || lower.contains('medicine') || lower.contains('doctor')) {
      category = 'চিকিৎসা ও ওষুধ (Medicine)';
      item = lower.contains('ডাক্তার') ? 'Doctor Visit' : 'Medicine';
    } else if (lower.contains('প্যাম্পারস') || lower.contains('ডায়াপার') || lower.contains('pampers') || lower.contains('দুধ')) {
      category = 'শিশু ও প্যাম্পারস (Baby Care)';
      item = lower.contains('দুধ') ? 'Baby Milk / Formula' : 'Pampers Diaper';
    } else if (lower.contains('স্কুল') || lower.contains('বই') || lower.contains('খাতা') || lower.contains('কোচিং') || lower.contains('টিউশন') || lower.contains('education')) {
      category = 'স্কুল ও পড়াশোনা (Education)';
      item = lower.contains('স্কুল') ? 'School Fee' : 'Books & Khata';
    } else if (lower.contains('মাছ') || lower.contains('রুই') || lower.contains('ইলিশ') || lower.contains('মাংস') || lower.contains('মুরগি') || lower.contains('গরু') || lower.contains('fish') || lower.contains('meat')) {
      category = 'মাছ ও মাংস';
      item = lower.contains('মুরগি') ? 'মুরগি' : lower.contains('গরু') ? 'গরুর মাংস' : lower.contains('মাছ') ? 'মাছ' : 'মাছ ও মাংস';
    } else if (lower.contains('চাল') || lower.contains('তেল') || lower.contains('পেঁয়াজ') || lower.contains('rice') || lower.contains('oil')) {
      category = 'চাল / তেল / পেঁয়াজ';
      item = lower.contains('চাল') ? 'চাল' : lower.contains('তেল') ? 'সয়াবিন তেল' : 'পেঁয়াজ';
    } else if (lower.contains('সবজি') || lower.contains('শাক') || lower.contains('আলু') || lower.contains('ফল') || lower.contains('আম') || lower.contains('আপেল')) {
      category = 'সবজি ও ফল';
      item = lower.contains('ফল') ? 'ফলমূল' : 'কাঁচা সবজি';
    } else if (lower.contains('বিদ্যুৎ') || lower.contains('গ্যাস') || lower.contains('পানি') || lower.contains('ওয়াইফাই') || lower.contains('wifi') || lower.contains('ইন্টারনেট')) {
      category = 'বিদ্যুৎ / গ্যাস / পানি / WiFi';
      item = lower.contains('বিদ্যুৎ') ? 'Electricity Bill' : lower.contains('গ্যাস') ? 'Gas Bill' : 'Internet / WiFi Bill';
    } else if (lower.contains('জামা') || lower.contains('কাপড়') || lower.contains('জুতা') || lower.contains('শপিং')) {
      category = 'কাপড় ও শপিং (Clothing)';
      item = 'Clothing';
    } else if (lower.contains('চা') || lower.contains('কফি') || lower.contains('নাস্তা') || lower.contains('রেস্টুরেন্ট') || lower.contains('খাবার')) {
      category = 'খাবার ও চা/নাস্তা (Food)';
      item = lower.contains('চা') ? 'Tea & Snacks' : 'Food';
    } else if (lower.contains('দান') || lower.contains('সাদাকাহ') || lower.contains('যাকাত') || lower.contains('মসজিদ')) {
      category = 'দান / সাদাকাহ / যাকাত';
      item = 'সাদাকাহ / দান';
    } else if (lower.contains('বাসা ভাড়া')) {
      category = 'বাসা ভাড়া';
      item = 'মাসিক বাসা ভাড়া';
    }

    return FamilyVoiceParsedResult(
      intent: FamilyVoiceIntent.expense,
      isIncome: false,
      amount: amount,
      category: category,
      forWhom: forWhom,
      paidBy: payInfo.paidBy,
      isCreditCardPayment: payInfo.isCreditCard,
      item: item,
      quantity: qtyUnit.qty,
      unit: qtyUnit.unit,
      date: date,
      rawText: rawText,
    );
  }
}
