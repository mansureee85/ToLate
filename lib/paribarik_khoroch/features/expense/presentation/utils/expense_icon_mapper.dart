class ExpenseIconMapper {
  static const Map<String, String> _icons = {
    'Education': '🎓',
    'Medicine': '💊',
    'Medical': '💊',
    'Transport': '🚌',
    'Bike (Fuel & Servicing)': '🏍️',
    'Grocery': '🛒',
    'Vegetables': '🥬',
    'Fruits': '🍎',
    'Fish': '🐟',
    'Meat': '🥩',
    'Rice': '🍚',
    'Oil': '🫒',
    'Onion': '🧅',
    'Household': '🏠',
    'Food': '🍽️',
    'Tea/Coffee': '☕',
    'Snacks': '🍪',
    'Clothing': '👕',
    'Baby Care': '🍼',
    'Pampers': '👶',
    'Personal': '👤',
    'Office': '💼',
    'Office Expense': '💼',
    'Travel': '✈️',
    'Utility / Bill': '💡',
    'Bank & Card Charges': '🏦',
    'Tax & Government Fees': '🏛️',
    'Gift': '🎁',
    'Other': '📦',
  };

  static String getCategoryIcon(String? category) {
    if (category == null || category.trim().isEmpty) return '📦';
    final trimmed = category.trim();
    if (_icons.containsKey(trimmed)) return _icons[trimmed]!;

    final lower = trimmed.toLowerCase();
    for (final entry in _icons.entries) {
      if (lower.contains(entry.key.toLowerCase())) {
        return entry.value;
      }
    }
    return '📦';
  }
}

