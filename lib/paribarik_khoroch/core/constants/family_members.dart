class FamilyMembers {
  static const String sarmin = 'Spouse (স্ত্রী / স্বামী)';
  static const String samia = 'Children (সন্তান)';
  static const String saria = 'Parents (বাবা-মা)';
  static const String mansur = 'Self (নিজের জন্য)';
  static const String mayaz = 'Children (সন্তান)';
  static const String abba = 'Parents (বাবা-মা)';
  static const String manjarul = 'Relatives (আত্মীয়)';
  static const String family = 'Family';
  static const String office = 'Office';
  static const String other = 'Other';

  static const List<String> allMembers = [
    family,
    mansur,
    sarmin,
    samia,
    saria,
    office,
    other,
  ];

  static List<String> getMembersForUser({required bool hasOfficeAccess}) {
    if (!hasOfficeAccess) {
      return allMembers.where((m) => m != office).toList();
    }
    return List.from(allMembers);
  }
}

