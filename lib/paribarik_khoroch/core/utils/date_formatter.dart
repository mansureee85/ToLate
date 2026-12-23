import 'package:intl/intl.dart';

class DateFormatter {
  static final DateFormat _monthYear = DateFormat('MMMM yyyy');
  static final DateFormat _shortDate = DateFormat('dd MMM yyyy');
  static final DateFormat _fullDateTime = DateFormat('dd MMM yyyy, hh:mm a');
  static final DateFormat _monthKey = DateFormat('yyyy-MM');

  static String formatMonthYear(DateTime date) => _monthYear.format(date);
  static String formatShortDate(DateTime date) => _shortDate.format(date);
  static String formatDateTime(DateTime date) => _fullDateTime.format(date);
  static String getMonthKey(DateTime date) => _monthKey.format(date);
}

