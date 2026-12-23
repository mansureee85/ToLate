class ExpenseQuantityValidator {
  static String? validateQuantity(String? value) {
    if (value == null || value.trim().isEmpty) return null; // Optional
    final num = double.tryParse(value.trim());
    if (num == null || num <= 0) {
      return 'Quantity must be > 0 / পরিমাণ ০ এর বেশি হতে হবে';
    }
    return null;
  }

  static String? validateUnit(String? unit, String? quantityStr) {
    final hasQty = quantityStr != null && quantityStr.trim().isNotEmpty;
    if (hasQty && (unit == null || unit.trim().isEmpty)) {
      return 'Unit required when quantity is set / একক নির্বাচন করুন';
    }
    return null;
  }
}

