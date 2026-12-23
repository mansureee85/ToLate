import '../../../app/constants/app_constants.dart';
import '../../../shared/enums/transaction_type.dart';
import 'voice_loan_date_parser.dart';
import 'voice_loan_parser.dart';
import 'voice_parsed_result.dart';

class VoiceCardBenefitParser {
  static const _rewardWords = [
    'রিওয়ার্ড', 'রিওয়ার্ড', 'পয়েন্ট', 'পয়েন্ট', 'reward', 'points', 'point', 'cashback', 'ক্যাশব্যাক',
  ];

  static const _chargeWords = [
    'সার্ভিস চার্জ', 'অ্যানুয়াল ফি', 'অ্যানুয়াল ফি', 'বাৎসরিক চার্জ', 'বার্ষিক চার্জ',
    'এসএমএস চার্জ', 'আবগারি শুল্ক', 'কার্ড চার্জ', 'কার্ডের চার্জ',
    'service charge', 'annual fee', 'sms charge', 'excise duty', 'late fee',
  ];

  static String _detectCard(String rawText) {
    final lower = rawText.toLowerCase();
    if (lower.contains('মেঘনা') || lower.contains('মেগনা') || lower.contains('meghna')) {
      return AppConstants.cardMeghna;
    }
    return AppConstants.cardBrac;
  }

  static VoiceParsedResult? tryParse({required String rawText, required DateTime date}) {
    final lower = rawText.toLowerCase();
    final isReward = _rewardWords.any(lower.contains);
    final isCharge = _chargeWords.any(lower.contains);
    if (!isReward && !isCharge) return null;

    final cardMentioned = lower.contains('কার্ড') || lower.contains('card') ||
        lower.contains('ব্র্যাক') || lower.contains('ব্রাক') || lower.contains('brac') ||
        lower.contains('মেঘনা') || lower.contains('meghna') || isReward;
    if (!cardMentioned) return null;

    final cardName = _detectCard(rawText);
    final parsedDate = VoiceLoanDateParser.extractDateInClause(rawText, now: date) ?? date;
    final amount = VoiceLoanParser.extractAmountWithUnits(rawText);

    if (isReward) {
      return VoiceParsedResult(
        transactionType: TransactionType.creditCardPayment,
        amount: amount,
        forWhom: 'Family',
        category: 'Credit Card Reward',
        subcategory: 'Reward Points',
        item: cardName,
        paidBy: 'Reward Points',
        receivedTo: cardName,
        date: parsedDate,
        rawSpokenText: rawText,
        detectedReason: 'ক্রেডিট কার্ড রিওয়ার্ড পয়েন্ট শনাক্ত হয়েছে ($cardName)',
      );
    }

    return VoiceParsedResult(
      transactionType: TransactionType.creditCardPurchase,
      amount: amount,
      forWhom: 'Family',
      category: 'Credit Card Charge',
      subcategory: 'Service Charge',
      item: 'Bank Service Charge ($cardName)',
      paidBy: cardName,
      date: parsedDate,
      rawSpokenText: rawText,
      detectedReason: 'ক্রেডিট কার্ড ব্যাংক চার্জ শনাক্ত হয়েছে ($cardName)',
    );
  }
}
