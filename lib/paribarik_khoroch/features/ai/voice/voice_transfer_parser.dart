import '../../../app/constants/app_constants.dart';
import '../../../shared/enums/transaction_type.dart';
import 'voice_loan_parser.dart';

class VoiceTransferParsed {
  final TransactionType type;
  final double amount;
  final String fromAccount;
  final String toAccount;

  const VoiceTransferParsed({
    required this.type,
    required this.amount,
    required this.fromAccount,
    required this.toAccount,
  });
}

class VoiceTransferParser {
  static const _withdrawalWords = [
    'বুথ', 'এটিএম', 'atm', 'withdraw', 'উত্তোলন',
    'উঠালাম', 'উঠাইছি', 'উঠিয়েছি', 'উঠিয়েছি', 'তুললাম', 'তুলেছি',
  ];

  static const _transferWords = ['ট্রান্সফার', 'transfer', 'জমা দিলাম', 'জমা করলাম', 'deposit'];

  static bool isWithdrawalOrTransfer(String rawText) {
    final lower = rawText.toLowerCase();
    if (VoiceLoanParser.isLoanIntent(rawText)) return false;
    // Never treat "পেট্রোল উঠালাম / তেল উঠালাম / মোবিল উঠালাম / ফসল তুললাম" as ATM withdrawal!
    const nonCashGoods = [
      'পেট্রোল', 'অকটেন', 'ডিজেল', 'তেল', 'মোবিল', 'ফুয়েল', 'ফুয়েল',
      'বাইক', 'petrol', 'octane', 'fuel', 'mobil', 'ফসল', 'সবজি', 'মাছ', 'ধান',
    ];
    final isGoodsPickup = nonCashGoods.any(lower.contains) &&
        !lower.contains('বুথ') &&
        !lower.contains('এটিএম') &&
        !lower.contains('atm') &&
        !lower.contains('ব্যাংক') &&
        !lower.contains('পূবালী');
    if (isGoodsPickup) return false;

    if (_withdrawalWords.any(lower.contains)) return true;
    if (_transferWords.any(lower.contains)) return true;
    final gaveToSarmin = (lower.contains('সারমিনকে') || lower.contains('শারমিনকে')) &&
        (lower.contains('দিলাম') ||
            lower.contains('দিয়েছি') ||
            lower.contains('দিয়েছি') ||
            lower.contains('দিয়েছে') ||
            lower.contains('দিয়েছে') ||
            lower.contains('দেওয়া') ||
            lower.contains('দেওয়া') ||
            lower.contains('পাঠালাম') ||
            lower.contains('পাঠিয়েছি') ||
            lower.contains('পাঠিয়েছি')) &&
        !lower.contains('ওষুধ') &&
        !lower.contains('কিন');
    return gaveToSarmin;
  }

  static VoiceTransferParsed? tryParse(String rawText) {
    if (!isWithdrawalOrTransfer(rawText)) return null;
    final lower = rawText.toLowerCase();
    final amount = VoiceLoanParser.extractAmountWithUnits(rawText);

    if (_withdrawalWords.any(lower.contains)) {
      final toSarmin = lower.contains('সারমিন') || lower.contains('শারমিন') || lower.contains('sarmin');
      return VoiceTransferParsed(
        type: TransactionType.withdrawal,
        amount: amount,
        fromAccount: AppConstants.accountPubaliBank,
        toAccount: toSarmin ? AppConstants.accountSarminMoney : AppConstants.accountMansurPocket,
      );
    }

    if (lower.contains('জমা') || lower.contains('deposit')) {
      return VoiceTransferParsed(
        type: TransactionType.transfer,
        amount: amount,
        fromAccount: AppConstants.accountMansurPocket,
        toAccount: AppConstants.accountPubaliBank,
      );
    }

    final fromBank = lower.contains('পূবালী') || lower.contains('পুবালি') || lower.contains('pubali') || lower.contains('ব্যাংক');
    final toSarmin = lower.contains('সারমিন') || lower.contains('শারমিন') || lower.contains('sarmin');
    final hasBkash = lower.contains('বিকাশ') || lower.contains('bkash');
    final hasNagad = lower.contains('নগদে') || lower.contains('নগদ থেকে') || lower.contains('নগদ অ্যাকাউন্ট') || lower.contains('nagad');
    final hasRocket = lower.contains('রকেট') || lower.contains('rocket');

    String? mfsAccount;
    if (hasBkash) {
      mfsAccount = AppConstants.accountBkash;
    } else if (hasNagad) {
      mfsAccount = AppConstants.accountNagad;
    } else if (hasRocket) {
      mfsAccount = AppConstants.accountRocket;
    }

    return VoiceTransferParsed(
      type: TransactionType.transfer,
      amount: amount,
      fromAccount: fromBank ? AppConstants.accountPubaliBank : AppConstants.accountMansurPocket,
      toAccount: mfsAccount ??
          (toSarmin
              ? AppConstants.accountSarminMoney
              : (fromBank ? AppConstants.accountMansurPocket : AppConstants.accountPubaliBank)),
    );
  }
}
