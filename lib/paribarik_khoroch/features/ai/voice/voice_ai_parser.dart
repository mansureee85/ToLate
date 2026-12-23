import '../../../app/constants/app_constants.dart';
import '../../../shared/enums/transaction_type.dart';
import '../../../shared/models/family_member_model.dart';
import 'voice_loan_parser.dart';
import 'voice_parsed_result.dart';

class VoiceAiParser {
  /// Map Bengali digits to English digits
  static String normalizeNumerals(String input) {
    const bnDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    const enDigits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    var result = input;
    for (int i = 0; i < bnDigits.length; i++) {
      result = result.replaceAll(bnDigits[i], enDigits[i]);
    }
    // Also handle Bengali written word numbers commonly spoken
    result = result.replaceAll(RegExp(r'\bএকশ(শো)?\b', caseSensitive: false), '100');
    result = result.replaceAll(RegExp(r'\bদুশো|দুইশ(শো)?\b', caseSensitive: false), '200');
    result = result.replaceAll(RegExp(r'\bতিনশ(শো)?\b', caseSensitive: false), '300');
    result = result.replaceAll(RegExp(r'\bচারশ(শো)?\b', caseSensitive: false), '400');
    result = result.replaceAll(RegExp(r'\bপাঁচশ(শো)?\b', caseSensitive: false), '500');
    result = result.replaceAll(RegExp(r'\bহাজার\b', caseSensitive: false), '000');
    return result;
  }

  /// Extracts amount from spoken sentence
  static double extractAmount(String text) {
    var normalized = normalizeNumerals(text);
    // Remove comma separators in numbers (e.g., 80,000 -> 80000)
    normalized = normalized.replaceAll(RegExp(r'(?<=\d),(?=\d)'), '');
    // Matches numbers with optional decimals
    final regex = RegExp(r'\b\d+(\.\d{1,2})?\b');
    final matches = regex.allMatches(normalized);
    for (final m in matches) {
      final val = double.tryParse(m.group(0) ?? '') ?? 0.0;
      if (val > 0) return val;
    }
    return 0.0;
  }

