import '../../../app/constants/app_constants.dart';
import '../../office/domain/office_farming_calculator.dart';
import 'voice_quantity_parser.dart';
import 'voice_transport_parser.dart';

class VoiceFarmingDraft {
  final String cropName;
  final bool isHarvest;
  final double amount;
  final double? quantity;
  final String unit;
  final String expenseType;
  final String customExpenseType;
  final String paidBy;
  final String note;

  const VoiceFarmingDraft({
    required this.cropName,
    required this.isHarvest,
    required this.amount,
    this.quantity,
    required this.unit,
    required this.expenseType,
    this.customExpenseType = '',
    required this.paidBy,
    required this.note,
  });

  VoiceFarmingDraft copyWith({
    String? cropName,
    bool? isHarvest,
    double? amount,
    double? quantity,
    String? unit,
    String? expenseType,
    String? customExpenseType,
    String? paidBy,
    String? note,
  }) =>
      VoiceFarmingDraft(
        cropName: cropName ?? this.cropName,
        isHarvest: isHarvest ?? this.isHarvest,
        amount: amount ?? this.amount,
        quantity: quantity ?? this.quantity,
        unit: unit ?? this.unit,
        expenseType: expenseType ?? this.expenseType,
        customExpenseType: customExpenseType ?? this.customExpenseType,
        paidBy: paidBy ?? this.paidBy,
        note: note ?? this.note,
      );
}

class VoiceFarmingParser {
  static const Map<String, List<String>> _cropAliases = {
    'পেঁয়াজ': ['পেঁয়াজ', 'পেঁয়াজ', 'পিয়াজ', 'পিয়াজ', 'পেয়াজ', 'পেয়াজ', 'onion'],
    'রসুন': ['রসুন', 'garlic'],
    'আদা': ['আদা', 'ginger'],
    'ধনে': ['ধনে', 'ধনিয়া', 'ধনিয়া', 'coriander'],
    'গাজর': ['গাজর', 'carrot'],
    'বিট রুট': ['বিট রুট', 'বিটরুট', 'বিট', 'beetroot', 'beet'],
    'মরিচ': ['মরিচ', 'কাঁচা মরিচ', 'chili'],
    'টমেটো': ['টমেটো', 'tomato'],
    'আলু': ['আলু', 'potato'],
    'পালং শাক': ['পালং', 'spinach'],
    'লাল শাক': ['লাল শাক'],
    'লাউ': ['লাউ', 'gourd'],
    'বেগুন': ['বেগুন', 'brinjal'],
    'মুলা': ['মুলা', 'মূলা', 'radish'],
    'শসা': ['শসা', 'cucumber'],
    'শিম': ['শিম', 'সিম'],
    'কুমড়া': ['কুমড়া', 'কুমড়া', 'pumpkin'],
    'ফুলকপি': ['ফুলকপি', 'cauliflower'],
    'বাঁধাকপি': ['বাঁধাকপি', 'cabbage'],
  };

  static String? detectCrop(String rawText) {
    final l = rawText.toLowerCase();
    for (final e in _cropAliases.entries) {
      if (e.value.any(l.contains)) return e.key;
    }
    final m = RegExp(r'([^\s।,.!?]+?)(?:ের|র)\s+(?:বীজ|চারা|সার|কীটনাশক|সেচ|জমি|জমিতে|মজুরি|লেবার)').firstMatch(rawText);
    if (m != null) {
      final candidate = m.group(1)!.trim();
      if (candidate.length >= 2 && candidate != 'অফিস' && candidate != 'আমার' && candidate != 'জমি') {
        return candidate;
      }
    }
    return null;
  }

  static bool isFarmingPhrase(String rawText) {
    final l = rawText.toLowerCase();
    // Never hijack charity/donation or transport fare entries (e.g. "খেতুর পর্যন্ত রিক্সায় ভাড়া")
    if (l.contains('দান') || l.contains('ফকির') || l.contains('ভিক্ষা') || l.contains('সদকা') || l.contains('যাকাত')) {
      return false;
    }
    final isTransportFare = (l.contains('ভাড়া') || l.contains('ভাড়া') || l.contains('থেকে')) &&
        (l.contains('রিকশা') ||
            l.contains('রিক্সা') ||
            l.contains('অটো') ||
            l.contains('ভ্যান') ||
            l.contains('সিএনজি') ||
            l.contains('ট্রেন') ||
            l.contains('বাসে') ||
            l.contains('বাস '));
    if (isTransportFare) return false;

    const contextWords = [
      'জমি', 'জমিতে', 'কৃষি', 'বাগান', 'বাগানে',
      'বীজ', 'চারা', 'কীটনাশক', 'নিড়ানি', 'নিড়ানি', 'সেচ',
      'লাগিয়েছি', 'লাগিয়েছি', 'লাগাইছি', 'রোপণ', 'ফসল', 'ফলন', 'জমি থেকে',
      'গোবর', 'ইউরিয়া', 'ইউরিয়া', 'পটাশ', 'কম্পোস্ট', 'জৈব সার',
    ];
    final hasStandaloneSar = RegExp(r'(?:^|\s)সার(?:ের)?(?:\s|$|[।,.!?])').hasMatch(l);
    // Word-boundary check for খেত/ক্ষেত so place names like "খেতুর" NEVER trigger farming!
    final hasStandaloneKhet = RegExp(r'(?:^|\s)(?:খেত|ক্ষেত)(?:ে|ের)?(?:\s|$|[।,.!?])').hasMatch(l);
    final hasContext = hasStandaloneSar || hasStandaloneKhet || contextWords.any(l.contains);
    if (!hasContext) return false;
    // Exclude reimbursable office expenses or office flower/fruit ornamental garden unless a specific vegetable crop is named
    final isReimbursableOffice = l.contains('ফেরত') ||
        l.contains('অফিস দিবে') ||
        l.contains('অফিস দেবে') ||
        l.contains('রিমবার্স') ||
        l.contains('রিইম্বার্স') ||
        l.contains('reimburs');
    final isOrnamentalGarden = l.contains('ফুলের চারা') ||
        l.contains('ফুলের বাগান') ||
        l.contains('ফুল গাছ') ||
        l.contains('ফলজ বৃক্ষ') ||
        l.contains('ফলজ গাছ');
    if (detectCrop(rawText) == null && (isReimbursableOffice || isOrnamentalGarden)) {
      return false;
    }
    if (isOrnamentalGarden && detectCrop(rawText) == null) {
      return false;
    }
    return true;
  }

