import '../../../app/constants/app_constants.dart';
import '../../../shared/enums/transaction_type.dart';
import 'voice_bank_loan_parser.dart';
import 'voice_loan_date_parser.dart';
import 'voice_office_refund_parser.dart';
import 'voice_parsed_result.dart';

class VoiceLoanParser {
  static const String noBalanceImpactOption = 'আগে নেওয়া / ব্যালেন্সে যোগ হবে না';
  static const List<String> loanTypes = ['Bank Loan', 'Credit Card EMI', 'Credit Card Loan', 'Personal Debt'];

  static const _loanWords = ['লোন', 'ঋণ', 'ধার', 'loan', 'debt', 'কিস্তি', 'ইনস্টলমেন্ট', 'emi', 'installment', 'দেনা'];
  static const _repayWords = [
    'কিস্তি', 'শোধ', 'পরিশোধ', 'কেটে', 'কাটো', 'কাটুন', 'দিলাম', 'জমা',
    'বিল দাও', 'বিল দিলাম', 'বিল পে', 'পে করলাম', 'পে করেছি', 'দিয়ে দিলাম', 'দিয়ে দিলাম',
    'দিয়ে দিয়েছি', 'দিয়ে দিয়েছি', 'emi', 'installment', 'repay', 'paid', 'pay', 'settle', 'deduct',
  ];

  static bool isPersonalDebtPhrase(String rawText) {
    final lower = rawText.toLowerCase();
    return (lower.contains('আমার কাছে') && (lower.contains('পাবে') || lower.contains('পায়') || lower.contains('পায়') || lower.contains('পাওনা'))) ||
        lower.contains('দাম পাবে') ||
        lower.contains('টাকা পাবে') ||
        lower.contains('পাবে সে') ||
        lower.contains('সে পাবে') ||
        lower.contains('উনি পাবে') ||
        lower.contains('তিনি পাবেন') ||
        lower.contains('দিতে হবে') ||
        lower.contains('দেনা আছি') ||
        lower.contains('দেনা আছে') ||
        lower.contains('বাকি আছে') ||
        lower.contains('বাকি রয়েছে') ||
        lower.contains('বাকি রয়েছে') ||
        lower.contains('বকেয়া আছে') ||
        lower.contains('বকেয়া আছে') ||
        lower.contains('বাকি রইলো') ||
        lower.contains('বাকি রইল');
  }

  static bool isReceivablePhrase(String rawText) {
    final lower = rawText.toLowerCase();
    if (isPersonalDebtPhrase(rawText)) return false;
    return (lower.contains('কাছে') && (lower.contains('পাবো') || lower.contains('পাব') || lower.contains('পাই') || lower.contains('পাওনা'))) ||
        lower.contains('ধার দিয়েছি') ||
        lower.contains('ধার দিয়েছি') ||
        lower.contains('ধার দিলাম') ||
        lower.contains('লোন দিয়েছি') ||
        lower.contains('লোন দিয়েছি');
  }

  static bool isCreditCardCashAdvancePhrase(String rawText) {
    if (!isCreditCardLoan(rawText)) return false;
    final lower = rawText.toLowerCase();
    const explicitCashWords = [
      'নগদ', 'নগদে', 'ক্যাশ', 'cash', 'তুলেছি', 'তুলেছিলাম',
      'nagod', 'nogod', 'tulechi', 'tulechilam', 'withdraw',
    ];
    if (explicitCashWords.any(lower.contains)) return true;

    final paidWithCard = RegExp(r'(?:কার্ড|card)\s*(?:দিয়ে|দিয়ে|diye)').hasMatch(lower) ||
        lower.contains('পে করেছি') ||
        lower.contains('পে করলাম') ||
        lower.contains('কিনেছি') ||
        lower.contains('কিনেছিলাম');
    if (paidWithCard) return false;

    final fromCard = RegExp(r'(?:কার্ড|card)\s*(?:থেকে|theke)').hasMatch(lower);
    const takeWords = ['নিয়েছি', 'নিয়েছিলাম', 'নিয়েছি', 'নিয়েছিলাম', 'niyechi', 'niyechilam'];
    return fromCard && takeWords.any(lower.contains);
  }

