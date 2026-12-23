enum OfficeCategory {
  transport,
  food,
  purchase,
  travel,
  miscellaneous,
  other;

  String get displayName {
    switch (this) {
      case OfficeCategory.transport:
        return 'Office Transport';
      case OfficeCategory.food:
        return 'Office Food';
      case OfficeCategory.purchase:
        return 'Office Purchase / Stationery';
      case OfficeCategory.travel:
        return 'Official Travel';
      case OfficeCategory.miscellaneous:
        return 'Miscellaneous Office';
      case OfficeCategory.other:
        return 'Other';
    }
  }
}

