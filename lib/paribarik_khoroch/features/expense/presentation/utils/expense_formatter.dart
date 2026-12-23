import 'package:intl/intl.dart';

class ExpenseFormatter {
  static final NumberFormat _currencyFormat =
      NumberFormat.currency(symbol: '৳', decimalDigits: 0, locale: 'en_IN');

  static String formatCurrency(double amount) {
    if (amount % 1 == 0) {
      return _currencyFormat.format(amount);
    }
    return NumberFormat.currency(symbol: '৳', decimalDigits: 2, locale: 'en_IN')
        .format(amount);
  }

  static String formatMonthYear(DateTime date) => DateFormat('MMMM yyyy').format(date);
  static String formatShortDate(DateTime date) => DateFormat('dd MMM yyyy').format(date);
  static String formatDateLine1(DateTime date) => DateFormat('dd MMMM yyyy').format(date);
  static String formatDateLine2(DateTime date) => DateFormat('EEEE').format(date);
  static String formatMonthKey(DateTime date) => DateFormat('yyyy-MM').format(date);
}

