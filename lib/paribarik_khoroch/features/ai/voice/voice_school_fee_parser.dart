import '../../../core/utils/date_formatter.dart';
import '../../../shared/enums/transaction_type.dart';
import '../../../shared/models/transaction_model.dart';
import 'voice_split_parser.dart';

class VoiceSchoolFeeDraft {
  final String studentName;
  final double monthlyFeeRate;
  final List<DateTime> selectedMonths;
  final double examAnnualFee;
  final String examFeeLabel;

  const VoiceSchoolFeeDraft({
    required this.studentName,
    required this.monthlyFeeRate,
    required this.selectedMonths,
    required this.examAnnualFee,
    required this.examFeeLabel,
  });

  double get monthlyTotal => monthlyFeeRate * selectedMonths.length;
  double get grandTotal => monthlyTotal + examAnnualFee;

  VoiceSchoolFeeDraft copyWith({
    String? studentName,
    double? monthlyFeeRate,
    List<DateTime>? selectedMonths,
    double? examAnnualFee,
    String? examFeeLabel,
  }) =>
      VoiceSchoolFeeDraft(
        studentName: studentName ?? this.studentName,
        monthlyFeeRate: monthlyFeeRate ?? this.monthlyFeeRate,
        selectedMonths: selectedMonths ?? this.selectedMonths,
        examAnnualFee: examAnnualFee ?? this.examAnnualFee,
        examFeeLabel: examFeeLabel ?? this.examFeeLabel,
      );
}

class VoiceSchoolFeeParser {
  static const double samiaDefaultMonthlyFee = 1600.0;

  static String? detectStudentName(String text) {
    final l = text.toLowerCase();
    if (l.contains('সামিয়া') || l.contains('সামিয়া') || l.contains('samia')) {
      return 'Samia Rahman';
    }
    if (l.contains('সারিয়া') || l.contains('সারিয়া') || l.contains('saria')) {
      return 'Saria Rahman';
    }
    return null;
  }

  static int detectMonthCount(String text) {
    final l = text.toLowerCase();
    if (RegExp(r'(দুই|২|2|দু)\s*মাস').hasMatch(l)) return 2;
    if (RegExp(r'(তিন|৩|3)\s*মাস').hasMatch(l)) return 3;
    if (RegExp(r'(চার|৪|4)\s*মাস').hasMatch(l)) return 4;
    if (RegExp(r'(পাঁচ|৫|5)\s*মাস').hasMatch(l)) return 5;
    if (RegExp(r'(ছয়|ছয়|৬|6)\s*মাস').hasMatch(l)) return 6;
    return 1;
  }

  static VoiceSchoolFeeDraft? tryParse(
    String rawText,
    double totalAmount,
    DateTime now, {
    List<VoiceSplitItem> splits = const [],
  }) {
    final l = rawText.toLowerCase();
    // Never hijack school supplies (khata, bag, book, pen, dress, shoes) as monthly school tuition fee!
    const supplyWords = ['খাতা', 'ব্যাগ', 'বই', 'কলম', 'পেন্সিল', 'ড্রেস', 'ইউনিফর্ম', 'জুতা', 'স্যান্ডেল', 'টিফিন', 'কিনতে হবে'];
    if (supplyWords.any(l.contains) && !l.contains('বেতন') && !l.contains('স্কুল ফি') && !l.contains('টিউশন ফি')) {
      return null;
    }
    final isSchoolFee = l.contains('স্কুল ফি') ||
        l.contains('স্কুলে ফি') ||
        l.contains('school fee') ||
        l.contains('টিউশন ফি') ||
        (detectStudentName(rawText) != null && (l.contains('বেতন') || l.contains('ফি')));
    if (!isSchoolFee) return null;

    final student = detectStudentName(rawText) ?? 'Samia Rahman';
    final monthsCount = detectMonthCount(rawText);
    final hasExam = l.contains('বার্ষিক') || l.contains('পরীক্ষা') || l.contains('exam') || l.contains('annual');
    final examLabel = l.contains('বার্ষিক') ? 'বার্ষিক পরীক্ষার ফি' : 'পরীক্ষার ফি';

    final selected = List.generate(
      monthsCount,
      (i) => DateTime(now.year, now.month + i, 1),
    );

    double monthlyRate = samiaDefaultMonthlyFee;
    double examFee = 0;

    if (splits.isNotEmpty) {
      double tuitionSum = 0;
      double examSum = 0;
      for (final s in splits) {
        final itemLower = s.item.toLowerCase();
        if (itemLower.contains('পরীক্ষা') || itemLower.contains('বার্ষিক') || itemLower.contains('exam') || itemLower.contains('annual')) {
          examSum += s.amount;
        } else {
          tuitionSum += s.amount;
        }
      }
      if (tuitionSum > 0) monthlyRate = tuitionSum / monthsCount;
      examFee = examSum;
    } else if (totalAmount > 0) {
      if (hasExam && totalAmount > samiaDefaultMonthlyFee * monthsCount) {
        monthlyRate = samiaDefaultMonthlyFee;
        examFee = totalAmount - (monthlyRate * monthsCount);
      } else if (!hasExam) {
        monthlyRate = totalAmount / monthsCount;
      } else {
        monthlyRate = samiaDefaultMonthlyFee;
      }
    }

    return VoiceSchoolFeeDraft(
      studentName: student,
      monthlyFeeRate: monthlyRate,
      selectedMonths: selected,
      examAnnualFee: examFee,
      examFeeLabel: examLabel,
    );
  }

  static Set<String> extractPaidMonthKeys(TransactionModel tx) {
    if (tx.type != TransactionType.expense) return const {};
    if ((tx.subcategory ?? '').toLowerCase() == 'exam fee') return const {};
    final tagMatches = RegExp(r'\[FeeMonth:(\d{4}-\d{2})\]').allMatches('${tx.item} ${tx.note}');
    if (tagMatches.isNotEmpty) {
      return tagMatches.map((m) => m.group(1)!).toSet();
    }
    return {DateFormatter.getMonthKey(tx.date)};
  }
}
