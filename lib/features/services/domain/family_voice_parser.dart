import '../../../data/repositories/family_finance_repository.dart';

/// Parsed result of a spoken Bengali/English family income or expense sentence
/// (adapted directly from Paribarik Khoroch's VoiceAiParser).
class FamilyVoiceParsedResult {
  final bool isIncome;
  final double amount;
  final String category;
  final String forWhom;
  final String paidBy;
  final String item;
  final double? quantity;
  final String unit;
  final DateTime date;
  final String rawText;

  const FamilyVoiceParsedResult({
    required this.isIncome,
    required this.amount,
    required this.category,
    required this.forWhom,
    required this.paidBy,
    required this.item,
    this.quantity,
    this.unit = '',
    required this.date,
    required this.rawText,
  });
}

class FamilyVoiceParser {
  /// Normalizes Bengali digits (০-৯) and common Bengali number words to ASCII digits.
  static String normalizeNumerals(String input) {
    const bnDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    const enDigits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    var result = input;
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
    result = result.replaceAll(RegExp(r'(\d+)\s*হাজার'), r'${1}000');
    return result;
  }

  /// Extracts quantity & unit (e.g., "2 কেজি", "৫ লিটার", "1 ডজন") before amount extraction.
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

  /// Extracts main BDT amount (prefers number before "টাকা/tk/taka", else largest number).
  static double extractAmount(String text) {
    var norm = normalizeNumerals(text).replaceAll(RegExp(r'(?<=\d),(?=\d)'), '');
    final takaMatch = RegExp(r'(\d+(?:\.\d{1,2})?)\s*(?:টাকা|taka|tk|bdt)', caseSensitive: false)
        .firstMatch(norm);
    if (takaMatch != null) {
      return double.tryParse(takaMatch.group(1) ?? '') ?? 0.0;
    }
    // Remove quantity+unit so we don't confuse "2 কেজি" with amount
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

  static FamilyVoiceParsedResult parse({
    required String rawText,
    required List<String> forWhomOptions,
    required List<String> paymentSourceOptions,
  }) {
    final lower = rawText.toLowerCase();
    final amount = extractAmount(rawText);
    final qtyUnit = extractQuantityAndUnit(rawText);

    // 1. Date detection (আজ / গতকাল / পরশু)
    DateTime date = DateTime.now();
    if (lower.contains('গতকাল') || lower.contains('yesterday')) {
      date = date.subtract(const Duration(days: 1));
    } else if (lower.contains('গত পরশু') || lower.contains('পরশু') || lower.contains('day before yesterday')) {
      date = date.subtract(const Duration(days: 2));
    }

    // 2. Income vs Expense detection
    bool isIncome = false;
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
        lower.contains('আয় ') ||
        lower.contains('পেলাম') ||
        lower.contains('জমা হলো')) {
      isIncome = true;
      if (lower.contains('বোনাস') || lower.contains('bonus')) {
        incomeCat = 'বোনাস (Bonus)';
      } else if (lower.contains('ব্যবসা') || lower.contains('business')) {
        incomeCat = 'ব্যবসা (Business)';
      } else if (lower.contains('ভাড়া') || lower.contains('ভাড়া')) {
        incomeCat = 'বাসা ভাড়া আয়';
      } else if (lower.contains('ভাতা') || lower.contains('টিফিন') || lower.contains('tda')) {
        incomeCat = 'ভাতা / টিফিন / TDA';
      } else if (lower.contains('ফ্রিল্যান্স') || lower.contains('freelance')) {
        incomeCat = 'ফ্রিল্যান্সিং';
      }
    }

    // 3. For Whom (কার উদ্দেশ্যে) — handle both composed (য়) & decomposed (য+়) Bengali Unicode
    final normalizedLower = lower.replaceAll('য়', 'য়').replaceAll('ড়', 'ড়').replaceAll('ঢ়', 'ঢ়');
    String forWhom = 'পরিবার (Family)';
    if (normalizedLower.contains('অফিস') || normalizedLower.contains('office')) {
      forWhom = 'অফিস (Office)';
    } else if (normalizedLower.contains('স্ত্রী') || normalizedLower.contains('বউ') || normalizedLower.contains('স্বামী') || normalizedLower.contains('wife')) {
      forWhom = 'স্ত্রী / স্বামী';
    } else if (normalizedLower.contains('বাচ্চা') || normalizedLower.contains('বাবু') || normalizedLower.contains('সন্তান') || normalizedLower.contains('ছেলে') || normalizedLower.contains('মেয়ে') || normalizedLower.contains('kids')) {
      forWhom = 'সন্তান';
    } else if (normalizedLower.contains('বাবা') || normalizedLower.contains('আব্বা') || normalizedLower.contains('মা') || normalizedLower.contains('আম্মা') || normalizedLower.contains('parents')) {
      forWhom = 'বাবা-মা';
    } else if (normalizedLower.contains('নিজের') || normalizedLower.contains('আমার জন্য') || normalizedLower.contains('self')) {
      forWhom = 'নিজের জন্য';
    } else if (normalizedLower.contains('অতিথি') || normalizedLower.contains('মেহমান') || normalizedLower.contains('আত্মীয়') || normalizedLower.contains('guest')) {
      forWhom = 'অতিথি / আত্মীয়';
    } else if (normalizedLower.contains('দান') || normalizedLower.contains('সাদাকাহ') || normalizedLower.contains('যাকাত') || normalizedLower.contains('মসজিদ') || normalizedLower.contains('charity')) {
      forWhom = 'দান / সাদাকাহ';
    } else {
      for (final m in forWhomOptions) {
        if (normalizedLower.contains(m.toLowerCase())) {
          forWhom = m;
          break;
        }
      }
    }

    // 4. Category & Item detection
    String category = FamilyFinanceRepository.expenseCategories.first;
    String item = '';
    if (!isIncome) {
      if (lower.contains('রিচার্জ') || lower.contains('recharge') || lower.contains('এমবি') || lower.contains('ফ্লেক্সি') || lower.contains('gp') || lower.contains('রবি') || lower.contains('বাংলালিংক')) {
        category = 'মোবাইল রিচার্জ (Recharge)';
        item = lower.contains('রবি') ? 'Robi Recharge' : lower.contains('বাংলালিংক') ? 'Banglalink Recharge' : 'GP Recharge';
      } else if (lower.contains('রিকশা') || lower.contains('অটো') || lower.contains('বাস') || lower.contains('ট্রেন') || lower.contains('সিএনজি') || lower.contains('উবার') || lower.contains('ভাড়া') || lower.contains('ভাড়া') || lower.contains('টিকেট') || lower.contains('যাতায়াত')) {
        category = 'যাতায়াত ও টিকেট (Transport)';
        item = lower.contains('ট্রেন') ? 'Train Ticket' : lower.contains('বাস') ? 'Bus Ticket' : lower.contains('সিএনজি') ? 'CNG / Ride' : 'Auto / Rickshaw';
      } else if (lower.contains('বাইক') || lower.contains('অকটেন') || lower.contains('পেট্রোল') || lower.contains('মবিল') || lower.contains('fuel') || lower.contains('bike')) {
        category = 'বাইক / জ্বালানি (Bike & Fuel)';
        item = lower.contains('মবিল') ? 'Engine Oil (Mobil)' : 'Octane / Petrol';
      } else if (lower.contains('ওষুধ') || lower.contains('ঔষধ') || lower.contains('ডাক্তার') || lower.contains('ফার্মেসি') || lower.contains('medicine') || lower.contains('doctor')) {
        category = 'চিকিৎসা ও ওষুধ (Medicine)';
        item = lower.contains('ডাক্তার') ? 'Doctor Visit' : 'Medicine';
      } else if (lower.contains('প্যাম্পারস') || lower.contains('ডায়াপার') || lower.contains('ডায়াপার') || lower.contains('pampers') || lower.contains('দুধ')) {
        category = 'শিশু ও প্যাম্পারস (Baby Care)';
        item = lower.contains('দুধ') ? 'Baby Milk / Formula' : 'Pampers Diaper';
      } else if (lower.contains('স্কুল') || lower.contains('বই') || lower.contains('খাতা') || lower.contains('কোচিং') || lower.contains('টিউশন') || lower.contains('education')) {
        category = 'স্কুল ও পড়াশোনা (Education)';
        item = lower.contains('স্কুল') ? 'School Fee' : 'Books & Khata';
      } else if (lower.contains('মাছ') || lower.contains('রুই') || lower.contains('ইলিশ') || lower.contains('মাংস') || lower.contains('মুরগি') || lower.contains('গরু') || lower.contains('fish') || lower.contains('meat')) {
        category = 'মাছ ও মাংস';
        item = lower.contains('মুরগি') ? 'মুরগি' : lower.contains('গরু') ? 'গরুর মাংস' : lower.contains('মাছ') ? 'মাছ' : 'মাছ ও মাংস';
      } else if (lower.contains('চাল') || lower.contains('তেল') || lower.contains('পেঁয়াজ') || lower.contains('পেঁয়াজ') || lower.contains('rice') || lower.contains('oil')) {
        category = 'চাল / তেল / পেঁয়াজ';
        item = lower.contains('চাল') ? 'চাল' : lower.contains('তেল') ? 'সয়াবিন তেল' : 'পেঁয়াজ';
      } else if (lower.contains('সবজি') || lower.contains('শাক') || lower.contains('আলু') || lower.contains('ফল') || lower.contains('আম') || lower.contains('আপেল')) {
        category = 'সবজি ও ফল';
        item = lower.contains('ফল') ? 'ফলমূল' : 'কাঁচা সবজি';
      } else if (lower.contains('বিদ্যুৎ') || lower.contains('গ্যাস') || lower.contains('পানি') || lower.contains('ওয়াইফাই') || lower.contains('wifi') || lower.contains('ইন্টারনেট')) {
        category = 'বিদ্যুৎ / গ্যাস / পানি / WiFi';
        item = lower.contains('বিদ্যুৎ') ? 'Electricity Bill' : lower.contains('গ্যাস') ? 'Gas Bill' : 'Internet / WiFi Bill';
      } else if (lower.contains('জামা') || lower.contains('কাপড়') || lower.contains('কাপড়') || lower.contains('জুতা') || lower.contains('শপিং')) {
        category = 'কাপড় ও শপিং (Clothing)';
        item = 'Clothing';
      } else if (lower.contains('চা') || lower.contains('কফি') || lower.contains('নাস্তা') || lower.contains('রেস্টুরেন্ট') || lower.contains('খাবার')) {
        category = 'খাবার ও চা/নাস্তা (Food)';
        item = lower.contains('চা') ? 'Tea & Snacks' : 'Food';
      } else if (lower.contains('দান') || lower.contains('সাদাকাহ') || lower.contains('যাকাত') || lower.contains('মসজিদ')) {
        category = 'দান / সাদাকাহ / যাকাত';
        item = 'সাদাকাহ / দান';
      } else if (lower.contains('বাসা ভাড়া') || lower.contains('বাসা ভাড়া')) {
        category = 'বাসা ভাড়া';
        item = 'মাসিক বাসা ভাড়া';
      }
    }

    // 5. Payment Source (কিভাবে / Paid By)
    String paidBy = FamilyFinanceRepository.defaultWallets.first;
    if (lower.contains('বিকাশ') || lower.contains('bkash')) {
      paidBy = 'বিকাশ (bKash)';
    } else if (lower.contains('নগদ অ্যাপ') || lower.contains('nagad')) {
      paidBy = 'নগদ (Nagad)';
    } else if (lower.contains('রকেট') || lower.contains('rocket')) {
      paidBy = 'রকেট (Rocket)';
    } else if (lower.contains('ব্যাংক') || lower.contains('bank') || lower.contains('পূবালী')) {
      paidBy = 'ব্যাংক অ্যাকাউন্ট (Bank)';
    } else if (lower.contains('বাসার টাকা') || lower.contains('পরিবারের নগদ') || lower.contains('স্ত্রীর') || lower.contains('family cash')) {
      paidBy = 'পরিবারের নগদ (Family Cash)';
    } else if (lower.contains('কার্ড') || lower.contains('card') || lower.contains('ব্র্যাক') || lower.contains('মেঘনা') || lower.contains('সিটি')) {
      final matchedCard = paymentSourceOptions.firstWhere(
        (p) => !FamilyFinanceRepository.defaultWallets.contains(p),
        orElse: () => paidBy,
      );
      paidBy = matchedCard;
    }

    return FamilyVoiceParsedResult(
      isIncome: isIncome,
      amount: amount,
      category: isIncome ? incomeCat : category,
      forWhom: forWhom,
      paidBy: paidBy,
      item: item,
      quantity: qtyUnit.qty,
      unit: qtyUnit.unit,
      date: date,
      rawText: rawText,
    );
  }
}
