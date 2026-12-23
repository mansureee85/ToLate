class ExpenseCategoryModel {
  final String id;
  final String name;
  final String icon;
  final String? forWhom;
  final List<String> subcategories;

  const ExpenseCategoryModel({
    required this.id,
    required this.name,
    required this.icon,
    this.forWhom,
    this.subcategories = const [],
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'icon': icon,
        'forWhom': forWhom,
        'subcategories': subcategories,
      };

  factory ExpenseCategoryModel.fromMap(Map<String, dynamic> map) {
    return ExpenseCategoryModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      icon: map['icon'] ?? '📦',
      forWhom: map['forWhom'],
      subcategories: List<String>.from(map['subcategories'] ?? []),
    );
  }
}

