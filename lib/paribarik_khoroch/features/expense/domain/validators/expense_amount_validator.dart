class ExpenseAmountValidator {
  static String? validate(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Amount is required / টাকার পরিমাণ আবশ্যক';
    }
    final num = double.tryParse(value.trim());
    if (num == null) {
      return 'Enter valid numeric amount / সঠিক সংখ্যা দিন';
    }
    if (num <= 0) {
      return 'Amount must be greater than 0 / পরিমাণ ০ এর বেশি হতে হবে';
    }
    return null;
  }
}

