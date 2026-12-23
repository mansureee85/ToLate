class FamilyMembers {
  static const String sarmin = 'Sarmin Khatun';
  static const String samia = 'Samia Rahman';
  static const String saria = 'Saria Rahman';
  static const String mansur = 'Mansur Rahman';
  static const String mayaz = 'Mayaz Rahman';
  static const String abba = 'Majibur Rahman (Abba)';
  static const String manjarul = 'Manjarul (Vatija)';
  static const String family = 'Family';
  static const String office = 'Office';
  static const String other = 'Other';

  static const List<String> allMembers = [
    sarmin,
    samia,
    saria,
    mansur,
    mayaz,
    abba,
    manjarul,
    family,
    office,
    other,
  ];

  /// Get members visible for a particular user/role.
  /// SARMIN must NOT see "Office" in For Whom options.
  static List<String> getMembersForUser({required bool hasOfficeAccess}) {
    if (!hasOfficeAccess) {
      return allMembers.where((m) => m != office).toList();
    }
    return List.from(allMembers);
  }
}