  static bool isReceivableRepaymentPhrase(String rawText) {
    if (VoiceOfficeRefundParser.isOfficeRefundPhrase(rawText)) return false;
    final lower = rawText.toLowerCase();
    final hasNewLoan = lower.contains('ধার দিয়েছি') || lower.contains('ধার দিয়েছি') ||
        lower.contains('ধার দিলাম') || lower.contains('ধার নিয়েছি') || lower.contains('ধার নিয়েছি') ||
        lower.contains('লোন নিয়েছি') || lower.contains('লোন নিয়েছি') || lower.contains('লোন দিয়েছি');
    if (hasNewLoan) return false;
    return lower.contains('ফেরত দিয়েছে') || lower.contains('ফেরত দিয়েছে') ||
        lower.contains('ফেরত দিল') || lower.contains('ফেরত পেলাম') ||
        lower.contains('ফেরত পেয়েছি') || lower.contains('ফেরত পেয়েছি') ||
        (lower.contains('পাওনা') && (lower.contains('পেয়েছি') || lower.contains('পেয়েছি') || lower.contains('পেলাম') || lower.contains('দিয়েছে') || lower.contains('দিয়েছে')));
  }

  static bool isLoanIntent(String rawText) {
    final lower = rawText.toLowerCase();
    return isPersonalDebtPhrase(rawText) ||
        isReceivablePhrase(rawText) ||
        isReceivableRepaymentPhrase(rawText) ||
        isCreditCardCashAdvancePhrase(rawText) ||
        _loanWords.any(lower.contains);
  }

