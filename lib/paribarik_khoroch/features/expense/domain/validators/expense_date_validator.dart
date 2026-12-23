class ExpenseDateValidator {
  static String? validate(DateTime? date) {
    if (date == null) return 'Date is required / তারিখ আবশ্যক';
    final now = DateTime.now();
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59);
    if (date.isAfter(endOfToday)) {
      return 'Date cannot be in the future / ভবিষ্যতের তারিখ দেওয়া যাবে না';
    }
    return null;
  }
}

