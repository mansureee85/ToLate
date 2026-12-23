class OfficeExpenseConstants {
  static const Map<String, List<String>> categoryItems = {
    'Office Purchase': [
      'Stationery',
      'Paper',
      'Napkin Paper',
      'Pen',
      'Electrical Items',
      'Hardware',
      'Printing',
      'Photocopy',
      'Office Supplies',
      'Other',
    ],
    'Office Food': [
      'Tea',
      'Coffee',
      'Snacks',
      'Lunch',
      'Dinner',
      'Daily Office Meal',
      'Cook / Khala Bill',
      'Meeting Refreshment',
      'Other',
    ],
    'Office Transport': [
      'Bike Fuel / Petrol',
      'Bike Maintenance',
      'Train',
      'Van',
      'Auto',
      'Bus',
      'CNG',
      'Rickshaw',
      'Other',
    ],
    'Official Travel': [
      'Local Travel',
      'Tour',
      'Hotel',
      'Office Stay / Living',
      'Food',
      'Other',
    ],
    'Office Stay / Living': [
      'Night Stay / Bedding',
      'Station Living Needs',
      'Personal Toiletries',
      'Other',
    ],
    'Miscellaneous': [
      'Miscellaneous',
      'Courier',
      'Internet / Utility',
      'Office Maintenance',
      'Other',
    ],
  };

  /// Reimbursable Office Expense categories (Type A)
  static const List<String> reimbursableCategories = [
    'Office Purchase',
    'Office Transport',
    'Official Travel',
    'Miscellaneous',
    'Other',
  ];

  static const List<String> subcategories = [
    'Office Purchase',
    'Office Transport',
    'Official Travel',
    'Office Food',
    'Miscellaneous',
    'Other',
  ];
}

