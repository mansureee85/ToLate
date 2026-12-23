enum ProfileTimeFilter {
  daily,
  weekly,
  monthly,
  custom,
}

extension ProfileTimeFilterExtension on ProfileTimeFilter {
  String get labelBangla {
    switch (this) {
      case ProfileTimeFilter.daily:
        return 'আজকের খরচ';
      case ProfileTimeFilter.weekly:
        return 'এই সপ্তাহ';
      case ProfileTimeFilter.monthly:
        return 'এই মাস';
      case ProfileTimeFilter.custom:
        return 'কাস্টম তারিখ';
    }
  }

  String get labelEnglish {
    switch (this) {
      case ProfileTimeFilter.daily:
        return 'Today';
      case ProfileTimeFilter.weekly:
        return 'This Week';
      case ProfileTimeFilter.monthly:
        return 'This Month';
      case ProfileTimeFilter.custom:
        return 'Custom';
    }
  }
}

