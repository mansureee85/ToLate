import '../../../app/constants/app_constants.dart';
import 'voice_transport_parser.dart';

class VoiceOfficeMealDraft {
  final int totalMeals;
  final double mealRate;
  final double khalaBill;
  final double amountPaid;
  final String paidBy;
  final bool isBazar;
  final String note;

  const VoiceOfficeMealDraft({
    required this.totalMeals,
    required this.mealRate,
    required this.khalaBill,
    required this.amountPaid,
    required this.paidBy,
    this.isBazar = false,
    this.note = '',
  });

  double get totalCost => (totalMeals * mealRate) + khalaBill;
  double get outstanding => amountPaid < totalCost ? totalCost - amountPaid : 0.0;
  double get advance => amountPaid > totalCost ? amountPaid - totalCost : 0.0;

  VoiceOfficeMealDraft copyWith({
    int? totalMeals,
    double? mealRate,
    double? khalaBill,
    double? amountPaid,
    String? paidBy,
    bool? isBazar,
    String? note,
  }) =>
      VoiceOfficeMealDraft(
        totalMeals: totalMeals ?? this.totalMeals,
        mealRate: mealRate ?? this.mealRate,
        khalaBill: khalaBill ?? this.khalaBill,
        amountPaid: amountPaid ?? this.amountPaid,
        paidBy: paidBy ?? this.paidBy,
        isBazar: isBazar ?? this.isBazar,
        note: note ?? this.note,
      );
}

class VoiceOfficeMealParser {
  static String _normDigits(String s) {
    const bn = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    var out = s;
    for (int i = 0; i < bn.length; i++) {
      out = out.replaceAll(bn[i], '$i');
    }
    return out;
  }

  static bool isOfficeSnackPhrase(String rawText) {
    final l = rawText.toLowerCase();
    final hasOffice = l.contains('অফিস') || l.contains('office');
    if (!hasOffice || isOfficeMealPhrase(rawText)) return false;
    const snackWords = [
      'নাস্তা', 'চা', 'কফি', 'ঝুরি', 'চানাচুর', 'মুড়ি', 'মুড়ি', 'সিঙ্গারা', 'সিঙ্গাড়া',
      'সমুচা', 'বিস্কুট', 'কেক', 'পিঠা', 'শরবত', 'জুস', 'স্ন্যাকস', 'snacks', 'tea', 'coffee',
      'ছোলা', 'বুট', 'ছানা', 'মিষ্টি', 'খেয়েছি', 'খেয়েছি', 'ফুচকা', 'চটপটি', 'হালিম', 'রোল', 'পুরি', 'পরোটা',
    ];
    return snackWords.any(l.contains);
  }

  static bool isOfficeMealPhrase(String rawText) {
    final l = rawText.toLowerCase();
    return l.contains('অফিস মিল') ||
        l.contains('অফিসের মিল') ||
        l.contains('মিল রেট') ||
        l.contains('মিল খেয়েছি') ||
        l.contains('মিল খেয়েছি') ||
        l.contains('খালার বিল') ||
        l.contains('বুয়ার বিল') ||
        l.contains('বুয়ার বিল') ||
        l.contains('বুয়া বিল') ||
        l.contains('বুয়া বিল') ||
        l.contains('খালা বিল') ||
        l.contains('office meal') ||
        l.contains('khala bill') ||
        ((l.contains('অফিস') || l.contains('office')) && (l.contains('খালা') || l.contains('বুয়া') || l.contains('বুয়া')));
  }

