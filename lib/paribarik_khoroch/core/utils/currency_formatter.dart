import 'package:intl/intl.dart';

class CurrencyFormatter {
  static final NumberFormat _formatter = NumberFormat('#,##,###.##', 'en_IN');

  static String format(double amount, {bool showSymbol = true}) {
    final formatted = _formatter.format(amount.abs());
    final sign = amount < 0 ? '-' : '';
    return showSymbol ? '$sign৳$formatted' : '$sign$formatted';
  }

  static String formatPlain(double amount) {
    return _formatter.format(amount);
  }
}