  /// Parses voice input sentence into full domain structure
  static VoiceParsedResult parse({
    required String rawText,
    required List<FamilyMemberModel> familyMembers,
    required List<String> availableAccounts,
    required List<String> availableCards,
  }) {
    final lower = rawText.toLowerCase();
    final amount = extractAmount(rawText);

    // 1. Check Date (আজ, গতকাল, পরশু ইত্যাদি)
    DateTime date = DateTime.now();
    if (lower.contains('গতকাল') || lower.contains('yesterday')) {
      date = date.subtract(const Duration(days: 1));
    } else if (lower.contains('গত পরশু') || lower.contains('day before yesterday')) {
      date = date.subtract(const Duration(days: 2));
    }

    // 1.5 Check Loan / Loan Repayment intent
    final loanResult = VoiceLoanParser.tryParse(rawText: rawText, date: date);
    if (loanResult != null) return loanResult;

    // 2. Check Transaction Type (Income vs Expense)
    bool isIncome = false;
    String incomeType = 'Salary';
    if (lower.contains('বেতন') ||
        lower.contains('স্যালারি') ||
        lower.contains('salary') ||
        lower.contains('বোনাস') ||
        lower.contains('bonus') ||
        lower.contains('ভাতা') ||
        lower.contains('allowance') ||
        lower.contains('ইনকাম') ||
        lower.contains('আয়') ||
        lower.contains('পেলুম') ||
        lower.contains('পেলাম') ||
        lower.contains('জমা হলো')) {
      isIncome = true;
      if (lower.contains('বোনাস') || lower.contains('bonus')) {
        incomeType = 'Bonus';
      } else if (lower.contains('tda') || lower.contains('টিডিএ')) {
        incomeType = 'TDA';
      } else if (lower.contains('tiffin') || lower.contains('টিফিন')) {
        incomeType = 'Tiffin Bill';
      }
    }

    // 3. Check For Whom / Office Detection
    bool isOffice = false;
    bool isReimbursable = false;
    String forWhom = 'Family';
    String category = 'Grocery';
    String subcategory = 'General';
    String item = rawText;
    String detectedReason = '';

    // Check if Office related
    if (lower.contains('অফিস') ||
        lower.contains('office') ||
        lower.contains('অফিসের') ||
        lower.contains('দাপ্তরিক')) {
      isOffice = true;
      forWhom = 'Office';

      if (lower.contains('খাতা') ||
          lower.contains('কলম') ||
          lower.contains('স্টেশনারি') ||
          lower.contains('কাগজ') ||
          lower.contains('ফাইল') ||
          lower.contains('পিন') ||
          lower.contains('খাতা কিনতে') ||
          lower.contains('stationery') ||
          lower.contains('purchase') ||
          lower.contains('ক্রয়') ||
          lower.contains('কিনলাম') ||
          lower.contains('কিনতে')) {
        category = 'Office';
        subcategory = 'Office Purchase';
        item = lower.contains('খাতা') ? 'Office Khata / Notebook' : 'Office Purchase Items';
        isReimbursable = true;
        detectedReason = 'Office Purchase / Reimbursable detected from "অফিস" + "খাতা/কিনতে"';
      } else if (lower.contains('মিল') ||
                 lower.contains('meal') ||
                 lower.contains('খাবার') ||
                 lower.contains('লাঞ্চ') ||
                 lower.contains('lunch') ||
                 lower.contains('বাজার') ||
                 lower.contains('office meal')) {
        category = 'Office Meal';
        subcategory = lower.contains('বাজার') ? 'Office Meal Bazar' : 'Office Meal Payment';
        item = 'Office Meal Entry';
        isReimbursable = false;
        detectedReason = 'Office Meal detected from "অফিস" + "মিল/খাবার/বাজার"';
      } else if (lower.contains('চা') ||
                 lower.contains('কফি') ||
                 lower.contains('নাস্তা') ||
                 lower.contains('ব্যক্তিগত') ||
                 lower.contains('personal') ||
                 lower.contains('ট্রিট') ||
                 lower.contains('treat')) {
        category = 'Office Personal';
        subcategory = 'Office Tea/Snacks';
        item = 'Office Personal Snacks';
        isReimbursable = false;
        detectedReason = 'Office Personal detected from "অফিস" + "চা/নাস্তা/পার্সোনাল"';
      } else if (lower.contains('ভাড়া') ||
                 lower.contains('রিকশা') ||
                 lower.contains('যাতায়াত') ||
                 lower.contains('transport') ||
                 lower.contains('tour') ||
                 lower.contains('travel')) {
        category = 'Office';
        subcategory = 'Official Travel';
        item = 'Official Conveyance / Travel';
        isReimbursable = true;
        detectedReason = 'Official Travel / Conveyance detected';
      } else {
        category = 'Office';
        subcategory = 'Office Purchase';
        item = 'Office Expense Item';
        isReimbursable = true;
        detectedReason = 'Office General Expense detected';
      }
    } else {
      // Dynamic search in user's own saved family members first
      bool matchedSavedMember = false;
      for (final m in familyMembers) {
        final mLower = m.name.toLowerCase();
        final firstWord = mLower.split(RegExp(r'[\s(]+')).first;
        if (lower.contains(mLower) || (firstWord.length >= 3 && lower.contains(firstWord))) {
          forWhom = m.name;
          detectedReason = 'Matched member: ${m.name}';
          matchedSavedMember = true;
          break;
        }
      }

      if (!matchedSavedMember) {
        // Generic Bengali relation matching + auto-detect newly spoken member names ("রাইসার জন্য" -> "রাইসা")
        final bnForMatch = RegExp(r'([^\s।,.!?]{2,20})(?:ের|র)\s+জন্য').firstMatch(rawText);
        const relationSkip = {
          'আমার', 'নিজের', 'বাসার', 'পরিবারের', 'বাড়ির', 'বাড়ির', 'অফিসের',
          'মেয়ের', 'মেয়ের', 'ছেলের', 'বাচ্চার', 'বাবুর', 'বউয়ের', 'স্ত্রীর', 'স্বামীর', 'বাবার', 'মায়ের', 'মায়ের',
        };
        if (bnForMatch != null && !relationSkip.contains('${bnForMatch.group(1)}ের') && !relationSkip.contains('${bnForMatch.group(1)}র')) {
          final extractedName = bnForMatch.group(1)!.trim();
          if (extractedName.length >= 2) {
            forWhom = extractedName;
            detectedReason = 'Auto-detected new member: $extractedName';
            matchedSavedMember = true;
          }
        }
      }

      if (!matchedSavedMember) {
        if (lower.contains('স্ত্রী') || lower.contains('বউ') || lower.contains('স্বামী') || lower.contains('wife') || lower.contains('spouse')) {
          forWhom = AppConstants.userSarmin;
          detectedReason = 'Matched: Spouse';
        } else if (lower.contains('নিজের') || lower.contains('আমার জন্য') || lower.contains('self')) {
          forWhom = AppConstants.userMansur;
          detectedReason = 'Matched: Self';
        } else if (lower.contains('বাচ্চা') || lower.contains('বাবু') || lower.contains('ছেলে') || lower.contains('মেয়ে') || lower.contains('মেয়ে') || lower.contains('সন্তান') || lower.contains('child') || lower.contains('kids')) {
          forWhom = 'Children (সন্তান)';
          detectedReason = 'Matched: Children';
        } else if (lower.contains('আব্বা') || lower.contains('বাবা') || lower.contains('আম্মা') || lower.contains('মায়ের') || lower.contains('মায়ের') || lower.contains('parents')) {
          forWhom = 'Parents (বাবা-মা)';
          detectedReason = 'Matched: Parents';
        }
      }

      // Family/Personal Category Detection
      if (lower.contains('ওষুধ') || lower.contains('ঔষধ') || lower.contains('ফার্মেসি') || lower.contains('medicine') || lower.contains('doctor') || lower.contains('ডাক্তার') || lower.contains('ট্যাবলেট')) {
        category = 'Medicine';
        item = 'Medicine / Medical';
      } else if (lower.contains('রিকশা') || lower.contains('বাস') || lower.contains('সিএনজি') || lower.contains('উবার') || lower.contains('পাঠাও') || lower.contains('ভাড়া') || lower.contains('মেট্রো') || lower.contains('বাইক') || lower.contains('তেল') || lower.contains('অকটেন') || lower.contains('পেট্রোল') || lower.contains('fuel')) {
        category = 'Transport';
        subcategory = lower.contains('বাইক') || lower.contains('অকটেন') ? 'Bike (Fuel & Servicing)' : 'Conveyance';
        item = 'Transport Fare';
      } else if (lower.contains('মাছ') || lower.contains('রুই') || lower.contains('ইলিশ') || lower.contains('fish')) {
        category = 'Fish';
        item = 'Fish Purchase';
      } else if (lower.contains('মাংস') || lower.contains('গোশত') || lower.contains('মুরগি') || lower.contains('গরু') || lower.contains('chicken') || lower.contains('meat') || lower.contains('beef')) {
        category = 'Meat';
        item = 'Meat Purchase';
      } else if (lower.contains('সবজি') || lower.contains('শাক') || lower.contains('আলু') || lower.contains('vegetable')) {
        category = 'Vegetables';
        item = 'Vegetables / Bazar';
      } else if (lower.contains('ফল') || lower.contains('আপেল') || lower.contains('আম') || lower.contains('fruit')) {
        category = 'Fruits';
        item = 'Fruits';
      } else if (lower.contains('চাল') || lower.contains('ভাত') || lower.contains('rice')) {
        category = 'Rice';
        item = 'Rice';
      } else if (lower.contains('প্যাম্পারস') || lower.contains('ডায়াপার') || lower.contains('pampers')) {
        category = 'Pampers';
        item = 'Pampers / Diaper';
      } else if (lower.contains('চা') || lower.contains('কফি') || lower.contains('tea') || lower.contains('coffee')) {
        category = 'Tea/Coffee';
        item = 'Tea / Coffee';
      } else if (lower.contains('নাস্তা') || lower.contains('মিষ্টি') || lower.contains('বিস্কুট') || lower.contains('snack')) {
        category = 'Snacks';
        item = 'Snacks';
      } else if (lower.contains('খাবার') || lower.contains('রেস্টুরেন্ট') || lower.contains('লাঞ্চ') || lower.contains('ডিনার') || lower.contains('food')) {
        category = 'Food';
        item = 'Food / Restaurant';
      } else if (lower.contains('জামা') || lower.contains('কাপড়') || lower.contains('cloth') || lower.contains('dress')) {
        category = 'Clothing';
        item = 'Clothing';
      } else if (lower.contains('বই') || lower.contains('খাতা') || lower.contains('স্কুল') || lower.contains('college') || lower.contains('education') || lower.contains('বেতন')) {
        category = 'Education';
        item = 'Education / School';
      } else {
        category = 'Grocery';
        item = rawText;
      }
    }

    // 4. Payment Method Detection
    String paidBy = AppConstants.accountMansurPocket;
    final allPayMethods = [...availableAccounts, ...availableCards];

    if (lower.contains('brac') || lower.contains('ব্র্যাক') || lower.contains('card') || lower.contains('কার্ড')) {
      final card = allPayMethods.firstWhere(
        (p) => p.toLowerCase().contains('brac'),
        orElse: () => allPayMethods.firstWhere((p) => p.contains('Card'), orElse: () => AppConstants.cardBrac),
      );
      paidBy = card;
    } else if (lower.contains('meghna') || lower.contains('মেঘনা')) {
      final card = allPayMethods.firstWhere(
        (p) => p.toLowerCase().contains('meghna'),
        orElse: () => AppConstants.cardMeghna,
      );
      paidBy = card;
    } else if (lower.contains('pubali') || lower.contains('পূবালী') || lower.contains('bank') || lower.contains('ব্যাংক')) {
      final acc = allPayMethods.firstWhere(
        (p) => p.toLowerCase().contains('pubali'),
        orElse: () => AppConstants.accountPubaliBank,
      );
      paidBy = acc;
    } else if (lower.contains('sarmin') || lower.contains('শারমিন') || lower.contains('সারমিন')) {
      final acc = allPayMethods.firstWhere(
        (p) => p.toLowerCase().contains('sarmin'),
        orElse: () => AppConstants.accountSarminMoney,
      );
      paidBy = acc;
    } else if (lower.contains('pocket') || lower.contains('পকেট') || lower.contains('ক্যাশ') || lower.contains('cash')) {
      paidBy = AppConstants.accountMansurPocket;
    }

    final isCard = paidBy.contains('Credit Card') || paidBy.contains('Card');

    TransactionType type = TransactionType.expense;
    if (isIncome) {
      type = TransactionType.income;
    } else if (isCard) {
      type = TransactionType.creditCardPurchase;
    }

    return VoiceParsedResult(
      transactionType: type,
      amount: amount,
      forWhom: forWhom,
      category: isIncome ? incomeType : category,
      subcategory: subcategory,
      item: item,
      paidBy: paidBy,
      receivedTo: isIncome ? paidBy : null,
      isOffice: isOffice,
      isReimbursable: isReimbursable,
      date: date,
      rawSpokenText: rawText,
      detectedReason: detectedReason.isNotEmpty ? detectedReason : 'Auto-detected by Voice AI Parser',
    );
  }
}