  static VoiceFarmingDraft? tryParse(String rawText, double fallbackAmount) {
    if (!isFarmingPhrase(rawText)) return null;
    final l = rawText.toLowerCase();
    final crop = detectCrop(rawText) ?? 'অফিস কৃষি';
    final isHarvest = l.contains('ফসল পে') ||
        l.contains('ফলন') ||
        l.contains('তুলেছি') ||
        l.contains('তুললাম') ||
        l.contains('উঠিয়েছি') ||
        l.contains('উঠিয়েছি') ||
        (l.contains('জমি থেকে') && (l.contains('পেয়েছি') || l.contains('পেয়েছি') || l.contains('পেলাম')));

    String expType = 'অন্যান্য';
    String customExp = '';
    final isBagOrAccessory = l.contains('ব্যাগ') || l.contains('বস্তা') || l.contains('দড়ি') || l.contains('দড়ি');
    if (l.contains('ব্যাগ')) {
      customExp = 'ব্যাগ';
    } else if (l.contains('বস্তা')) {
      customExp = 'বস্তা';
    } else if (l.contains('দড়ি') || l.contains('দড়ি')) {
      customExp = 'দড়ি';
    }
    if (!isBagOrAccessory && (l.contains('বীজ') || l.contains('চারা'))) expType = 'বীজ / চারা';
    if (RegExp(r'(?:^|\s)সার(?:ের)?(?:\s|$|[।,.!?])').hasMatch(l) ||
        l.contains('ইউরিয়া') ||
        l.contains('ইউরিয়া') ||
        l.contains('পটাশ') ||
        l.contains('গোবর') ||
        l.contains('ঘুটা') ||
        l.contains('কম্পোস্ট') ||
        l.contains('জৈব সার')) {
      expType = 'সার';
    }
    if (l.contains('মজুরি') ||
        l.contains('লেবার') ||
        l.contains('কামলা') ||
        l.contains('নিড়ানি') ||
        l.contains('নিড়ানি') ||
        l.contains('কোদাল') ||
        l.contains('কোপানো') ||
        l.contains('কোপাই') ||
        l.contains('শ্রমিক') ||
        l.contains('দিনমজুর') ||
        l.contains('হাজিরা') ||
        l.contains('মাটি কাটা') ||
        l.contains('কাজের লোক') ||
        l.contains('লোককে') ||
        l.contains('লাগানো') ||
        l.contains('রোপণ')) {
      expType = 'মজুরি / লেবার';
    }
    if (l.contains('কীটনাশক') || l.contains('বিষ') || l.contains('স্প্রে')) expType = 'কীটনাশক';
    if (l.contains('সেচ') || l.contains('পানি')) expType = 'সেচ / পানি';

    final isServiceType = !isHarvest && (expType == 'মজুরি / লেবার' || expType == 'সেচ / পানি' || expType == 'জমি প্রস্তুত');
    final q = isServiceType ? (quantity: null, unit: null) : VoiceQuantityParser.extract(rawText);
    String unit = q.unit ?? 'kg';
    double? qty = q.quantity;
    if (qty == null && l.contains('আঁটি')) {
      final m = RegExp(r'([০-৯0-9]+)\s*আঁটি').firstMatch(l);
      if (m != null) {
        const bn = {'০': '0', '১': '1', '২': '2', '৩': '3', '৪': '4', '৫': '5', '৬': '6', '৭': '7', '৮': '8', '৯': '9'};
        qty = double.tryParse(m.group(1)!.split('').map((c) => bn[c] ?? c).join());
        unit = 'আঁটি';
      }
    }

    String paidBy = VoiceTransportParser.detectCreditCardAccount(rawText) ?? AppConstants.accountMansurPocket;
    if (paidBy == AppConstants.accountMansurPocket) {
      if (l.contains('বিকাশ') || l.contains('bkash')) paidBy = AppConstants.accountBkash;
      if (l.contains('নগদ') || l.contains('nagad')) paidBy = AppConstants.accountNagad;
      if (l.contains('রকেট') || l.contains('rocket')) paidBy = AppConstants.accountRocket;
      if (l.contains('পূবালী') || l.contains('pubali')) paidBy = AppConstants.accountPubaliBank;
    }

    return VoiceFarmingDraft(
      cropName: crop,
      isHarvest: isHarvest,
      amount: isHarvest ? 0.0 : fallbackAmount,
      quantity: qty,
      unit: OfficeFarmingCalculator.harvestUnits.contains(unit) ? unit : 'kg',
      expenseType: expType,
      customExpenseType: expType == 'অন্যান্য' ? customExp : '',
      paidBy: paidBy,
      note: rawText,
    );
  }
}
