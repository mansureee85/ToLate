import 'package:intl/intl.dart';

class ComparisonFormatter {
  static String formatMonthYear(DateTime date) {
    return DateFormat('MMMM yyyy').format(date);
  }

  static String formatShortMonth(DateTime date) {
    return DateFormat('MMM').format(date);
  }

  static String formatMonthComparisonTitle(DateTime current, DateTime previous) {
    final curMonth = DateFormat('MMMM').format(current);
    final prevMonth = DateFormat('MMMM').format(previous);
    return '$curMonth vs $prevMonth';
  }
}

