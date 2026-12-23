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
    FamilyMemberModel(id: 'self', name: 'Self (নিজের জন্য)', isDefault: true),
    FamilyMemberModel(id: 'spouse', name: 'Spouse (স্ত্রী / স্বামী)', isDefault: true),
    FamilyMemberModel(id: 'children', name: 'Children (সন্তান)', isDefault: true),
    FamilyMemberModel(id: 'parents', name: 'Parents (বাবা-মা)', isDefault: true),
  ];
}

