import '../../../shared/enums/transaction_type.dart';
import '../../../shared/models/transaction_model.dart';

class CharitySummary {
  final double todayTotal;
  final double monthTotal;
  final double yearTotal;
  final double allTimeTotal;
  final Map<String, double> byPurpose;
  final List<TransactionModel> transactions;

  const CharitySummary({
    required this.todayTotal,
    required this.monthTotal,
    required this.yearTotal,
    required this.allTimeTotal,
    required this.byPurpose,
    required this.transactions,
  });
}

class CharityCalculator {
  static const String categoryName = 'Charity / Donation';
  static const String inKindSource = 'বাসার স্টক / জিনিস (টাকা কাটবে না)';
  static const List<String> purposes = [
    'মসজিদ',
    'মাদ্রাসা',
    'গরিব / অসহায়',
    'এতিমখানা',
    'যাকাত / ফিতরা',
    'অন্যান্য',
  ];

  static const _strictCharityWords = [
    'দান', 'সাদাকা', 'সদকা', 'সাদকা', 'যাকাত', 'জাকাত', 'ফিতরা', 'ভিক্ষা', 'ভিক্ষুক',
    'ফকির', 'মিসকিন', 'এতিম', 'গরিব', 'গরীব', 'অসহায়', 'অসহায়',
    'charity', 'donation', 'donate', 'sadaqah', 'zakat', 'fitra',
  ];

  static const _religiousPlaceWords = ['মসজিদ', 'মাদ্রাসা', 'মাদরাসা', 'mosque', 'madrasa'];

  static bool isCharityPhrase(String rawText) {
    final lower = rawText.toLowerCase();
    if (_strictCharityWords.any(lower.contains)) return true;
    if (!_religiousPlaceWords.any(lower.contains)) return false;

    final isLandmark = RegExp(
      r'(?:মসজিদ|মাদ্রাসা|মাদরাসা)(?:ের|র)?\s*(?:মোড়|মোড়|মোড়ে|মোড়ে|রোড|রোডে|সামনে|পাশে|বাজার|স্টেশন|গলি|গেট|এলাকা)',
    ).hasMatch(lower);
    if (isLandmark) return false;

    const nonDonationActions = ['খেয়েছি', 'খেয়েছি', 'খেলাম', 'কিনেছি', 'কিনেছিলাম', 'নাস্তা', 'ভাড়া', 'ভাড়া'];
    if (nonDonationActions.any(lower.contains)) return false;

    return true;
  }

  static String detectPurpose(String rawText) {
    final lower = rawText.toLowerCase();
    if (lower.contains('মসজিদ') || lower.contains('mosque')) return 'মসজিদ';
    if (lower.contains('মাদ্রাসা') || lower.contains('মাদরাসা') || lower.contains('madrasa')) return 'মাদ্রাসা';
    if (lower.contains('এতিম') || lower.contains('orphan')) return 'এতিমখানা';
    if (lower.contains('যাকাত') || lower.contains('জাকাত') || lower.contains('ফিতরা') || lower.contains('zakat') || lower.contains('fitra')) {
      return 'যাকাত / ফিতরা';
    }
    if (lower.contains('ফকির') || lower.contains('মিসকিন') || lower.contains('গরিব') || lower.contains('গরীব') || lower.contains('অসহায়') || lower.contains('অসহায়') || lower.contains('ভিক্ষ') || lower.contains('রাস্তা')) {
      return 'গরিব / অসহায়';
    }
    return 'অন্যান্য';
  }

  static String buildCharityItemTitle(String rawText) {
    final lower = rawText.toLowerCase();
    const goods = ['চাল', 'ডাল', 'আটা', 'ময়দা', 'তেল', 'কাপড়', 'কাপড়', 'জামা', 'খাবার', 'মাংস', 'মাছ'];
    final matchedGood = goods.cast<String?>().firstWhere((g) => lower.contains(g!), orElse: () => null);
    if (matchedGood != null) {
      final who = lower.contains('ফকির')
          ? 'ফকিরকে'
          : (lower.contains('এতিম')
              ? 'এতিমখানায়'
              : (lower.contains('মাদ্রাসা') || lower.contains('মাদরাসা')
                  ? 'মাদ্রাসায়'
                  : (lower.contains('মসজিদ') ? 'মসজিদে' : 'গরিবকে')));
      return '$who $matchedGood দান';
    }
    return 'দান — ${extractRecipientOrPlace(rawText)}';
  }

  static String extractRecipientOrPlace(String rawText) {
    final cleaned = rawText.trim();
    final placeMatch = RegExp(
      r'([^\s,।]+(?:\s+[^\s,।]+)?)\s*(মসজিদে|মসজিদ|মাদ্রাসায়|মাদ্রাসায়|মাদরাসায়|মাদরাসায়|মাদ্রাসা|মাদরাসা|এতিমখানায়|এতিমখানায়|এতিমখানা)',
    ).firstMatch(cleaned);
    if (placeMatch != null) {
      var prefix = placeMatch.group(1)!.trim();
      const skip = {'সে', 'আমি', 'তিনি', 'একটি', 'একটা', 'কোনো', 'সেটা', 'টাকা', 'ছিল'};
      final words = prefix.split(RegExp(r'\s+')).where((w) => !skip.contains(w)).toList();
      final placeWord = placeMatch.group(2)!.replaceAll(RegExp(r'(?:ে|য়|য়)$'), '');
      if (words.isNotEmpty) return '${words.join(' ')} $placeWord';
    }
    return detectPurpose(rawText);
  }

  static bool isCharityTransaction(TransactionModel tx) {
    if (tx.type != TransactionType.expense && tx.type != TransactionType.creditCardPurchase) return false;
    if (tx.category == categoryName) return true;
    final combined = '${tx.category ?? ''} ${tx.subcategory ?? ''} ${tx.item ?? ''}'.toLowerCase();
    return combined.contains('charity') || combined.contains('donation') || combined.contains('দান') || combined.contains('সাদাকা');
  }

  static CharitySummary calculate(List<TransactionModel> allTransactions, {DateTime? referenceDate}) {
    final now = referenceDate ?? DateTime.now();
    final txs = allTransactions.where((t) => !t.isPending && isCharityTransaction(t)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    double today = 0, month = 0, year = 0, all = 0;
    final byPurpose = <String, double>{};

    for (final t in txs) {
      all += t.amount;
      if (t.date.year == now.year) {
        year += t.amount;
        if (t.date.month == now.month) {
          month += t.amount;
          if (t.date.day == now.day) today += t.amount;
        }
      }
      final p = (t.subcategory != null && purposes.contains(t.subcategory))
          ? t.subcategory!
          : detectPurpose('${t.item ?? ''} ${t.note ?? ''}');
      byPurpose[p] = (byPurpose[p] ?? 0) + t.amount;
    }

    return CharitySummary(
      todayTotal: today,
      monthTotal: month,
      yearTotal: year,
      allTimeTotal: all,
      byPurpose: byPurpose,
      transactions: txs,
    );
  }
}