  static String extractPersonName(String rawText) {
    const fillers = {'আমার', 'বন্ধু', 'ভাই', 'বোন', 'মামা', 'চাচা', 'খালা', 'ফুফু', 'দোস্ত', 'আঙ্কেল', 'আমি'};
    final beforeMyNear = RegExp(r'^(.+?)\s+আমার কাছে').firstMatch(rawText.trim());
    if (beforeMyNear != null) {
      final cleanedPhrase = beforeMyNear
          .group(1)!
          .replaceAll(
            RegExp(
              r'(?:দেড়|দেড়|আড়াই|আড়াই|সাড়ে\s*\S+|[\d০-৯]+(?:\.[\d০-৯]+)?)\s*(?:লাখ|লক্ষ|হাজার|শো|শ|টাকা|৳).*$',
              caseSensitive: false,
            ),
            '',
          )
          .trim();
      final words = cleanedPhrase.split(RegExp(r'\s+')).where((w) => w.isNotEmpty && !fillers.contains(w)).toList();
      if (words.isNotEmpty) return words.join(' ');
    }
    final jePabe = RegExp(r'^(?:আমার\s+)?(.+?)\s+যে\s+.*?(?:পাবে|পায়|পায়|পাওনা)').firstMatch(rawText.trim());
    if (jePabe != null) {
      final words = jePabe.group(1)!.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty && !fillers.contains(w)).toList();
      if (words.isNotEmpty) return words.join(' ');
    }
    final fromNear = RegExp(r'(?:আমার\s+)?([^\s]+?)(?:ের|র)\s+কাছ\s+থেকে').firstMatch(rawText.trim());
    if (fromNear != null) {
      final name = fromNear.group(1)!.trim();
      if (name.isNotEmpty && !fillers.contains(name)) return name;
    }
    final beforeNear = RegExp(r'(?:আমি\s+)?([^\s]+)\s+কাছে').firstMatch(rawText.trim());
    if (beforeNear != null) {
      var name = beforeNear.group(1)!.trim();
      if (name.endsWith('ের')) name = name.substring(0, name.length - 2);
      if (name.isNotEmpty && name != 'আমার') return name;
    }
    final shopMatch = RegExp(r'([^\s]+(?:ের|র)\s+দোকান)').firstMatch(rawText.trim());
    if (shopMatch != null) {
      return shopMatch.group(1)!.trim();
    }
    final beforeKe = RegExp(r'([^\s]+)কে\s+.*(?:ধার|দিতে হবে|লোন)').firstMatch(rawText.trim());
    if (beforeKe != null) {
      final name = beforeKe.group(1)!.trim();
      if (name.isNotEmpty) return name;
    }
    return '';
  }

  static bool isRepaymentIntent(String rawText) {
    final lower = rawText.toLowerCase();
    return _repayWords.any(lower.contains);
  }

  static bool isCreditCardLoan(String rawText) {
    final lower = rawText.toLowerCase();
    return lower.contains('ক্রেডিট') || lower.contains('কার্ড') || lower.contains('credit') || lower.contains('card');
  }

  static double extractRepaymentAmount(String rawText) {
    final partialClause = RegExp(
      r'(?:(?:সেটার|এর|তার|ওটার)\s*(?:মধ্যে|থেকে)|আংশিক|কিস্তি(?:\s*হিসেবে)?|আজকে|এখন)\s*(.{1,45}?)(?:পে\s*করলাম|পে\s*করেছি|শোধ|পরিশোধ|দিলাম|দিয়েছি|দিয়েছি|পাঠালাম|পাঠিয়েছি|ফেরত\s*দিলাম)',
      caseSensitive: false,
    ).firstMatch(rawText);
    if (partialClause != null) {
      final amt = extractAmountWithUnits(partialClause.group(1)!);
      if (amt > 0) return amt;
    }
    final directBeforeVerb = RegExp(
      r'((?:দেড়|দেড়|আড়াই|আড়াই|[\d০-৯]+(?:\.[\d০-৯]+)?)\s*(?:লাখ|লক্ষ|হাজার|শো|শ)?\s*(?:টাকা|৳)?)\s*(?:পে\s*করলাম|পে\s*করেছি|শোধ|পরিশোধ|দিলাম|দিয়েছি|দিয়েছি|পাঠালাম|পাঠিয়েছি|ফেরত\s*দিলাম)',
      caseSensitive: false,
    ).firstMatch(rawText);
    if (directBeforeVerb != null) {
      final amt = extractAmountWithUnits(directBeforeVerb.group(1)!);
      if (amt > 0) return amt;
    }
    return 0;
  }

  static double extractAmountWithUnits(String rawText) {
    final stripped = VoiceLoanDateParser.stripDateTokens(rawText);
    final normalized = _normalizeBnDigits(stripped).replaceAll(RegExp(r'(?<=\d),(?=\d)'), '');
    if (RegExp(r'(?:দেড়|দেড়)\s*(?:লাখ|লক্ষ)').hasMatch(normalized)) return 150000;
    if (RegExp(r'(?:আড়াই|আড়াই)\s*(?:লাখ|লক্ষ)').hasMatch(normalized)) return 250000;
    if (RegExp(r'(?:দেড়|দেড়)\s*হাজার').hasMatch(normalized)) return 1500;
    if (RegExp(r'(?:আড়াই|আড়াই)\s*হাজার').hasMatch(normalized)) return 2500;
    final lakhMatch = RegExp(r'(\d+(?:\.\d+)?)\s*(?:লাখ|লক্ষ|lakh|lac)', caseSensitive: false).firstMatch(normalized);
    if (lakhMatch != null) return (double.tryParse(lakhMatch.group(1)!) ?? 0) * 100000;
    final thousandMatch = RegExp(r'(\d+(?:\.\d+)?)\s*(?:হাজার|thousand|k\b)', caseSensitive: false).firstMatch(normalized);
    if (thousandMatch != null) return (double.tryParse(thousandMatch.group(1)!) ?? 0) * 1000;
    final numMatch = RegExp(r'\b\d+(?:\.\d{1,2})?\b').firstMatch(normalized);
    return numMatch != null ? (double.tryParse(numMatch.group(0)!) ?? 0) : 0;
  }

  static ({double cashAdvance, double purchase}) extractCardDueSplit(String rawText) {
    final normalized = _normalizeBnDigits(rawText).replaceAll(RegExp(r'(?<=\d),(?=\d)'), '');
    final matches = RegExp(r'(\d+(?:\.\d+)?)\s*(লাখ|লক্ষ|lakh|lac|হাজার|thousand|k\b)?', caseSensitive: false)
        .allMatches(normalized)
        .toList();
    if (matches.length < 2) {
      return (cashAdvance: extractAmountWithUnits(rawText), purchase: 0.0);
    }
    double parseMatch(RegExpMatch m) {
      final base = double.tryParse(m.group(1)!) ?? 0;
      final unit = (m.group(2) ?? '').toLowerCase();
      if (unit == 'লাখ' || unit == 'লক্ষ' || unit == 'lakh' || unit == 'lac') return base * 100000;
      if (unit == 'হাজার' || unit == 'thousand' || unit == 'k') return base * 1000;
      return base;
    }

    const purchaseWords = [
      'বাজার', 'কেনাকাটা', 'কিনেছি', 'কিনেছিলাম', 'খরচ', 'purchase', 'shopping', 'buy',
      'bazar', 'kenakata', 'kinechi', 'kinechilam', 'khoroch', 'jinis',
    ];
    double cash = 0;
    double purchase = 0;
    for (final m in matches) {
      final val = parseMatch(m);
      if (val <= 0) continue;
      final start = (m.start - 25).clamp(0, normalized.length);
      final end = (m.end + 25).clamp(0, normalized.length);
      final ctx = normalized.substring(start, end).toLowerCase();
      final isPurchaseCtx = purchaseWords.any(ctx.contains) &&
          !ctx.contains('নগদ') && !ctx.contains('ক্যাশ') && !ctx.contains('লোন') &&
          !ctx.contains('nagod') && !ctx.contains('nogod') && !ctx.contains('cash');
      if (isPurchaseCtx && purchase == 0) {
        purchase = val;
      } else if (cash == 0) {
        cash = val;
      } else if (purchase == 0 && val != cash) {
        purchase = val;
      }
    }
    return (cashAdvance: cash, purchase: purchase);
  }

  static String detectLender(String rawText) {
    final lower = rawText.toLowerCase();
    final isCard = isCreditCardLoan(rawText);
    if (lower.contains('মেঘনা') || lower.contains('মেগনা') || lower.contains('meghna')) {
      return isCard ? 'Meghna Bank Credit Card' : 'Meghna Bank';
    }
    if (lower.contains('ব্র্যাক') || lower.contains('ব্রাক') || lower.contains('brac')) {
      return isCard ? 'BRAC Bank Credit Card' : 'BRAC Bank';
    }
    if (lower.contains('পূবালী') || lower.contains('পুবালি') || lower.contains('pubali')) {
      return isCard ? 'Pubali Bank Credit Card' : 'Pubali Bank';
    }
    if (lower.contains('সোনালী') || lower.contains('sonali')) return 'Sonali Bank';
    if (lower.contains('ইসলামী') || lower.contains('islami')) return 'Islami Bank';
    if (lower.contains('সিটি') || lower.contains('city')) return 'City Bank';
    if (isCard) return 'Credit Card';
    if (lower.contains('bank') || lower.contains('ব্যাংক')) return 'Bank Loan';
    final person = extractPersonName(rawText);
    if (person.isNotEmpty) return person;
    return 'Personal Loan';
  }

  static String detectLoanType(String rawText, String lender) {
    if (isCreditCardLoan(rawText) || lender.contains('Card')) return 'Credit Card Loan';
    if (lender.contains('Bank')) return 'Bank Loan';
    return 'Personal Debt';
  }

  static String detectPaidBy(String rawText) {
    final lower = rawText.toLowerCase();
    if (lower.contains('পূবালী') || lower.contains('পুবালি') || lower.contains('pubali')) {
      return AppConstants.accountPubaliBank;
    }
    if (lower.contains('শারমিন') || lower.contains('সারমিন') || lower.contains('sarmin')) {
      return AppConstants.accountSarminMoney;
    }
    if (lower.contains('পকেট') || lower.contains('ক্যাশ') || lower.contains('pocket') || lower.contains('cash')) {
      return AppConstants.accountMansurPocket;
    }
    return AppConstants.accountPubaliBank;
  }

  static VoiceParsedResult? tryParse({required String rawText, required DateTime date}) {
    if (!isLoanIntent(rawText)) return null;
    final partialInfo = VoiceLoanDateParser.parseLoanAndPartial(rawText);
    final effectiveDate = partialInfo.loanDate ?? date;
    final amount = partialInfo.loanAmount > 0 ? partialInfo.loanAmount : extractAmountWithUnits(rawText);

    if (isReceivableRepaymentPhrase(rawText)) {
      final person = extractPersonName(rawText);
      final name = person.isNotEmpty ? person : 'Person';
      return VoiceParsedResult(
        transactionType: TransactionType.loanReceived,
        amount: amount,
        forWhom: 'Family',
        category: 'Loan Received',
        subcategory: 'Receivable Repayment',
        item: name,
        paidBy: name,
        receivedTo: detectPaidBy(rawText),
        date: effectiveDate,
        rawSpokenText: rawText,
        detectedReason: 'পাওনা টাকা ফেরত পাওয়া শনাক্ত হয়েছে ($name)',
      );
    }

    if (isReceivablePhrase(rawText)) {
      final person = extractPersonName(rawText);
      final name = person.isNotEmpty ? person : 'Person';
      return VoiceParsedResult(
        transactionType: TransactionType.loanGiven,
        amount: amount,
        forWhom: 'Family',
        category: 'Receivable',
        subcategory: 'Money Lent',
        item: name,
        paidBy: noBalanceImpactOption,
        receivedTo: noBalanceImpactOption,
        date: effectiveDate,
        rawSpokenText: rawText,
        detectedReason: 'পাওনা শনাক্ত হয়েছে — Receivables ঘরে যুক্ত হবে ($name)',
      );
    }

    if (isPersonalDebtPhrase(rawText)) {
      final person = extractPersonName(rawText);
      final lender = person.isNotEmpty ? person : detectLender(rawText);
      if (isRepaymentIntent(rawText)) {
        final paidFrom = detectPaidBy(rawText);
        final repayAmt = extractRepaymentAmount(rawText);
        final finalAmt = repayAmt > 0 ? repayAmt : amount;
        return VoiceParsedResult(
          transactionType: TransactionType.loanRepayment,
          amount: finalAmt,
          forWhom: 'Family',
          category: 'Loan Repayment',
          subcategory: 'Personal Debt',
          item: lender,
          paidBy: paidFrom,
          receivedTo: lender,
          date: effectiveDate,
          rawSpokenText: rawText,
          detectedReason: 'ঋণ পরিশোধ শনাক্ত হয়েছে ($lender • $paidFrom থেকে)',
        );
      }
      return VoiceParsedResult(
        transactionType: TransactionType.loanTaken,
        amount: amount,
        forWhom: 'Family',
        category: 'Personal Debt',
        subcategory: 'New Loan',
        item: lender,
        paidBy: noBalanceImpactOption,
        receivedTo: noBalanceImpactOption,
        date: effectiveDate,
        rawSpokenText: rawText,
        detectedReason: 'ব্যক্তিগত দেনা শনাক্ত হয়েছে — লোনের ঘরে যুক্ত হবে ($lender)',
      );
    }

    final bankParsed = VoiceBankLoanParser.parse(rawText);
    final isNewBankLoanWithEmi = bankParsed.hasEmiData &&
        (bankParsed.principalAmount > 0 ||
            rawText.contains('নিয়েছি') ||
            rawText.contains('নিয়েছি') ||
            rawText.contains('নিয়েছিলাম') ||
            rawText.contains('নিয়েছিলাম'));
    final isRepayment = !isNewBankLoanWithEmi && partialInfo.partialAmount == 0 && isRepaymentIntent(rawText);
    final lender = detectLender(rawText);
    final loanType = bankParsed.isCreditCardEmi ? 'Credit Card EMI' : detectLoanType(rawText, lender);

    final isCardRepay = isRepayment && isCreditCardLoan(rawText);
    final txType = isCardRepay
        ? TransactionType.creditCardPayment
        : (isRepayment ? TransactionType.loanRepayment : TransactionType.loanTaken);
    final finalAmount = (isNewBankLoanWithEmi && bankParsed.principalAmount > 0) ? bankParsed.principalAmount : amount;
    final finalDate = (isNewBankLoanWithEmi && bankParsed.firstInstallmentDate != null)
        ? bankParsed.firstInstallmentDate!
        : effectiveDate;

    final isPastLoan = partialInfo.loanDate != null ||
        rawText.contains('আগে') ||
        rawText.contains('আগের') ||
        rawText.contains('নিয়েছিলাম') ||
        rawText.contains('নিয়েছিলাম');
    String defaultFreshAccount() {
      final l = rawText.toLowerCase();
      if (l.contains('পূবালী') || l.contains('পুবালি') || l.contains('pubali')) return AppConstants.accountPubaliBank;
      if (l.contains('বিকাশ') || l.contains('bkash')) return AppConstants.accountBkash;
      if (l.contains('নগদ') || l.contains('nagad')) return AppConstants.accountNagad;
      if (l.contains('রকেট') || l.contains('rocket')) return AppConstants.accountRocket;
      if (l.contains('শারমিন') || l.contains('সারমিন') || l.contains('sarmin')) return AppConstants.accountSarminMoney;
      return AppConstants.accountMansurPocket;
    }
    final newLoanTarget = isPastLoan ? noBalanceImpactOption : defaultFreshAccount();

    return VoiceParsedResult(
      transactionType: txType,
      amount: finalAmount,
      forWhom: 'Family',
      category: isCardRepay
          ? 'Credit Card Payment'
          : (isRepayment ? 'Loan Repayment' : loanType),
      subcategory: isCardRepay
          ? 'Card Bill Payment'
          : (isRepayment ? 'Loan Installment' : 'New Loan'),
      item: lender,
      paidBy: isRepayment ? detectPaidBy(rawText) : newLoanTarget,
      receivedTo: isRepayment ? null : newLoanTarget,
      date: finalDate,
      rawSpokenText: rawText,
      detectedReason: isCardRepay
          ? 'ক্রেডিট কার্ড বিল/লোন পরিশোধ শনাক্ত হয়েছে ($lender)'
          : (isRepayment
              ? 'লোনের কিস্তি পরিশোধ শনাক্ত হয়েছে ($lender)'
              : 'নতুন লোন শনাক্ত হয়েছে — লোনের ঘরে যুক্ত হবে ($lender)'),
    );
  }

  static String _normalizeBnDigits(String input) {
    const bn = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    var out = input;
    for (int i = 0; i < bn.length; i++) {
      out = out.replaceAll(bn[i], '$i');
    }
    return out;
  }
}