  static VoiceOfficeMealDraft? tryParse(String rawText, double fallbackAmount) {
    if (!isOfficeMealPhrase(rawText)) return null;
    final norm = _normDigits(rawText.replaceAll(',', '')).toLowerCase();

    final mealsMatch = RegExp(r'(\d+)\s*(?:টা|টি|পিস)?\s*(?:মিল|meal)').firstMatch(norm);
    final totalMeals = mealsMatch != null ? (int.tryParse(mealsMatch.group(1)!) ?? 0) : 0;

    final rateMatch = RegExp(r'(?:মিল\s*রেট|রেট|rate)\s*(?:৳)?\s*(\d+(?:\.\d+)?)').firstMatch(norm) ??
        RegExp(r'(\d+(?:\.\d+)?)\s*(?:টাকা|tk)?\s*(?:করে|রেট|প্রতি\s*মিল)').firstMatch(norm);
    final mealRate = rateMatch != null ? (double.tryParse(rateMatch.group(1)!) ?? 0.0) : 0.0;

    final khalaMatch = RegExp(r'(?:খালার\s*বিল|খালা\s*বিল|খালাকে|খালা|বুয়ার\s*বিল|বুয়ার\s*বিল|বুয়া|বুয়া|khala\s*bill)[^\d]{0,12}(\d+(?:\.\d+)?)').firstMatch(norm);
    final hasKhalaMention = norm.contains('খালা') || norm.contains('বুয়া') || norm.contains('বুয়া') || norm.contains('khala');
    final hasBuyOrBazar = norm.contains('বাজার') ||
        norm.contains('bazar') ||
        norm.contains('কিনেছি') ||
        norm.contains('কিনেছিলাম') ||
        norm.contains('কিনলাম') ||
        norm.contains('নিলাম') ||
        norm.contains('নিয়েছি') ||
        norm.contains('নিয়েছি') ||
        norm.contains('নিয়েছিলাম') ||
        norm.contains('নিয়েছিলাম');
    final isBazar = totalMeals == 0 && mealRate == 0 && !hasKhalaMention && hasBuyOrBazar;
    final khalaBill = isBazar ? 0.0 : (khalaMatch != null ? (double.tryParse(khalaMatch.group(1)!) ?? 500.0) : 500.0);

    String bazarNote = '';
    if (isBazar) {
      final itemMatch = RegExp(
        r'(?:মিলের\s*জন্য|মিল\s*জন্য|মিলে)\s+(.+?)\s+(?:কিনেছি|কিনেছিলাম|কিনলাম|নিলাম|নিয়েছি|নিয়েছি|নিয়েছিলাম|নিয়েছিলাম)',
      ).firstMatch(rawText.trim());
      if (itemMatch != null) {
        bazarNote = itemMatch.group(1)!.trim();
      }
    }

    final paidMatch = RegExp(r'(\d+(?:\.\d+)?)\s*(?:টাকা|tk)?\s*(?:জমা|দিয়েছি|দিয়েছি|দিলাম|পে\s*করেছি|paid|বাজার|লেগেছে)').firstMatch(norm);
    final amountPaid = paidMatch != null
        ? (double.tryParse(paidMatch.group(1)!) ?? fallbackAmount)
        : (fallbackAmount > 0 ? fallbackAmount : 0.0);

    String paidBy = VoiceTransportParser.detectCreditCardAccount(rawText) ?? AppConstants.accountMansurPocket;
    if (paidBy == AppConstants.accountMansurPocket) {
      if (norm.contains('পূবালী') || norm.contains('পুবালি') || norm.contains('pubali')) {
        paidBy = AppConstants.accountPubaliBank;
      } else if (norm.contains('বিকাশ') || norm.contains('bkash')) {
        paidBy = AppConstants.accountBkash;
      } else if (norm.contains('নগদ') || norm.contains('nagad')) {
        paidBy = AppConstants.accountNagad;
      } else if (norm.contains('রকেট') || norm.contains('rocket')) {
        paidBy = AppConstants.accountRocket;
      }
    }

    return VoiceOfficeMealDraft(
      totalMeals: totalMeals,
      mealRate: mealRate,
      khalaBill: khalaBill,
      amountPaid: amountPaid,
      paidBy: paidBy,
      isBazar: isBazar,
      note: bazarNote,
    );
  }
}
