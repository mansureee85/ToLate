class FamilyMemberModel {
  final String id;
  final String name;
  final bool isDefault;
  final bool isActive;

  FamilyMemberModel({
    required this.id,
    required this.name,
    this.isDefault = false,
    this.isActive = true,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'isDefault': isDefault,
    'isActive': isActive,
  };

  factory FamilyMemberModel.fromMap(Map<String, dynamic> map) {
    return FamilyMemberModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      isDefault: map['isDefault'] ?? false,
      isActive: map['isActive'] ?? true,
    );
  }

  static List<FamilyMemberModel> get defaultMembers => [
    FamilyMemberModel(id: 'sarmin_khatun', name: 'Sarmin Khatun', isDefault: true),
    FamilyMemberModel(id: 'samia_rahman', name: 'Samia Rahman', isDefault: true),
    FamilyMemberModel(id: 'saria_rahman', name: 'Saria Rahman', isDefault: true),
    FamilyMemberModel(id: 'mansur_rahman', name: 'Mansur Rahman', isDefault: true),
    FamilyMemberModel(id: 'mayaz_rahman', name: 'Mayaz Rahman', isDefault: true),
    FamilyMemberModel(id: 'majibur_rahman', name: 'Majibur Rahman (Abba)', isDefault: true),
    FamilyMemberModel(id: 'manjarul', name: 'Manjarul (Vatija)', isDefault: true),
  ];
}

